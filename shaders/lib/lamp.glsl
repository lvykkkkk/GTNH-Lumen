// 附近的灯是什么颜色。要先引入 light.glsl
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform sampler3D glow_at;
/** 这个地方的灯光是什么颜色。 */
vec3 lampAt(vec3 p, bool alone) {
    if (!nearEnough(p)) return plainLamp();
    vec3 at = fract((p + cameraPosition) / vec3(VOX)), l = textureLod(glow_at, at, 0.0).rgb;
    float peak = max(l.r, max(l.g, l.b));
    if (alone && peak < 0.002) return mix(vec3(1.0), plainLamp(), peak * 500.0);            // 附近没有灯却很亮，是东西自己发亮，用白光
    vec3 tint = mix(l, vec3(luma(l)), 0.14) / max(mix(peak, luma(l), 0.35), 1e-6);                            // 深蓝、深红的灯不会显得太暗
    if (LAMP_SATURATION != 1.0) { float was = luma(tint); tint = pow(max(tint, vec3(0.0)), vec3(LAMP_SATURATION)); tint *= was / max(luma(tint), 1e-4); }       // 乘方而不是拉开，再浓也不会变成纯色
    vec3 e = abs(p) / (vec3(VOX) * 0.5);
    return max(mix(plainLamp(), tint, smoothstep(0.0, 0.002, peak) * (1.0 - smoothstep(0.75, 0.95, max(e.x, max(e.y, e.z))))), vec3(0.02));
}
#endif

/** 这个地方被什么颜色的灯照着。level 是方块光，hand 是灯光里有几成是手里的（handAim）。alone 是东西自己可能会发亮。 */
vec3 lampHere(vec3 p, float level, float hand, bool alone) {
#ifdef COLORED_LIGHT
    vec3 lamp = lampWith(1.0);
    if (level > 0.02) lamp = mix(lampAt(p, alone), lamp, hand);
    return lamp;
#else
    return lampWith(hand);
#endif
}
