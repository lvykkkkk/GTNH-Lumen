// 空气里的光柱。地面上的（half.fsh）和天空里的（cloud.fsh）都用
#include "/lib/ridge.glsl"
/** 近处的空气被太阳照亮了多少。查影子图，所以树缝、窗户里照进来的光是一道一道的。
    gapHere、hillGap 由引它的程序给：人这里太阳有没有被云、被远处的山挡住。 */
float shafts(vec3 dir, float dist, float noise, int steps) {
#if defined LIGHT_SHAFTS && defined SHADOWS
    const float NEAR = 96.0;
    float reach = min(dist, NEAR), sum = 0.0;
    if (lightDir.y > 0.60 && SHAFT_NOON <= 1.5) steps = min(steps, 4);                                       // 正午的光柱很淡，少取几次
    steps = clamp(int(float(steps) * reach / NEAR + 1.5), 2, steps);                    // 路程短的不用走那么多步，每一步隔多远是一样的
    float each = 1.0 / float(steps);
    vec3 size = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z), from = size * shadowModelView[3].xyz + vec3(0.0, 0.0, shadowProjection[3].z), way = size * (mat3(shadowModelView) * dir) * reach;           // 视线在影子图里也是一条直线，起点和方向换算一次就行，见 shadowSpace
    for (int i = 0; i < steps; i++) {
        vec3 p = from + way * pow((float(i) + noise) * each, 1.35);
        sum += max(abs(p.x), abs(p.y)) > 0.97 ? 1.0 : textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5, 0.0);
    }
    sum *= (1.0 - exp(-reach * 0.013)) * each;
    return sum * gapHere * hillGap;
#else
    return 0.0;
#endif
}

#ifdef CLOUD_BEAMS
const float NEAR_AIR = 96.0;
/** 光柱最远算到哪：云底为止。 */
float airEnd(vec3 dir, float end) { return min(dir.y > 0.001 ? min(end, (CLOUD_LOW + 20.0 - eyeHigh(weatherNow())) / dir.y) : end, 2600.0); }
/** 远处的空气，从 96 格外一直算到 end 格：看每一段有没有被云挡着太阳。从云缝里漏下来的光，就是这样一道一道的。山挡住的那几成，由叫它的地方再乘 airLit：写在这里面的话，画半分辨率的那一步要慢一成。 */
float farAir(vec3 dir, float end, float noise, int steps) {
    const float HAZE = 0.0010;                                                          // 空气很薄，走上千格才看得出来
    end = airEnd(dir, end);
    if (end <= NEAR_AIR) return 0.0;
    float a = exp(-NEAR_AIR * HAZE), b = exp(-end * HAZE), sum = 0.0;
    for (int i = 0; i < steps; i++) sum += cloudGap(cameraPosition - dir * log(mix(a, b, (float(i) + noise) / float(steps))) / HAZE, lightDir);
#ifdef MIXED_CLOUDS
    return mix(gapHere, sum / float(steps), smoothstep(0.12, 0.42, lightDir.y)) * (a - b);              // 太阳低的时候，立体图里记的不是真正朝太阳的那条路，照人这里看得见多少太阳算
#else
    return sum / float(steps) * (a - b);
#endif
}
#endif
