// 矿石的矿点发多亮。原版那样的矿石走地形，格雷的矿点走半透明那一层，两边都用它
/** lm 是方块光和天光，at 是这一格的中心（世界坐标）。 */
float oreGlow(vec2 lm, vec3 at) {
    float power = 0.12 * ORE_GLOW;
#if ORE_GLOW_WHEN == 1
    power *= 1.0 - smoothstep(0.35, 0.70, max(lm.x, lm.y));             // 插了火把、晒得到太阳的地方，本来就看得清
#endif
#ifdef ORE_PULSE
    power *= 0.72 + 0.62 * sin(swingAt(2.2) + 6.2831853 * hash12(floor(at.xz) + floor(at.y) * 7.3));               // 每一块各走各的，不会整片一起闪
#endif
    return power;
}
