// 一天走到哪了，今晚的月亮有多圆。光（env.glsl）、雾（fog.glsl）、夜空（prepare.fsh）都看它，三处才不会各变各的
#ifndef TIMES_READY
#define TIMES_READY
uniform float sunAngle;                 // 0 日出，0.25 正午，0.5 日落，0.75 半夜

/** 现在是哪一段：x 日出前后，y 白天正中，z 日落前后，各 0 到 1，加起来不到 1 的那部分是夜里。段和段之间慢慢过渡：早上八点算完全到了白天，下午四点往后慢慢变成傍晚。 */
vec3 partOfDay() {
    float turn = sunAngle * 6.2831853, high = sin(turn), noon = smoothstep(0.25, 0.70, high), side = smoothstep(-0.22, -0.05, high) * (1.0 - noon);
    return cos(turn) > 0.0 ? vec3(side, noon, 0.0) : vec3(0.0, noon, side);
}
/** 早、中、晚、夜里各调了一个数，按现在的时间取。 */
float byTime(float dawn, float noon, float dusk, float night) { vec3 d = partOfDay(); return dot(d, vec3(dawn, noon, dusk)) + (1.0 - d.x - d.y - d.z) * night; }

/** 月亮圆缺让夜里亮多少、暗多少。phase 是 0 满月、4 新月；low、high 是新月和满月各乘多少。 */
float moonly(int phase, float low, float high) { return mix(1.0, mix(low, high, abs(1.0 - float(phase) / 4.0)), MOON_PHASE_LIGHT); }
#endif
