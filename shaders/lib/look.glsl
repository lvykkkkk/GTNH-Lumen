// 把场景里的亮度变成屏幕上的颜色，全部调色都在这里：暗处褪色、亮度、色温、色调曲线、浓淡、对比、暗部和高光……
// 平时由 final.csh 每帧算成一张 48×48×48 的表，最后一步每个像素只查一次：直接算的话，每个像素都要开方、取对数、过几段曲线。
// 开着左右对比时两边不一样，就直接算。要先引入 grade.glsl
const float TABLE = 48.0, TABLE_LOW = 0.008, TABLE_WIDE = 0.08138;          // 表有多大；从多暗开始按倍数分格；1 除以 log2(40 / 0.008 + 1)，最亮管到 40。查表用的是乘过 expose 的亮度

// 左右对比：左半边把“画面色彩”那一页全当成没调过。own 是菜单里调的，plain 是没调过的
#if COMPARE_VIEW == 1
bool mine = true;
#define OWN(own, plain) (mine ? own : plain)
#else
#define OWN(own, plain) own
#endif

// ---------- 明暗曲线：很亮的光怎么压进屏幕能显示的范围 ----------

vec3 aces(vec3 x) { return saturate(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)); }
float aces(float x) { return saturate(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)); }

/** 胶片：先按“亮了几档”换算，再过一条 S 形曲线。高光慢慢发白，不会一片死白。 */
vec3 film(vec3 c) {
    c = max(mat3(0.856, 0.125, 0.060, 0.094, 0.775, 0.094, 0.050, 0.100, 0.846) * c, vec3(1e-6));       // 颜色先互相掺一点，太艳的光才会变白。红的多掺给绿、少掺给蓝，火焰是往黄里白，不是往粉里白
    vec3 v = saturate((log2(c / 0.18) + 7.2) / 12.2);
    v = v * v * (3.0 - 2.0 * v) * 0.62 + v * v * v * (v * (v * 6.0 - 15.0) + 10.0) * 0.38;
    v = pow(v, vec3(2.05));
    return saturate(mat3(1.196, -0.165, -0.085, -0.128, 1.299, -0.128, -0.068, -0.134, 1.213) * v);
}
vec3 toneBy(int curve, vec3 c) {
#ifdef LIFELIKE
    if (curve == 0) curve = 1;
#endif
    if (curve == 1) {
        c *= 0.32;
        float peak = max(c.r, max(c.g, c.b)) + 1e-5;
        return mix(film(c), c / peak * film(vec3(peak)).g, 0.30);                               // 留三成原来的颜色，火和岩浆才不会洗得太白
    }
    if (curve == 2) {                   // 柔和
        c *= 0.62;
        return saturate(c * (1.0 + c / 20.0) / (1.0 + c) * 1.30);
    }
    if (curve == 3) {                   // 原色：0.7 以下原样，再亮的才压
        c *= 0.62;
        float peak = max(c.r, max(c.g, c.b));
        if (peak <= 0.70) return c;
        float to = 1.0 - 0.09 / (peak - 0.70 + 0.30);
        return mix(c * to / peak, vec3(to), 1.0 - 1.0 / (0.15 * (peak - to) + 1.0));
    }
    if (curve == 4) {                   // 清淡：只压明暗，再把颜色冲淡，越亮越淡；最亮也不到全白
        float l = luma(c) + 1e-5, to = 0.90 * l / (l + 0.74) * l / (l + 0.03);
        c = mix(vec3(to), c / l * to, mix(0.84, 0.52, smoothstep(0.10, 0.85, to)));
        float peak = max(c.r, max(c.g, c.b));
        return saturate(peak > 0.97 ? mix(vec3(to), c, (0.97 - to) / max(peak - to, 1e-4)) : c);
    }
    if (curve == 5) c = pow(max(c * 2.2727, vec3(0.0)), vec3(1.20)) * 0.44;                     // 浓烈：先拉开对比，再走电影那条，颜色多留一些
    // 电影：大半按通道压（高光会自然变白，像胶片），小半保住原来的色相，紫色的花不会发蓝
    c *= 0.50;
    float peak = max(c.r, max(c.g, c.b)) + 1e-5;
    return mix(aces(c), c / peak * aces(peak), curve == 5 ? 0.62 : 0.28);
}
vec3 tone(vec3 c) { return toneBy(TONE_CURVE, c); }

