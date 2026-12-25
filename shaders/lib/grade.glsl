// 调色用的小工具：暗处褪色、明暗两色、色弱辅助、颜色级数。都是给 final.fsh 用的

/** 暗处褪色：很暗的时候眼睛分不清颜色，只看得出明暗，而且对蓝绿更敏感。c 是还没调亮度的画面，灯照着的地方够亮，不受影响。 */
vec3 dimEyes(vec3 c, float much) {
    float l = luma(c), dark = 1.0 - smoothstep(-5.5, -1.3, log2(l + 1e-5));
    return mix(c, mix(l, dot(c, vec3(0.05, 0.60, 0.42)), 0.6) * vec3(0.80, 0.97, 1.28), dark * much);
}

// 明暗两色：前一个乘在暗处，后一个乘在亮处
#if SPLIT_TONE == 1                  // 青橙
const vec3 SPLIT_DARK = vec3(0.78, 1.03, 1.16), SPLIT_LIGHT = vec3(1.08, 1.00, 0.85);
#elif SPLIT_TONE == 2                // 蓝金
const vec3 SPLIT_DARK = vec3(0.84, 0.95, 1.38), SPLIT_LIGHT = vec3(1.05, 1.01, 0.84);
#elif SPLIT_TONE == 3                // 绿紫
const vec3 SPLIT_DARK = vec3(0.86, 1.08, 0.88), SPLIT_LIGHT = vec3(1.05, 0.96, 1.08);
#else                                // 粉青
const vec3 SPLIT_DARK = vec3(1.22, 0.88, 1.18), SPLIT_LIGHT = vec3(0.88, 1.03, 1.05);
#endif
vec3 splitTone(vec3 c) {
    float l = luma(c), low = 1.0 - smoothstep(0.10, 0.60, l), high = smoothstep(0.40, 0.90, l);
    vec3 to = max(c * (1.0 + ((SPLIT_DARK - 1.0) * low + (SPLIT_LIGHT - 1.0) * high) * SPLIT_STRENGTH), vec3(0.0));
    to *= l / max(luma(to), 1e-4);                                            // 只换颜色，明暗不动
    float peak = max(to.r, max(to.g, to.b));
    return peak > 1.0 ? mix(vec3(l), to, (1.0 - l) / max(peak - l, 1e-4)) : to;           // 太亮的地方往灰里收一点，不能溢出，不然明暗就变了
}

/** 色弱辅助。分不清红绿的眼睛，看红和绿都落在同一种黄上，“红比绿多多少”这个差别他们看不见；分不清蓝绿的，看不见的是“蓝比绿多多少”。
    把看不见的差别换成看得见的加回去：前一种换成多一点蓝还是少一点蓝，后一种换成偏红还是偏绿。灰色没有差别，不会变。 */
vec3 colorHelp(vec3 screen) {
    vec3 c = pow(screen, vec3(2.2));
#if COLOR_HELP == 1                  // 红色弱：看红色还会偏暗，顺便提亮一点
    c += (c.r - c.g) * vec3(0.08, 0.02, 0.40);
#elif COLOR_HELP == 2                // 绿色弱
    c += (c.r - c.g) * vec3(0.0, -0.045, 0.37);
#else                                // 蓝色弱
    c += (c.b - c.g) * vec3(0.33, -0.10, 0.0);
#endif
    return pow(saturate(c), vec3(1.0 / 2.2));
}

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
/** 颜色只剩几档。cell 是第几个大像素，相邻的错开着往上凑、往下凑，远看还是平滑的。 */
vec3 fewColors(vec3 c, ivec2 cell) {
    float shift = (BAYER[(cell.x & 3) + (cell.y & 3) * 4] + 0.5) / 16.0 - 0.5;
#if RETRO_COLORS == 1                // 四色绿屏
    const vec3 GREENS[4] = vec3[4](vec3(0.06, 0.20, 0.09), vec3(0.19, 0.38, 0.19), vec3(0.54, 0.67, 0.12), vec3(0.76, 0.82, 0.24));
    return GREENS[int(clamp(pow(luma(c), 0.85) * 3.0 + 0.5 + shift, 0.0, 3.0))];
#else
    const float STEPS = float(RETRO_COLORS) - 1.0;
    return clamp(floor(c * STEPS + 0.5 + shift), 0.0, STEPS) / STEPS;
#endif
}
