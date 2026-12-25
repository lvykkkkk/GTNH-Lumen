// 闪电的光。劈下来的那道由游戏画，这里让它照亮云和地面。打雷的时候，远处的云里自己也会闷着闪几下
#include "/lib/weather.glsl"
uniform vec4 lightningBoltPosition;      // 以人为原点；最后一个数是 1 就是正在劈
uniform float rain_bolt;                 // 刚劈完还剩多少余光
#include "/lib/zap.glsl"
const vec3 ZAP = ZAP_TINT * LIGHTNING;

float pulse(float t) { return t < 0.0 ? 0.0 : exp(-t * 13.0); }
/** 这一刻闪得有多亮（最后一个数），和从哪边照过来。整个画面都一样，在顶点里算。 */
vec4 flashNow(Rain r) {
    if (LIGHTNING <= 0.0) return vec4(0.0, 1.0, 0.0, 0.0);
    // 每 3.6 秒掷一次骰子，闪的话连着闪三下
    float beat = frameTimeCounter / 3.6, t = fract(beat) * 3.6;
    int n = int(beat);
    vec4 f = vec4(0.0, 1.0, 0.0, 0.0);
    if (chance(n, 41) < 0.60 * r.storm) {
        float turn = chance(n, 42) * 6.2831853;
        t -= chance(n, 43) * 1.6;
        f = vec4(normalize(vec3(cos(turn), mix(0.20, 0.90, chance(n, 44)), sin(turn))), (pulse(t) + 0.65 * pulse(t - 0.10 - 0.14 * chance(n, 45)) + 0.45 * pulse(t - 0.40)) * mix(0.16, 0.38, chance(n, 46)) * r.storm);
    }
    if (lightningBoltPosition.w > 0.5) {                    // 真的劈下来的，越近越亮，忽明忽暗
        vec3 to = vec3(lightningBoltPosition.x, 70.0, lightningBoltPosition.z);
        float lit = (0.55 + 0.45 * step(0.40, chance(int(frameTimeCounter * 12.0), 47))) * mix(0.45, 1.0, exp(-length(to.xz) / 90.0));
        if (lit > f.w) f = vec4(normalize(to), lit);
    } else if (rain_bolt * 0.72 > f.w) f = vec4(0.0, 0.3, 0.0, rain_bolt * 0.72);                 // 余光不知道该从哪边来，别在头顶亮一团
    return f;
}
/** 闪电照在朝着 n 的表面上。云里闷着闪的，照到地上的很少。 */
vec3 zapOn(vec3 n, vec4 flash) { return ZAP * 2.6 * flash.w * flash.w * (0.18 + 0.82 * saturate(dot(n, flash.xyz)) + 0.12 * saturate(n.y)); }
/** 闪电从里面把云照亮。cloud 是云的颜色，和背后还能透过来多少光。 */
vec3 zapCloud(vec4 cloud, vec3 dir, vec4 flash, vec3 skyLight) {
    float near = saturate(dot(dir, flash.xyz)), thick = clamp(luma(cloud.rgb) / max(luma(skyLight) * 0.10, 1e-4), 0.45, 1.7);          // 顺着云本来的明暗，才看得出一团一团
    return ZAP * flash.w * (1.0 - cloud.a) * thick * (0.10 + 0.55 * pow4(near) + 1.3 * pow(near, 40.0));
}