/** expose 是乘多少倍，lush 是“鲜艳”能加几成，fading 是暗处褪色褪几成，都在 lib/expose.glsl 里算。 */
vec3 graded(vec3 c, float expose, float lush, float fading) {
    if (DARK_FADE > 0.0 && OWN(true, false)) c = dimEyes(c, fading);
    c *= expose;
    if (OWN(true, false)) c *= vec3(COLOR_RED, COLOR_GREEN, COLOR_BLUE);
    if ((TEMPERATURE != 0.0 || TINT != 0.0) && OWN(true, false)) c *= vec3(1.0 + 0.17 * TEMPERATURE + 0.07 * TINT, 1.0 + 0.02 * TEMPERATURE - 0.09 * TINT, 1.0 - 0.22 * TEMPERATURE + 0.07 * TINT);
    c = OWN(tone(c), toneBy(0, c));

    // 到这里已经是屏幕上的颜色了，下面都是调味
    float l = luma(c);
#ifdef LIFELIKE
    float vivid = LOOK_SATURATION * 0.95;
#else
    float vivid = LOOK_SATURATION;
#endif
    if (vivid < 1.0 && vivid > 0.0) vivid = mix(vivid, 1.0, 0.75 * smoothstep(0.40, 0.90, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))));         // 偏灰的风格里，火、岩浆这些很艳的颜色少洗一点，不然会发粉
    // 加浓的时候，本来就艳的少加：不然青铜会变成大红，草变成荧光绿
    float full = 1.02 * OWN(SATURATION, 1.0) * vivid, own = 1.0 - min(c.r, min(c.g, c.b)) / max(max(c.r, max(c.g, c.b)), 1e-4);
    c = mix(vec3(l), c, full > 1.0 ? 1.0 + (full - 1.0) * lush * sqrt(saturate(1.0 - own)) : full);
    if (VIBRANCE != 0.0 && OWN(true, false)) c = mix(vec3(l), c, 1.0 + VIBRANCE * sqr(1.0 - saturate(max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)))));
    if ((DARK_SATURATION != 1.0 || BRIGHT_SATURATION != 1.0) && OWN(true, false)) { float m = luma(c); c = mix(vec3(m), c, mix(mix(DARK_SATURATION, 1.0, smoothstep(0.02, 0.22, m)), BRIGHT_SATURATION, smoothstep(0.25, 0.75, m))); }
    if (HUE_TURN != 0.0 && OWN(true, false)) {                                                  // 绕着灰色那根轴转，明暗不变
        const float A = HUE_TURN * 0.785398;
        const vec3 AXIS = vec3(0.57735027);
        c = max(c * cos(A) + cross(AXIS, c) * sin(A) + AXIS * dot(AXIS, c) * (1.0 - cos(A)), 0.0);
        c *= l / max(luma(c), 1e-4);
    }
    float least = min(c.r, min(c.g, c.b));
    if (least < 0.0) c = mix(vec3(l), c, l / max(l - least, 1e-4));                             // 浓过头的往回收一点，不让哪个通道变成负的，颜色才不会串
    c = saturate(c);
    c = mix(c, c * c * (3.0 - 2.0 * c), 0.26);                                                 // 稍微拉开明暗
    c = pow(saturate(c), vec3(1.0 / 2.2));
    float K = OWN(CONTRAST, 1.0) * LOOK_CONTRAST, LIFT = OWN(SHADOW_LIFT, 0.0) + LOOK_LIFT + MODE_LIFT;
    if (K > 1.0) c = saturate(c + (K - 1.0) * (c - 0.43) * 4.0 * c * (1.0 - c));                  // 拉开对比：两头不动，暗处不会被直接压没
    else if (K < 1.0) c = saturate((c - 0.43) * K + 0.43);
    if (MIDTONE != 1.0 && OWN(true, false)) c = pow(c, vec3(1.0 / MIDTONE));
    if (LIFT != 0.0) { vec3 d = 1.0 - c; c = saturate(c + LIFT * 1.15 * c * d * d * d * d + max(LIFT, 0.0) * 0.012); }
    if (HIGHLIGHT_SOFT > 0.0 && OWN(true, false)) c -= HIGHLIGHT_SOFT * 0.24 * smoothstep(0.55, 1.0, l) * c;
    if ((BLACK_LEVEL != 0.0 || WHITE_LEVEL != 0.0) && OWN(true, false)) {
        const float FLOOR_ = 0.12 * max(BLACK_LEVEL, 0.0), CUT = 0.12 * abs(min(BLACK_LEVEL, 0.0)), FULL = 1.0 - 0.22 * max(WHITE_LEVEL, 0.0), MOST = 1.0 - 0.20 * abs(min(WHITE_LEVEL, 0.0));            // 最暗处垫到多亮；从多亮起才不是黑；多亮就算全白；最亮到多亮
        c = saturate((c - CUT) / (FULL - CUT)) * (MOST - FLOOR_) + FLOOR_;
    }
#if STYLE > 0
    c = saturate(c * mix(LOOK_DARK, LOOK_LIGHT, smoothstep(0.0, 0.85, luma(c))));
#endif
#if SPLIT_TONE > 0
    if (OWN(true, false)) c = splitTone(c);
#endif
#if COLOR_HELP > 0
    if (OWN(true, false)) c = colorHelp(c);
#endif
    return saturate(c);
}
