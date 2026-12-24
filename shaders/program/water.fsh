#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
uniform sampler2D gtexture, colortex4, colortex6;             // 画方块的程序里只读得到 4 号以后的图
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
in vec2 uv, lm;
in vec4 tint;
in vec3 world;
flat in vec3 normal;
flat in int mat;
flat in float stained;                          // 是不是染色玻璃
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;             // 最后一项是 0 时不改下面那层（见 shaders.properties 里的混合方式）
void main() {
    if (mat == M_WATER) {                       // 水只留个记号，composite 里再画
        color = vec4(0.0);
        data.xy = vec2(pack2(octEncode(normal)), pack2(lm));
        data.zw = vec2(surfaceTag(data.x, M_WATER, 0.0), 1.0);
        return;
    }
    vec4 c = texture(gtexture, uv) * tint;
    if (c.a < 0.02) discard;
    vec3 albedo = toLinear(c.rgb);
    float dist = length(world);
    vec3 dir = world / max(dist, 1e-3), n = dot(normal, dir) > 0.0 ? -normal : normal;
    float NoL = dot(n, lightDir), shadow = 0.0;
#ifdef SHADOWS
    if (openSky(lm.y) > 0.02) shadow = sunShadow(world, n, abs(NoL), ign(gl_FragCoord.xy, frameCounter), 0.3);
#else
    shadow = smoothstep(0.82, 0.94, openSky(lm.y));
#endif
    vec3 lit = lightSurface(albedo, n, lm, mat, 0.6, shadow, 1.0, dir, Sun(lightDir, lightColor, skyLight, bounce, plainLamp()));
    float f = 0.03 + 0.97 * pow(saturate(1.0 + dot(dir, n)), 5.0);
    vec3 r = reflect(dir, n);
    vec3 mirror = skyColorAt(colortex6, vec3(r.x, abs(r.y), r.z), sunDir) * lm.y * lm.y * mix(0.3, 1.0, smoothstep(-0.15, 0.15, r.y)) + lightColor * specular(n, dir, lightDir, 0.12) * shadow * 0.2;
    float a = c.a;
    vec3 sum = lit * a + mirror * f;
    a = saturate(a + f * 0.6);
    if (stained > 0.5) {
        // 染色玻璃：每种颜色的光透过来的不一样多。混合只能让背后整体变淡，差的那部分照背后大概有多亮补上，叠几层也对
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        vec3 pass = mix(vec3(1.0), albedo / max(peak, 0.02) * mix(0.22, 0.82, smoothstep(0.02, 0.35, peak)), saturate(c.a * 1.6));
        pass = pow(pass, vec3(GLASS_TINT)) * (1.0 - f);
        vec2 screen = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        float open = lm.y * lm.y;
        vec3 back = 0.24 * (skyLight * open + lightColor * 0.5 * saturate(lightDir.y) * open + torchLight(lm.x, plainLamp()));
        if (textureLod(colortex4, screen, 0.0).z > 5000.0) back = skyBase(colortex6, dir, sunDir) * 0.85;
        float low = min(pass.r, min(pass.g, pass.b));
        sum = lit * c.a * 0.45 + mirror * f + back * (pass - low);
        a = 1.0 - low;
    }
#if defined NETHER || defined END
    const float outside = 1.0;
#else
    float outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    vec4 fog = isEyeInWater == 0 ? fogAt(skyBase(colortex6, dir, sunDir), dist, dir, outside, lm.y, rainHaze(rainNow()), lightDir, lightColor, skyLight) : vec4(0.0);
    color = vec4(mix(sum / max(a, 1e-3), fog.rgb, fog.a), a);
    data = vec4(0.0);
}
