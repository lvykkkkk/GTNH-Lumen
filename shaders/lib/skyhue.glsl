// 菜单里给天空调的几样：多亮、晚霞什么颜色、极光照下来的光。天空、云、地面都从这里取，几边才对得上
#ifndef SKY_HUE_READY
#define SKY_HUE_READY
#include "/lib/weather.glsl"
#include "/lib/term.glsl"
uniform int worldTime;
uniform float day_now;                    // 今天是哪一天，见 shaders.properties

// ---------- 多亮 ----------
/** 白天、夜里的天空比平常亮多少。只乘在看得见的天、远处的雾和倒影上；照在地上的天光是直接查图的（env.glsl），不走这里，天调得再暗，影子里也不会黑成一团。
    下雨时慢慢回到 1：天边要和雨云一样亮。 */
float skyGain(float sunY) {
#if defined NETHER || defined END || defined OTHER
    return 1.0;
#else
    float day = mix(1.0, SKY_BRIGHTNESS, smoothstep(0.0, 0.26, sunY)), night = mix(1.0, NIGHT_SKY, smoothstep(-0.08, -0.26, sunY));
    return mix(day * night, 1.0, smoothstep(0.0, 0.7, rain_gather));
#endif
}
/** 云映着天，天变亮变暗，云的背光面也跟着变一些，不然夜里会像一团黑烟，或者比天还亮。 */
float skyOnClouds(float sunY) {
    float g = skyGain(sunY);
    return sunY > 0.0 ? sqrt(g) : g < 1.0 ? 0.35 + 0.65 * g : g;
}

// ---------- 晚霞 ----------
// NEAR、AWAY 是天边朝着太阳、背着太阳的两头，MID 是往上一点，TOP 是头顶；CLOUD 是云边，SUN 是照到地上的阳光再偏多少，GAIN 是整个压暗多少：太亮了红和紫都会洗成白的
#if SUNSET_COLOR == 1          // 金黄
const vec3 DUSK_NEAR = vec3(1.00, 0.50, 0.075), DUSK_AWAY = vec3(1.00, 0.60, 0.34), DUSK_MID = vec3(1.00, 0.68, 0.46), DUSK_TOP = vec3(0.46, 0.56, 0.90), DUSK_CLOUD = vec3(1.00, 0.56, 0.19), DUSK_SUN = vec3(1.00, 1.26, 1.10);
const float DUSK_GAIN = 1.0;
#elif SUNSET_COLOR == 2        // 粉紫
const vec3 DUSK_NEAR = vec3(1.00, 0.24, 0.32), DUSK_AWAY = vec3(0.94, 0.34, 0.70), DUSK_MID = vec3(0.90, 0.36, 0.80), DUSK_TOP = vec3(0.38, 0.30, 0.86), DUSK_CLOUD = vec3(1.00, 0.33, 0.58), DUSK_SUN = vec3(1.05, 0.84, 2.40);
const float DUSK_GAIN = 0.72;
#elif SUNSET_COLOR == 3        // 血红
const vec3 DUSK_NEAR = vec3(1.00, 0.050, 0.010), DUSK_AWAY = vec3(0.84, 0.085, 0.085), DUSK_MID = vec3(0.86, 0.13, 0.11), DUSK_TOP = vec3(0.40, 0.17, 0.31), DUSK_CLOUD = vec3(1.00, 0.12, 0.055), DUSK_SUN = vec3(1.10, 0.50, 0.42);
const float DUSK_GAIN = 0.62;
#elif SUNSET_COLOR == 4        // 蓝紫
const vec3 DUSK_NEAR = vec3(0.86, 0.30, 0.74), DUSK_AWAY = vec3(0.42, 0.34, 1.00), DUSK_MID = vec3(0.46, 0.35, 1.00), DUSK_TOP = vec3(0.17, 0.23, 0.86), DUSK_CLOUD = vec3(0.64, 0.42, 1.00), DUSK_SUN = vec3(0.90, 0.95, 3.20);
const float DUSK_GAIN = 0.72;
#else                          // 自然：天空照大气算出来的，不改
const vec3 DUSK_NEAR = vec3(1.0), DUSK_AWAY = vec3(1.0), DUSK_MID = vec3(1.0), DUSK_TOP = vec3(1.0), DUSK_CLOUD = vec3(1.00, 0.36, 0.20), DUSK_SUN = vec3(1.0);
const float DUSK_GAIN = 1.0;
#endif
/** 太阳贴着地平线时，照下来的光往选中的颜色偏。 */
vec3 duskSun(float sunY) {
#ifdef OTHER
    return vec3(1.0);
#else
    return mix(vec3(1.0), DUSK_SUN, smoothstep(0.40, 0.08, sunY) * min(DUSK, 1.0));
#endif
}

// ---------- 极光 ----------
/** 这会儿极光有多亮，0 到 1。画极光、算它照下来的光都看它。 */
float auroraNow(float sunY) {
#if AURORA == 0 || defined NETHER || defined END || defined OTHER
    return 0.0;
#else
    float much = smoothstep(-0.10, -0.28, sunY) * (1.0 - rain_gather);
#if AURORA == 1
    much *= step(0.74, hash12(vec2(day_now * 3.17 + 0.5, 7.3)));                       // 大约四晚有一晚
#elif AURORA == 3
    much *= smoothstep(0.25, 0.85, rain_snow);                                                 // 脚下是会下雪的地方才有，走出去慢慢淡掉
#endif
    return much;
#endif
}
/** 极光照到地上、水上、云上的光：一整片天的颜色合在一起，慢慢地一明一暗。 */
vec3 auroraLight(float sunY) {
#if AURORA_COLOR == 1
    const vec3 HUE = vec3(0.10, 0.79, 0.92);
#elif AURORA_COLOR == 2
    const vec3 HUE = vec3(0.92, 0.30, 0.70);
#elif AURORA_COLOR == 3
    vec3 HUE = 0.55 + 0.45 * cos(swingAt(0.11) + vec3(0.0, 2.1, 4.2));                         // 彩虹的，照下来的颜色也慢慢换
#else
    const vec3 HUE = vec3(0.16, 0.86, 0.46);
#endif
    return HUE * auroraNow(sunY) * 0.120 * AURORA_LIGHT * AURORA_BRIGHTNESS * (0.84 + 0.16 * sin(swingAt(0.37)) * sin(swingAt(0.83)));
}
#endif
