// 飘在空中的东西：粒子、雨雪。自己算好光，画到单独一层，等水面画完再叠上去（water2.fsh）。
// 加载器在延迟光照之前就画它们：混进材质里会被再照一次，在水面前面的还会被水盖住。
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#include "/lib/haze.glsl"
#ifdef WEATHER
#include "/lib/flash.glsl"
flat out vec4 look;             // 雨雪：留下几成、有多实、多大、斜得多厉害
flat out float thin;            // 近处的雨丝画细一半，不然是一根根粗白条
#endif
#ifdef WINTER_RAIN
flat out float icy;             // 季节里这里该下雪，可游戏给的是雨：雨帘是 1 就改画雪花，水花是几就藏掉几成
#endif
#if SMOKE > 0 && !defined WEATHER && !defined CLOUD
#define PUFFS
#include "/lib/wind.glsl"
flat out float puff;            // 是不是火和机器上面的烟团。配套模组画的，横着的贴图坐标多出 8（Smoke.java）
#endif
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
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    vec3 world = (gbufferModelViewInverse * view).xyz;
#ifdef PUFFS
    puff = step(7.5, uv.x);
    if (puff > 0.5) {
        uv.x -= 8.0;
        world.xz += DOWNWIND * (gl_MultiTexCoord1.x / 256.0) * mix(0.75, 1.25, saturate(WIND_PACE - 0.5));                 // 放灯光的地方放的是被风吹出去几格
        view = gbufferModelView * vec4(world, 1.0);
        lm.x = 0.0;
    }
#endif
#ifdef WEATHER
    Rain r = rainNow();
    look = vec4(mix(0.60, 1.0, smoothstep(0.0, 0.7, r.size)), smoothstep(0.35, 0.90, r.gather) * RAIN_STREAKS * underRain(), r.size, (mix(0.05, 0.24, r.size) + 0.12 * r.storm + 0.10 * r.snow) * min(STORM_WIND, 2.0) * RAIN_SLANT);
    // 一整片雨帘是几百张纸叠起来的，很费显卡。雨小就少画几张，大雨也不用全画
    bool skip = look.y < 0.02 || chance(gl_InstanceID + gl_VertexID / 4, 71) > mix(0.50, 0.82, r.size) * RAIN_DENSITY;
#endif
    place = world;
#ifdef WEATHER
    vec2 what = fallsAt(world);
    thin = length(world.xz) < 7.0 && what.x > what.y ? 2.0 : 1.0;
#ifdef WINTER_RAIN
    // 游戏画雨帘时，贴图横着正好从 0 到 1；画雪帘时是错开的。装了模组，它已经让游戏直接画雪了（图上记着 2），这里不用再换
    bool streaks = abs(uv.x - floor(uv.x + 0.5)) < 1e-4, done = helped() && texelFetch(weather_map, ivec2(1, 64), 0).b * 255.0 > 1.5;
    icy = streaks && !done && chance(gl_InstanceID + gl_VertexID / 4, 72) * (what.x + what.y) < what.y ? 1.0 : 0.0;
#endif
#elif defined WINTER_RAIN
    vec2 what = fallsAt(world);
    icy = what.y / max(what.x + what.y, 1e-3) * smoothstep(0.6, 0.8, lm.y);
#endif
    float dist = length(world);
    vec3 dir = world / max(dist, 1e-3), sunDir, lightDir, lightColor, skyLight, bounce, a, b;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, a, b);
#if defined NETHER || defined END
    const float outside = 1.0;
#else
    float outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    caveEyes = 1.0 - outside;
    glow = 0.0;
#if defined CLOUD
    light = skyLight * 1.0 + lightColor * 0.42;                                 // 原版的方块云，关掉立体云时才有
#elif defined WEATHER
    light = skyLight * 1.1 + lightColor * 0.5 + looseLight(lm.x, world) * 0.5 + zapOn(vec3(0.0, 1.0, 0.0), flashNow(rain)) * 0.4;
#else
    float open = openSky(lm.y), shadow = smoothstep(0.75, 0.95, open);
#if defined SHADOWS && !defined NETHER
    if (open > 0.02) {
        vec3 p = shadowSpace(world);
        if (max(abs(p.x), abs(p.y)) < 0.97) shadow = textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5 - vec3(0.0, 0.0, 0.0004), 0.0);
    }
#endif
    shadow *= ridgeLit(world);
    light = lightColor * shadow * 0.55 + mix(bounce, skyLight, 0.75) * open * open * 1.30 + looseLight(lm.x, world) + caveLight();
#if defined NETHER && defined PUFFS
    if (puff > 0.5) light += skyLight * 1.60;                                   // 下界没有天光，烟映着四周岩浆的暗红，不然是一团团纯黑
#endif
    // 真的被照亮的，亮度一定是整数级（0 到 15）。模组写死成 220、200 这种，换算过来是 13.75、12.5 级，也是自己发光的；
    // 不分出来的话会被当成火把照亮，白的、青的魔法光效全染成米黄色
    float level = lm.x * 15.0;
    glow = lm.x > 0.985 ? 1.0 : lm.x > 0.7 && abs(level - floor(level + 0.5)) > 0.06 ? 0.5 : 0.0;
#endif
    fog = vec4(0.0);
#ifdef CLOUD
    if (isEyeInWater == 0) fog = fogAt(skyBase(colortex6, dir, sunDir), dist, dir, outside, lm.y, rainHaze(rain), lightDir, lightColor, skyLight);                 // 原版的云比山高，一片又很大，有的顶点在镜头背后，查不到那里的空气
#else
    if (isEyeInWater == 0) fog = hazeAt(colortex6, view.z < -0.05 ? screenFromView(view.xyz).xy : vec2(0.5), hillsNow(), dist, dir, sunDir, outside, lm.y, rainHaze(rain), lightDir, lightColor, skyLight);
#endif
#ifdef CLOUD
    fog.a = 1.0 - exp(-dist * 0.0022);                                          // 云比视距远得多，不能跟着视距边缘一起消失
#endif
    gl_Position = gl_ProjectionMatrix * view;
#ifdef WEATHER
    if (skip) gl_Position = vec4(-2.0, -2.0, -2.0, 1.0);
#endif
    gl_Position.xy += jitter() * gl_Position.w;
}
