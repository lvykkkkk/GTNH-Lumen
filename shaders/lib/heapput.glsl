// 更新写实云立体图的两步（heaps.csh、dusk.csh）都要用的：这一帧轮到哪些柱子，算好的怎么写进图里
#include "/lib/stall.glsl"
/** 图是首尾相接的，边上多抄一圈，查图时接缝处才连得上。 */
void put(ivec2 i, int y, vec4 v) {
    bvec2 first = equal(i, ivec2(0)), last = equal(i, HEAPS.xz - 1);
    ivec2 far_ = ivec2(first.x ? HEAPS.x + 1 : last.x ? 0 : -1, first.y ? HEAPS.z + 1 : last.y ? 0 : -1);
    imageStore(HEAP_IMG, ivec3(i.x + 1, y, i.y + 1), v);
    if (far_.x >= 0) imageStore(HEAP_IMG, ivec3(far_.x, y, i.y + 1), v);
    if (far_.y >= 0) imageStore(HEAP_IMG, ivec3(i.x + 1, y, far_.y), v);
    if (far_.x >= 0 && far_.y >= 0) imageStore(HEAP_IMG, ivec3(far_.x, y, far_.y), v);
}
/** 人在第几格。 */
ivec2 heapMid() { return ivec2(floor((cameraPosition.xz + carried()) / HEAP_CELL)); }
/** 这个线程管十六根柱子，第 k 根这一帧要不要算。part_ 是这根柱子的第几段（一段一段同时算的话）。i 是图里的位置，cell 是装的哪一格。
    一帧更新挨在一起的一大块：算光时每格要在图里查十几次，挨着的查得快得多；云变得慢，块和块的接缝看不出来。变天的那十来秒更新得勤一些，刚卡过一下就一次全更新 */
bool heapDue(int k, int part_, ivec2 mid, Weather w, out ivec2 i, out ivec2 cell) {
    i = ivec2(gl_GlobalInvocationID.xy) + ivec2(k & 3, k >> 2) * 64;
    cell = mid + ((i - mid + 128) & 255) - 128;
    int turn = frameCounter * 7 & 15, share = turning(w) > 0.0 ? stalled() ? 0 : 3 : 15;
    uint mark = uint(cell.x & 4095) | uint(cell.y & 4095) << 12 | 0x5A000000u;
    ivec2 seat = FIELD_NOTES + ivec2(256 * (HEAP_SEAT + part_), 0) + i;                                // 每一步、每一段各记各的
    if ((k & share) != (turn & share) && imageLoad(notes_img, seat).r == mark) return false;
    imageStore(notes_img, seat, uvec4(mark));
    return true;
}
