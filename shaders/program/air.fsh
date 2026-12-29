#include "/lib/common.glsl"
#include "/lib/pool.glsl"
uniform sampler2D gtexture;
uniform ivec4 blendFunc;
in vec2 uv;
in vec4 tint, fog;
in vec3 light;
in vec3 place;
flat in float glow;
#if SMOKE > 0 && !defined WEATHER && !defined CLOUD
#define PUFFS
flat in float puff;
uniform sampler2D depthtex1;
#endif
#ifdef WEATHER
flat in vec4 look;
flat in float thin;
#include "/lib/wind.glsl"
#define DRIFT (-DOWNWIND)                    // 风从哪边来
#endif
#ifdef WINTER_RAIN
flat in float icy;
#ifdef WEATHER
/** 该下雪、游戏却画成雨帘的地方，自己画雪花：和游戏的雪花一样，是一小格一小格的点、十字、叉、菱形。p 是在帘子上的位置（x 横着、y 往上，按格算），seed 是哪一帘，much 是有多密。
    叠四层，每一层、每一帘落得快慢不同，每一片的大小、样子、左右飘也不同，看不出一列一列的。返回这一点有没有雪花。 */
float flakesAt(vec2 p, vec2 seed, float much) {
    const vec2 ROOM = vec2(0.5, 0.6);                                                         // 一片雪花占多大一块地方
    for (int i = 0; i < 4; i++) {
        vec2 own_ = seed + vec2(float(i) * 31.7, float(i) * 17.3);
        float turns = 64.0 * floor(mix(0.25, 0.75, hash12(own_)) / ROOM.y * 56.25 + 0.5);         // 一小时落过几块。凑成 64 的倍数，计时归零那一下才接得上
        float y = p.y / ROOM.y + frameTimeCounter * (turns / 3600.0), row = mod(floor(y), 64.0);
        vec2 q = vec2(p.x / ROOM.x + 7.0 * hash12(vec2(row, 8.7) + own_), y), c = floor(q);           // 每一排左右错开得都不一样，竖着才连不成线
        float h = hash12(vec2(c.x, row) + own_ * 1.37 + 5.1);
        if (h > much) continue;
        vec2 at = vec2(0.5 + 0.40 * (fract(h * 57.0) - 0.5) + 0.20 * sin(swingAt(mix(0.6, 1.8, fract(h * 91.0))) + h * 400.0), 0.5 + 0.60 * (fract(h * 131.0) - 0.5));
        vec2 g = abs(floor((q - c - at) * ROOM * (fract(h * 211.0) < 0.35 ? 42.0 : 64.0) + 0.5));             // 离这一片的中心几小格
        float kind = fract(h * 17.0), far_ = g.x + g.y;
        if (max(g.x, g.y) < 1.5 && (kind < 0.40 ? far_ < 0.5 : kind < 0.62 ? far_ < 1.5 : kind < 0.82 ? g.x == g.y : far_ == 1.0)) return 1.0;
    }
    return 0.0;
}
#endif
#endif
/* RENDERTARGETS: 8,9,7 */
layout(location = 0) out vec4 layer;            // 已经乘好透明度的颜色
layout(location = 1) out vec4 away;             // 离眼睛多远，和水面比前后
layout(location = 2) out vec4 mark;             // 哪里有粒子和雨雪，合到画面上去的那几步照着它找（lib/pool.glsl）
#ifndef WEATHER
/** 是不是水滴：雨点溅起的水花、树叶和屋檐滴的水。原版把它们画成纯蓝的小方块，天再暗也一样蓝。按贴图上的格子和原来的颜色认，别的粒子碰不着。 */
bool droplet() {
    ivec2 size = textureSize(gtexture, 0);
    if (size.x != size.y || size.x > 512) return false;                              // 方块、物品的大图不是粒子图
    ivec2 cell = ivec2(uv * 16.0);
    vec3 raw = textureLod(gtexture, uv, 0.0).rgb;
    return cell.y == 1 && cell.x >= 3 && cell.x <= 6 && abs(raw.b - 0.8) < 0.01 && raw.r < 0.30 && raw.g > 0.20 && raw.g < 0.43
        || cell.y == 7 && cell.x <= 2 && tint.b > 0.99 && tint.r < 0.21 && tint.g < 0.31;
}
#endif
#ifdef PUFFS
/** 火和机器上面的烟团。还是一格一格的像素：刚冒出来是实的、发暗、映着火光，越往上越大越淡，边上一格一格地化掉，最后只剩零散的几格。
    tint：红是映着多少火光，绿是冒出来多久了（1 就散完），蓝是烟有多白，透明度是有多浓。 */
