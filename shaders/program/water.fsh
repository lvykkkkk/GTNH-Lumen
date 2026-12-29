#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/lamp.glsl"
#include "/lib/fog.glsl"
#include "/lib/haze.glsl"
#include "/lib/water.glsl"
#include "/lib/sparkle.glsl"
#include "/lib/pool.glsl"
uniform sampler2D gtexture, colortex4, colortex6;             // 画方块的程序里只读得到 4 号以后的图
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
in vec2 uv, lm;
in vec4 tint;
in vec3 world;
flat in vec3 normal;
flat in int mat;
flat in float stained, power;                   // 是不是染色玻璃；自己发多少光
in float sunny;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
/* RENDERTARGETS: 0,1,7 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;             // 最后一项是 0 时不改下面那层（见 shaders.properties 里的混合方式）
layout(location = 2) out vec4 mark;             // 哪里有水，画水那几步照着它找（lib/pool.glsl）
void main() {
#if defined NETHER || defined END
    const float outside = 1.0;
#else
    float outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    caveEyes = 1.0 - outside;
    if (mat == M_WATER) {                       // 水只留个记号，composite 里再画
        float grain = 0.0;
        if (WATER_TEXTURE > 0.0) grain = luma(texture(gtexture, uv).rgb) / max(luma(textureLod(gtexture, uv, 4.0).rgb), 0.01) - 1.0;             // 贴图缩到最小就是平均的颜色
        color = vec4(0.0);
        mark = vec4(0.0, POOL_WATER, 0.0, 0.0);
        data = vec4(packWater(normal, lm, WATER_BIOME > 0.0 ? tint.rgb / max(max(tint.r, max(tint.g, tint.b)), 0.01) : vec3(1.0), grain, ign(gl_FragCoord.xy, frameCounter)), 1.0);       // 群系的颜色乘在顶点颜色里，有的加载方式还把四面的明暗也乘在里面。只要颜色、不要明暗，就按最亮的那一项算
        return;
    }
    vec4 c = texture(gtexture, uv) * tint;
    if (c.a < 0.02) discard;
    vec3 albedo = natural(toLinear(c.rgb));
    float dist = length(world);
    vec3 dir = world / max(dist, 1e-3), n = dot(normal, dir) > 0.0 ? -normal : normal;
    float NoL = dot(n, lightDir), shadow = 0.0;
#ifdef SHADOWS
    if (openSky(lm.y) > 0.02) shadow = sunShadow(world, n, abs(NoL), ign(gl_FragCoord.xy, frameCounter), 0.3);
#else
    shadow = smoothstep(0.82, 0.94, openSky(lm.y));
#endif
    shadow *= sunny;
    vec2 screen = gl_FragCoord.xy / vec2(viewWidth, viewHeight), at = lm;
    float torch = handLight(world), ao = 1.0;
    vec4 behind = textureLod(colortex4, screen, 0.0);
    float z = -(gbufferModelView * vec4(world, 1.0)).z;
    if (abs(behind.z - z) < 0.03 + 0.015 * z) { ao = behind.x; shadow *= min(behind.w, 1.0); }                // 贴在实心方块上的一层（矿石的矿点）：角落变暗、近处的影子和底下的方块一样
    if (LEAKS) shadow += (sunny - shadow) * leaked(openSky(lm.y), lightDir, sunDir);
    vec2 aim = handAim(world, n, lm.x, torch);
    vec3 lamp = lampHere(world + n * 0.55, lm.x, aim.x, mat == M_GLOW);
    at.x = max(at.x, torch);
    vec3 lit = lightSurface(albedo, n, at, mat, power, shadow, ao, dir, Sun(lightDir, lightColor, skyLight, bounce, lamp, aim));
    if (stained < -0.5) {                       // 石油、焦油、血、蜂蜜这些浓稠的：看不穿。不能照贴图的透明度来：石油写的是 96%，漏过来的那点天光比黑油本身还亮，就成了黑玻璃。这里照好它自己的颜色，倒影和淌动由 composite 加
        color = vec4(lit, 1.0);
        mark = vec4(0.0, POOL_WATER, 0.0, 0.0);
        data = vec4(packWater(normal, lm, vec3(0.0), 0.0, ign(gl_FragCoord.xy, frameCounter)), 1.0);
        return;
    }
    float f = min((0.03 + 0.97 * pow(saturate(1.0 + dot(dir, n)), 5.0)) * GLASS_SHINE, 1.0);
    vec3 r = reflect(dir, n);
    vec3 mirror = skyColorAt(colortex6, vec3(r.x, abs(r.y), r.z), sunDir) * lm.y * lm.y * mix(0.3, 1.0, smoothstep(-0.15, 0.15, r.y)) + lightColor * specular(n, dir, lightDir, 0.12) * shadow * 0.2;
    float a = c.a;
    vec3 sum = lit * a + mirror * f;
    a = saturate(a + f * 0.6);
    if (SNOW_SPARKLE > 0.0 && stained > 0.2 && stained < 0.3) { float spark = glintAt(world, n, dir, lightDir, max(length(dFdx(world)), length(dFdy(world))) * 16.0, mix(0.35, 1.0, smoothstep(-0.05, 0.10, sunDir.y))); sum += lightColor * shadow * spark * GLINT_LIGHT; a = max(a, spark); }             // 冰上的亮点
    if (stained > 0.5) {
        // 染色玻璃：每种颜色的光透过来的不一样多。混合只能让背后整体变淡，差的那部分照背后大概有多亮补上，叠几层也对
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        vec3 pass = mix(vec3(1.0), albedo / max(peak, 0.02) * mix(0.22, 0.82, smoothstep(0.02, 0.35, peak)), saturate(c.a * 1.6));
        pass = pow(pass, vec3(GLASS_TINT)) * (1.0 - f);
        float open = lm.y * lm.y;
        vec3 back = 0.24 * (skyLight * open + lightColor * 0.5 * saturate(lightDir.y) * open + torchLight(at.x, lamp) * handBoost(aim.x));
        if (behind.z > 5000.0) back = skyBase(colortex6, dir, sunDir) * 0.85;
        float low = min(pass.r, min(pass.g, pass.b));
        sum = lit * c.a * 0.45 + mirror * f + back * (pass - low);
        a = 1.0 - low;
    }
    vec4 fog = isEyeInWater == 0 ? hazeAt(colortex6, gl_FragCoord.xy / vec2(viewWidth, viewHeight), hillsNow(), dist, dir, sunDir, outside, lm.y, rainHaze(rainNow()), lightDir, lightColor, skyLight) : vec4(0.0);
    color = vec4(mix(sum / max(a, 1e-3), fog.rgb, fog.a), a);
    data = mark = vec4(0.0);
}
