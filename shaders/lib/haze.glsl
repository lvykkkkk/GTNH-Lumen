// 眼前的雾：fog.glsl 算有多浓，这里管晒不晒得到太阳。要先引 sky.glsl 和 fog.glsl
#include "/lib/ridge.glsl"
/** 从眼睛到 dist 格外的雾，at 是画面上哪里（0 到 1），much 是 hillsNow。雾的颜色是那个方向的天空；山挡着太阳、晒不到的那几成空气，换成只有天光照着的样子。到了视距边缘照旧是天空，不然地形的尽头会露出来。 */
vec4 hazeAt(sampler2D lut, vec2 at, float much, float dist, vec3 dir, vec3 sunDir, float outside, float open, float wet, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
    vec3 c = skyBase(lut, dir, sunDir);
#ifdef RIDGES
    if (much > 0.0 && dist > 24.0) {                                            // 再近的雾薄得看不见，不用查
        float dark = (1.0 - airLit(at, dist, much)) * smoothstep(24.0, 64.0, dist);
        lightColor *= 1.0 - dark;
        dark *= 1.0 - smoothstep(SIGHT * min(FOG_EDGE, 0.98), SIGHT, dist);
        if (dark > 0.0) c = mix(c, min(c, textureLod(lut, vec2(0.80, 0.45), 0.0).rgb * 0.95 + c * 0.10), dark);
    }
#endif
    return fogAt(c, dist, dir, outside, open, wet, lightDir, lightColor, skyLight);
}
