// 画面要乘多少倍，“鲜艳”和暗处褪色现在能用几成。final.csh 算调色表时用；开着左右对比时，final.vsh 也用
uniform ivec2 eyeBrightnessSmooth;
uniform float nightVision, rain_gather;
uniform vec3 sunPosition;
/** 画面要乘多少倍。own 是菜单里的亮度，adapt 是眼睛适应多少，limit 是暗处最多提亮多少，vision 是夜视有多亮。 */
float exposure(float own, float adapt, float limit, float vision) {
    vec2 e = saturate(vec2(eyeBrightnessSmooth) / 240.0);
    float bright = max(e.y * e.y, e.x * 0.35), power = own * LOOK_EXPOSURE * mix(mix(1.0, 1.55, adapt * limit), 0.98, sqrt(bright)) * (1.0 + nightVision * 2.5 * vision);      // 进屋、下矿时眼睛慢慢适应
#if !defined NETHER && !defined END && !defined TWILIGHT
    power *= 1.0 - 0.13 * adapt * e.y * smoothstep(0.05, 0.40, dot(normalize(sunPosition), gbufferModelView[1].xyz)) * (1.0 - rain_gather);       // 大太阳底下眯起眼睛，亮处不刺眼，影子也更沉
#endif
    return power;
}
float roofless() { return saturate(float(eyeBrightnessSmooth.y) / 240.0 * 1.4 - 0.2); }
/** 暗处褪色褪几成。开到一半只管露天，再高洞里也褪：矿石要分得清。 */
float fadingNow() { return mix(saturate(2.0 * DARK_FADE - 1.0), DARK_FADE, roofless()); }
/** “鲜艳”能加几成：露天的夜里少加，不然火把照着的草是荧光绿的。 */
float lushNow() {
#if !defined NETHER && !defined END && !defined OTHER
    return mix(1.0, 0.35, roofless() * smoothstep(0.16, -0.08, dot(normalize(sunPosition), gbufferModelView[1].xyz)));
#else
    return 1.0;
#endif
}
