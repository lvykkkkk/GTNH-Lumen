// 远处的雾，让地形融进天空，也盖住视距边缘；还有贴着地面的薄雾
#include "/lib/distant.glsl"
#include "/lib/weather.glsl"
uniform float sunAngle;                 // 0 日出，0.25 正午，0.5 日落，0.75 半夜
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif

#ifdef OTHER
uniform float fogStart, fogEnd;
/** 模组自己设定的浓雾，像金星那种。平常的雾只遮住视距边缘，不算。 */
float thickFog(float dist) { return fogEnd > 0.0 && fogEnd < far * 0.8 ? smoothstep(min(fogStart, fogEnd * 0.5), fogEnd, dist) * SPACE_THICK_FOG : 0.0; }
#endif

float airy = 1.0;                       // 有没有空气，真空里不起雾
float covered = 0.0;                    // 头顶被雨云盖住了多少，画之前填好

/** 空气有多浑浊，0 到 1。outside 是人在不在室外（天光 0 到 1），wet 是雨雪有多密（rainHaze）。 */
float airFog(float dist, float worldY, float outside, float wet) {
#ifdef NETHER
    return 1.0 - exp(-dist * 0.0085 * NETHER_FOG - pow4(dist / SIGHT) * 3.0 * min(NETHER_FOG * 2.0, 1.0));
#endif
    float air = 1.0 - exp(-dist * (0.00050 * FOG_AMOUNT * MODE_HAZE * LOOK_FOG * WORLD_HAZE * airy + wet * 0.0024 * RAIN_FOG * MODE_RAIN) * mix(1.0, exp(-max(worldY - 70.0, 0.0) * 0.02), 0.6));
    float edge = FOG_EDGE < 1.0 ? smoothstep(SIGHT * FOG_EDGE, SIGHT, dist) : 0.0;
    float all = max(air * (0.35 + 0.65 * outside), edge);
#ifdef OTHER
    all = max(all, thickFog(dist));
#endif
    return all;
}

/** 贴着地面、水面的薄雾：沿 dir 看出去 dist 格，一路上穿过多少，0 到 1。 */
float mist(float dist, vec3 dir) {
    float s = sunAngle, dawn = s < 0.5 ? 1.0 - smoothstep(0.030, 0.110, s) : smoothstep(0.88, 0.97, s), dusk = smoothstep(0.42, 0.49, s) * (1.0 - smoothstep(0.52, 0.60, s)), night = smoothstep(0.50, 0.58, s);
    float now = GROUND_FOG_WHEN == 0 ? dawn : GROUND_FOG_WHEN == 1 ? max(dawn, dusk) : GROUND_FOG_WHEN == 2 ? 1.0 : max(dawn, night);
    if (now <= 0.0) return 0.0;
    // 雾顶以下一样浓，往上越来越淡。沿着视线把浓度加起来有现成的公式
    const float H = 4.0;
    vec2 y = vec2(cameraPosition.y, cameraPosition.y + dir.y * dist) - GROUND_FOG_TOP, sum = mix(y, H * (1.0 - exp(-max(y, 0.0) / H)), step(0.0, y));
    float thick = abs(y.y - y.x) > 0.05 ? (sum.y - sum.x) / (y.y - y.x) : exp(-max(y.x, 0.0) / H);
    // 一团浓一团淡，慢慢飘
    vec2 to = cameraPosition.xz + dir.xz * min(dist, 90.0), half_way = cameraPosition.xz + dir.xz * min(dist * 0.5, 45.0), drift = frameTimeCounter * vec2(0.0021, 0.0009);
    float puff = textureLod(noisetex, to / 90.0 + drift, 0.0).b * 0.6 + textureLod(noisetex, half_way.yx / 57.0 - drift, 0.0).b * 0.4;
    return 1.0 - exp(-dist * thick * 0.0080 * MIST * now * (0.30 + 1.40 * puff));
}
/** 薄雾的颜色：主要是天光，朝着太阳看时被照亮一些。 */
vec3 mistColor(vec3 dir, vec3 lightDir, vec3 lightColor, vec3 skyLight) { return skyLight * 0.50 + lightColor * (0.022 + 0.16 * phaseMie(dot(dir, lightDir), 0.55)); }

/** 所有的雾加在一起，用的时候交给 veil。background 是那个方向的天空，open 是被看的地方露不露天。 */
vec4 fogAt(vec3 background, float dist, vec3 dir, float outside, float open, float wet, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
#if defined OTHER && !defined TWILIGHT
    airy = saturate(luma(background) * 20.0);
#endif
    if (wet > 0.02) wet *= 0.62 + 0.76 * textureLod(noisetex, dir.xz / (abs(dir.x) + abs(dir.z) + 1e-3) * 0.42 + frameTimeCounter * vec2(30.0, 12.0) / 3600.0, 0.0).b;             // 雨幕有密有疏，慢慢扫过去
    vec4 fog = vec4(background * mix(0.12, 1.0, max(outside, open)), airFog(dist, cameraPosition.y + dir.y * dist, outside, wet));
#if !defined NETHER && !defined END && !defined OTHER
    if (MIST > 0.0) {
        float m = mist(dist, dir) * outside, all = 1.0 - (1.0 - fog.a) * (1.0 - m);
        fog = vec4((fog.rgb * fog.a * (1.0 - m) + mistColor(dir, lightDir, lightColor, skyLight) * m) / max(all, 1e-4), all);
    }
#endif
    return fog;
}

/** 隔着这么多空气看过去是什么样。空气散掉的蓝光比红光多，所以远山先发蓝，再远才发白。 */
vec3 veil(vec3 c, vec4 fog) {
#if defined NETHER || defined END || defined OTHER
    return mix(c, fog.rgb, fog.a);
#else
#ifdef DISTANT_HORIZONS
    const vec3 BLUER = vec3(0.72, 1.0, 1.42);
#else
    const vec3 BLUER = vec3(0.92, 1.0, 1.10);                   // 没有远景时，雾多半是用来遮视距边缘的，太蓝会像一圈青色的影子
#endif
    return mix(c, fog.rgb, 1.0 - pow(vec3(1.0 - fog.a), mix(BLUER, vec3(1.0), covered)));
#endif
}