void smoke() {
    ivec2 size = textureSize(gtexture, 0);
    vec4 raw = texelFetch(gtexture, clamp(ivec2(uv * vec2(size)), ivec2(0), size - 1), 0);
    float age = tint.g, body = saturate((raw.a - mix(0.02, 0.62, age * age)) * 3.0), dist = length(place);
    float a = ceil(body * 3.0 - 0.02) / 3.0 * tint.a * (SMOKE == 1 ? 0.45 : SMOKE == 2 ? 0.72 : 1.0) * smoothstep(0.8, 3.2, dist);        // 贴着脸的变没，站在烟里也看得见路
    if (a < 0.01) discard;
    float there = texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).r;                          // 碰到树叶、墙的地方化开，不留一刀切的边。是上一帧的深度，差一点不要紧
    if (there < 1.0) {
        vec2 at = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        a *= smoothstep(-0.10, 0.70, viewFromScreen(vec3(at, gl_FragCoord.z)).z - viewFromScreen(vec3(at, there)).z);
        if (a < 0.01) discard;
    }
    vec3 lit = tint.b * mix(0.38, 1.18, saturate(age * 1.7)) * raw.r * light + mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.62, 0.20), tint.r * raw.r) * (tint.r * raw.r * raw.r * 2.4);
    away = vec4(dist);
    mark = vec4(0.0, POOL_AIR, 0.0, 0.0);
    layer = vec4(mix(lit, fog.rgb, fog.a) * a, a);
}
#endif
void main() {
#ifdef PUFFS
    if (puff > 0.5) { smoke(); return; }
#endif
#ifdef WEATHER
    // 风把雨吹斜。雨帘本身不能挪，不然高厂房的墙边会有雨飘进来；只把上面的花纹拉斜：先求出雨帘横着朝哪边，再看风顺着它有多少
    vec3 px = dFdx(place), py = dFdy(place);
    vec2 du = vec2(dFdx(uv.x), dFdy(uv.x)), along = (px.xz * du.x + py.xz * du.y) / max(dot(du, du), 1e-12), at = uv;
    at.x = (at.x - clamp(dot(DRIFT, along), -1.0, 1.0) * look.w * place.y) * thin;
    vec4 c = textureLod(gtexture, at, 0.0) * tint;
#else
    vec4 c = texture(gtexture, uv) * tint;
#endif
#ifdef WEATHER
    // 小雨抽掉一部分雨丝；大雨、大雪再错开叠一层，更密
    vec4 more = look.z > 0.45 ? textureLod(gtexture, at * vec2(1.0, 1.21) + vec2(0.43, 0.37), 0.0) * tint * smoothstep(0.45, 1.0, look.z) : vec4(0.0);
    bool rain = max(c.b - c.r, more.b - more.r) > 0.04;                                   // 雨丝发蓝，雪花是白的
    if (rain) c.a *= step(hash12(vec2(floor(fract(at.x) * 64.0), 7.0)), look.x);
    c = more.a > c.a ? more : c;
#ifdef WINTER_RAIN
    if (icy > 0.5) {
        vec2 p = vec2(uv.x - clamp(dot(DRIFT, along), -1.0, 1.0) * look.w * place.y, place.y + cameraPosition.y);
        c = vec4(vec3(1.0), flakesAt(p, floor(place.xz + cameraPosition.xz - along * (uv.x - 0.5)), mix(0.35, 0.70, look.z)) * tint.a);
        rain = false;
    }
#endif
#endif
    if (c.a < 0.004) discard;
    away = vec4(length(place));
    mark = vec4(0.0, POOL_AIR, 0.0, 0.0);
#if defined NEAR_PARTICLES && !defined WEATHER && !defined CLOUD
    float close = smoothstep(0.4, 1.2, away.x);       // 贴着脸的烟、火星慢慢变没，不糊住眼睛
    if (close < 0.02) discard;
#endif
#ifdef WEATHER
    float a = min(c.a * look.y * (rain ? mix(0.17, 0.26, look.z) : mix(0.70, 0.95, look.z)) * smoothstep(0.5, 2.6, away.x) * mix(rain ? 0.38 : 0.70, 1.0, smoothstep(2.0, 8.0, away.x)), 1.0);               // 近处的淡一些，不然是一根根粗白条，像贴在屏幕上
    if (a < 0.002) discard;                       // 看不见的雨丝不能改写粒子离多远
    layer = vec4(mix(light * (rain ? vec3(0.84, 0.93, 1.0) : vec3(1.1)), fog.rgb, fog.a) * a, a);
#else
    float a = blendFunc.x == 0 ? 1.0 : c.a;     // 没开混合的就是实心的
    vec3 albedo = toLinear(c.rgb);
#ifndef WEATHER
    if (droplet()) {                            // 还是一格一格的像素，换成半透明的水色，亮暗跟着四周走；原来那三种深浅的蓝，变成三种浓淡
        a = mix(0.22, 0.60, smoothstep(0.0, 0.28, c.r)) * mix(0.45, 1.0, hash12(floor((place.xz + cameraPosition.xz) * 5.0))) * RAIN_SPLASH;
#ifdef WINTER_RAIN
        a *= 1.0 - icy;                         // 下的是雪，没有水花
#endif
        if (a < 0.004) discard;
        albedo = vec3(0.36, 0.44, 0.50);
    }
    if (abs(tint.r - 0.4) + abs(tint.g - 0.4) + abs(tint.b - 0.7) < 0.03) { a *= 0.4; albedo = albedo.ggg; }             // 水里漂着的小颗粒，原版也是扎眼的蓝
#endif
#if defined NEAR_PARTICLES && !defined CLOUD
    a *= close;
#endif
    float peak = max(albedo.r, max(albedo.g, albedo.b));
    bool adds = blendFunc.y == 1 && blendFunc.x != 0;
    vec3 shine = adds ? mix(light, vec3(luma(light)), 0.85) : light;                          // 叠加发光的，保持自己的颜色，别染上灯光的暖色
    if (glow > 0.0) shine = vec3(0.5 + (glow > 0.75 ? 6.0 : 2.8) * smoothstep(0.10, 0.85, peak) * peak * GLOW_STRENGTH);
    if (glow > 0.0 || adds) shine *= PARTICLE_GLOW;
    vec3 lit = albedo * shine;
    layer = adds ? vec4(lit * (1.0 - fog.a) * a, 0.0) : vec4(mix(lit, fog.rgb, fog.a) * a, a);       // 叠加发光的只加亮，不挡后面
#endif
}
