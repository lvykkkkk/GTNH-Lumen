// 最后一步之前：把全部调色（lib/look.glsl）算成一张表，每帧一次
#include "/lib/common.glsl"
#include "/lib/grade.glsl"
#include "/lib/look.glsl"
#include "/lib/expose.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = ivec3(6, 6, 6);
layout(rgb10_a2) uniform writeonly image3D grade_img;
void main() {
#if COMPARE_VIEW == 0
    float expose = exposure(EXPOSURE, EYE_ADAPT, EYE_LIMIT, NIGHT_VISION);                      // 查表的时候已经乘过了：开着夜视、调得很亮时，暗处的格子才不会显得太粗
    vec3 c = TABLE_LOW * (exp2(vec3(gl_GlobalInvocationID) / ((TABLE - 1.0) * TABLE_WIDE)) - 1.0) / max(expose, 1e-3);
    imageStore(grade_img, ivec3(gl_GlobalInvocationID), vec4(graded(c, expose, lushNow(), fadingNow()), 1.0));
#endif
}
