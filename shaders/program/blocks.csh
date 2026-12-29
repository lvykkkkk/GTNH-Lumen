// 画方块云第二步（见 lib/blockdraw.glsl）：一个线程看四个像素见方的一小格。四角差不多的不用管，用的时候从格点匀；不一样的记进名单，留给第三步
#include "/lib/common.glsl"
#ifndef FRESH_CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#include "/lib/blockdraw.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const vec2 workGroupsRender = vec2(0.26, 0.27);
layout(r32ui) uniform uimage2D notes_img;                            // BLOCK_NOTES：近的有几格，远的有几格
layout(r32ui) uniform uimage2D cells_img;                            // 名单：近的从头往后记，远的从尾往前记。roughCell：这一格是不是一个个算的，用的地方看它（blocks.glsl）。farCell：第一步记的远近
uniform sampler2D knot_at, frame_at;
const float FAR_BLOCKS = 900.0;                                      // 比这远的，一个方块只有几个像素宽
/** 比明暗用的：按眼睛的感觉算，暗处也分得出。 */
vec4 felt(vec4 c) { return vec4(log2(c.rgb * 0.6 + 0.03) * 0.25, c.a); }
float farOf(ivec2 c) { return uintBitsToFloat(imageLoad(cells_img, farCell(c)).r); }
void main() {
    ivec2 c = ivec2(gl_GlobalInvocationID.xy), from = cellAt(c), size = screen();
    if (any(greaterThanEqual(from, size))) return;
    uint seen = imageLoad(cells_img, roughCell(c)).r;                                                  // 第一步看好的：1 是有天，2 是有地形
    bool sky = (seen & 1u) != 0u, land = (seen & 2u) != 0u;
    bool over = texelFetch(frame_at, ivec2(BLOCK_FRAME + 2, 0), 0).z + cameraPosition.y > CLOUD_LOW - 2.0, rough = false;            // 人在云上面，云会挡在地形前面（和 aboveClouds 一样）
    if (sky || over) {
        vec4 a = felt(texelFetch(knot_at, c, 0)), b = felt(texelFetch(knot_at, c + ivec2(1, 0), 0)), d = felt(texelFetch(knot_at, c + ivec2(0, 1), 0)), e = felt(texelFetch(knot_at, c + ivec2(1, 1), 0)), gap = max(max(a, b), max(d, e)) - min(min(a, b), min(d, e));
        rough = over && land || max(max(gap.r, gap.g), max(gap.b, gap.a)) > 0.03;
    }
    float far_ = min(min(farOf(c), farOf(c + ivec2(1, 0))), min(farOf(c + ivec2(0, 1)), farOf(c + ivec2(1, 1))));
    int away_ = far_ > FAR_BLOCKS && !(over && land) ? 1 : 0;
    imageStore(cells_img, roughCell(c), uvec4(rough ? uint(away_ + 1) : 0u));
    if (!rough) return;
    ivec2 room = ivec2(imageSize(cells_img).x, cellRows());
    int n = int(imageAtomicAdd(notes_img, ivec2(BLOCK_NOTES + away_, 0), 1u));
    if (away_ == 1) n = room.x * room.y - 1 - n;
    imageStore(cells_img, ivec2(n % room.x, n / room.x), uvec4(uint(c.x) | uint(c.y) << 16));
}
#endif
