// 飘在空中的东西：粒子、雨雪。自己算好光，画到单独一层，等水面画完再叠上去（water2.fsh）。
// 加载器在延迟光照之前就画它们：混进材质里会被再照一次，在水面前面的还会被水盖住。
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
uniform sampler2D colortex6;
uniform int isEyeInWater;
out vec2 uv;
out vec4 tint, fog;             // fog：雾的颜色和浓度
out vec3 light;                 // 这里有多亮
out vec3 place;                 // 以人为原点的位置。距离要到每个像素上再算，大块的云、长长的雨丝中间才不会错
flat out float glow;            // 自己发光的：1 是最亮的（火苗、传送门的光点），0.5 是差一点的（神秘时代、植物魔法的光效）
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color;
    vec3 world = (gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
    place = world;
    float dist = length(world);
    vec3 dir = world / max(dist, 1e-3), sunDir, lightDir, lightColor, skyLight, bounce, a, b;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, a, b);
#if defined NETHER || defined END
    const float outside = 1.0;
#else
    float outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    glow = 0.0;
#if defined CLOUD
    light = skyLight * 1.0 + lightColor * 0.42;                                 // 原版的方块云，关掉立体云时才有
#elif defined WEATHER
    light = skyLight * 1.1 + lightColor * 0.5 + torchLight(lm.x, plainLamp()) * 0.5;
#else
    float open = openSky(lm.y), shadow = smoothstep(0.75, 0.95, open);
#if defined SHADOWS && !defined NETHER
    if (open > 0.02) {
        vec3 p = shadowSpace(world);
        if (max(abs(p.x), abs(p.y)) < 0.97) shadow = textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5 - vec3(0.0, 0.0, 0.0004), 0.0);
    }
#endif
    light = lightColor * shadow * 0.55 + mix(bounce, skyLight, 0.75) * open * open + torchLight(lm.x, plainLamp()) + caveLight();
    // 真的被照亮的，亮度一定是整数级（0 到 15）。模组写死成 220、200 这种，换算过来是 13.75、12.5 级，也是自己发光的；
    // 不分出来的话会被当成火把照亮，白的、青的魔法光效全染成米黄色
    float level = lm.x * 15.0;
    glow = lm.x > 0.985 ? 1.0 : lm.x > 0.7 && abs(level - floor(level + 0.5)) > 0.06 ? 0.5 : 0.0;
#endif
    fog = vec4(0.0);
    if (isEyeInWater == 0) fog = fogAt(skyBase(colortex6, dir, sunDir), dist, dir, outside, lm.y, rainStrength, lightDir, lightColor, skyLight);
#ifdef CLOUD
    fog.a = 1.0 - exp(-dist * 0.0022);                                          // 云比视距远得多，不能跟着视距边缘一起消失
#endif
    gl_Position = ftransform();
    gl_Position.xy += jitter() * gl_Position.w;
}
