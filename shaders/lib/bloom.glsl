/** 把光晕盖到画面上：画面乘 a 再加 rgb。glow 是模糊好的亮光。 */
vec4 bloomOver(vec3 glow) {
    if (BLOOM_TINT != 0.0) glow *= BLOOM_TINT > 0.0 ? mix(vec3(1.0), vec3(1.60, 0.88, 0.10), BLOOM_TINT) : mix(vec3(1.0), vec3(0.30, 0.96, 2.10), abs(BLOOM_TINT));
    const float SOFT = BLOOM_STRENGTH * LOOK_BLOOM * MODE_BLOOM;
    float veil_ = min(0.05 * SOFT * smoothstep(0.35, 2.2, luma(glow)), 0.6);                     // 四周不够亮就不混，暗的颜色才不会蒙上一层灰
    return vec4(glow * veil_ + glow * glow / (glow + 0.9) * 0.16 * SOFT, 1.0 - veil_);
}
