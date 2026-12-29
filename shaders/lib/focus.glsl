// 景深：离焦点多远就该多虚。lens1.fsh 和 lens.fsh 共用
#if DOF_MODE == 1
#include "/lib/notes.glsl"
float focus = 1.0;                                  // 准星对着的东西有多远，pool1.csh 每帧记一次
void findFocus() { focus = 1.0 / clamp(uintBitsToFloat(texelFetch(notes_at, ivec2(FOCUS_NOTE, 0), 0).r), 1e-4, 1.7); }
#else
void findFocus() {}
#endif

/** 离眼睛 z 格的东西有多虚，单位是像素（按 1440 高算）。手上的东西不虚。 */
float blurFrom(float z) {
#if DOF_MODE == 1
    return z < 0.35 ? 0.0 : min(abs(1.0 / focus - 1.0 / z) * 46.0 * smoothstep(0.0, 0.35, abs(z - focus) / focus), 16.0 * DOF_LIMIT) * DOF_STRENGTH * viewHeight / 1440.0;
#elif DOF_MODE == 2
    return smoothstep(DOF_DISTANCE, DOF_DISTANCE * 4.0, z) * 7.0 * min(DOF_LIMIT * 2.3, 1.0) * DOF_STRENGTH * viewHeight / 1440.0;
#elif DOF_MODE == 3
    return z < 0.35 ? 0.0 : min(abs(1.0 - DOF_DISTANCE / z) * 9.0 * smoothstep(0.05, 0.45, abs(z - DOF_DISTANCE) / DOF_DISTANCE), 16.0 * DOF_LIMIT) * DOF_STRENGTH * viewHeight / 1440.0;           // 按比例算：对焦在多远，虚的样子都差不多
#else
    return 0.0;
#endif
}
/** 同上，depth 是深度图里的值。 */
float blurSize(float depth) { return depth < 0.56 ? 0.0 : blurFrom(depth >= 1.0 ? far * 3.0 : viewDepth(depth)); }
