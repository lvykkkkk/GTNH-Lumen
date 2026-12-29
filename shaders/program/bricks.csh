// 方块云：哪一格有方块、多大、多实，算好存进立体图（见 clouds.glsl 的 brickMarch）。四格见方的一小片一起算，近处十六帧轮一遍，远处慢八倍（变天时四倍）；刚进游戏、一下子走远了、每小时归零的时候，过时的当场补上
#include "/lib/common.glsl"
#if !defined CLOUDS || !defined BLOCK_CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#define BRICK_MAKER
#include "/lib/atmosphere.glsl"
#include "/lib/clouds.glsl"
layout(local_size_x = 4, local_size_y = 4) in;
#if CLOUD_RANGE == 0
const ivec3 workGroups = ivec3(20, 20, 1);
#elif CLOUD_RANGE == 2
const ivec3 workGroups = ivec3(80, 80, 1);
#else
const ivec3 workGroups = ivec3(44, 44, 1);
#endif
layout(r8) coherent uniform image3D brick_img;             // 同一组里别人刚写的马上要读
layout(r32ui) uniform uimage2D notes_img;                  // 从 BRICK_NOTES 起：每一小片里现在装的是哪一片
layout(r8) uniform image2D tops_img;                       // 高处的高积云每一列有多鼓；从第 TOPS_LOW 行起，像素云记每一小片的六个大格里各有没有方块，光雾方块记四格、十六格见方里最高的柱子有多高
uniform vec3 shadowLightPosition;
shared uint todo;
#ifndef MIST_CLOUDS
shared uint wide_, has[16];                                    // 十六格见方里有没有方块；十六小片各自的六个大格
#endif
#ifndef MIST_CLOUDS
/** 这个地方有没有方块，没长满的算一部分。 */
float thereAt(vec3 at) {
    ivec3 k = ivec3(floor(at));
    float v = uint(k.y) >= uint(STOREYS) ? 0.0 : imageLoad(brick_img, ivec3(around(k.x, WALL), k.y, around(k.z, WALL))).r;
    return min(v * 2.0, 1.0);
}
#endif
/** 这一格算不算有方块，0 到 1。s 是 bulk。 */
float there(float s) { return smoothstep(0.03, 0.09, s); }
/** 高积云：整张图每帧算十六分之一，十六帧一轮。每一组管四小片。今天没有高积云也照样擦成空的，不然下次刚出现时会闪一下上回剩的。 */
void flocks(float scales) {
    ivec2 near_ = ivec2(floor((cameraPosition.xz + flockDrift()) / BRICK_WIDE));
    for (int j = 0; j < 4; j++) {
        ivec2 at = ((ivec2(gl_WorkGroupID.xy) * 2 + ivec2(j & 1, j >> 1)) * 4 + ivec2(frameCounter & 3, frameCounter >> 2 & 3)) * 4 + ivec2(gl_LocalInvocationID.xy);
        ivec2 c = near_ + ivec2(around(at.x - near_.x + FLOCK / 2, FLOCK), around(at.y - near_.y + FLOCK / 2, FLOCK)) - FLOCK / 2;
        imageStore(tops_img, at, vec4(scales > 0.0 ? max(flockFill(vec2(c) + 0.5, scales), 0.0) : 0.0));
    }
}
#ifdef MIST_CLOUDS
uniform sampler2D mist_at;
shared uint highest;
void main() {                                                                                  // 光雾方块不用一块块地记，只要知道每四格、每十六格见方里最高的柱子有多高，走的时候好一步跨过去
    if (max(gl_WorkGroupID.x, gl_WorkGroupID.y) >= 16u) return;
    Weather w = weatherNow();
    flocks(w.scales);
    if (MIST_FOLD == 3) return;                                                                // 柱子太粗，一根就是一大格，用不着
    if (gl_LocalInvocationIndex == 0u) highest = 0u;
    memoryBarrierShared();
    barrier();
    ivec2 at = ivec2(gl_GlobalInvocationID.xy);
    float most = 0.0;
    for (int j = 0; j < 16; j++) { vec2 m = texelFetch(mist_at, at * 4 + ivec2(j & 3, j >> 2), 0).rg; if (m.y > 0.0) most = max(most, m.x); }
    imageStore(tops_img, ivec2(at.x, at.y + TOPS_LOW), vec4(most));
    atomicMax(highest, uint(most * 255.0 + 0.5));                                                // 一组正好管十六格见方
    memoryBarrierShared();
    barrier();
    if (gl_LocalInvocationIndex == 0u) imageStore(tops_img, ivec2(0, TOPS_LOW + 64) + ivec2(gl_WorkGroupID.xy), vec4(float(highest) / 255.0));
}
#else
void main() {
    const int N = WALL / 4;                                                                        // 横着有多少片
    ivec2 corner = ivec2(gl_WorkGroupID.xy) * 4;
    bool also = max(gl_WorkGroupID.x, gl_WorkGroupID.y) < 16u, mine = max(corner.x, corner.y) < N;
    if (!also && !mine) return;
    Weather w = weatherNow();
    if (also) flocks(w.scales);
    if (!mine) return;
    ivec2 mid = ivec2(floor((cameraPosition.xz + carried()) / (BRICK_WIDE * 4.0)));
    popping = turning(w);
    ceiling_ = overcast(w);
    vec3 light = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition), sun = light * vec3(1.0, BRICK_WIDE / BRICK, 1.0);             // sun 是朝太阳走一格宽，横竖各挪几格
    turnSpot = spotOf(light);
    int turn = frameCounter * 7 & 15, share = popping > 0.0 ? 3 : 15;
    if (gl_LocalInvocationIndex == 0u) {                                                          // 每一组看十六片，挑出这一帧要算的
        uint some = 0u;
        for (int j = 0; j < 16; j++) {
            ivec2 i = corner + ivec2(j & 3, j >> 2), off = ivec2(around(i.x - mid.x + N / 2, N), around(i.y - mid.y + N / 2, N)) - N / 2, tile = mid + off;
            bool far_ = max(abs(off.x), abs(off.y)) * 4 > 140 * STOREYS / 48;
            uint mark = uint(tile.x & 4095) | uint(tile.y & 4095) << 12 | 0x5A000000u, was = imageLoad(notes_img, i + BRICK_NOTES).r;
            if ((j & share) == (turn & share) && (!far_ || ((frameCounter >> 4) + tile.x + tile.y * 2 & (popping > 0.0 ? 3 : 7)) == 0) || was != mark) {
                some |= 1u << j;
                imageStore(notes_img, i + BRICK_NOTES, uvec4(was == mark || was == mark + 0x01000000u ? mark : mark + 0x01000000u));          // 第一次算的，周围可能还没算好，明暗不准：先记个不一样的号，下一帧再算一遍
            }
        }
        todo = some;
    }
    memoryBarrierShared();
    barrier();
    if (gl_LocalInvocationIndex == 0u) wide_ = 0u;
    memoryBarrierShared();
    barrier();
    int me = int(gl_LocalInvocationIndex);                                                          // 十六片一人管一片
    ivec2 seat = corner + ivec2(me & 3, me >> 2) + ivec2(0, TOPS_LOW);
    has[me] = (todo >> me & 1u) != 0u ? 0u : uint(imageLoad(tops_img, seat).r * 255.0 + 0.5) & 63u;       // 这一帧不重算的，看表里记着的
    memoryBarrierShared();
    barrier();
    for (int j = 0; j < 16; j++) {
        if ((todo >> j & 1u) == 0u) continue;
        ivec2 i = corner + ivec2(j & 3, j >> 2), at = i * 4 + ivec2(gl_LocalInvocationID.xy), tile = mid + ivec2(around(i.x - mid.x + N / 2, N), around(i.y - mid.y + N / 2, N)) - N / 2;
        vec2 c = vec2(tile * 4 + ivec2(gl_LocalInvocationID.xy));
        float raised = hang(c), below = -1.0, here = bulk(vec3(c.x, 0.0, c.y), w);
        uint mine = 0u;
        uvec2 some = uvec2(0u), full = uvec2(0u);
        for (int y = 0; y < STOREYS; y++) {
            vec3 k = vec3(c.x, float(y), c.y);
            float s = here, above = bulk(k + vec3(0.0, 1.0, 0.0), w), size = grown(k, s), v = 0.0;
            if (size > 0.10 && raised + heave - float(y) < 0.98) {
                float company = there(below) + there(above), own = heave;
                if (s < 0.15 && company < 0.8) {                                                  // 上下都空着，前后左右也挨不到两块的，收小、收掉：孤零零的一块像天上的一粒碎渣
                    for (int q = 0; q < 4; q++) company += there(bulk(k + (q < 2 ? vec3(float(q * 2 - 1), 0.0, 0.0) : vec3(0.0, 0.0, float(q * 2 - 5))), w));
                    heave = own;
                    size *= smoothstep(1.0, 2.5, company);
                }
                if (size > 0.10) {
                    float lift = saturate(raised + heave - float(y)) * saturate((s - 0.115) / 0.03);           // 最底下那块的底跟着翻涌抬高。刚长满时先不抬，再实一些才慢慢抬起来，不会突然跳一下
                    v = size < 1.0 ? size * 0.5 : 1.0 - 0.498 * lift;
                    mine |= 1u << y / PILE;
                }
            }
            below = here;
            here = above;
            imageStore(brick_img, ivec3(at.x, y, at.y), vec4(v));
            if (v > 0.0) { if (y < 32) some.x |= 1u << y; else some.y |= 1u << y - 32; }
            if (v > 0.25) { if (y < 32) full.x |= 1u << y; if (y > 15) full.y |= 1u << y - 16; }
        }
        if (mine != 0u) atomicOr(has[j], mine);
        for (int q = 0; q < 4; q++) {                                                                  // 头一行一列在末尾再记一遍，画的时候一次取四列，转一圈回来的地方才接得上
            ivec2 to = at + ivec2(q & 1, q >> 1) * WALL;
            if (to.x > WALL || to.y > WALL) continue;
            imageStore(notes_img, PILE_NOTES + to, uvec4(full.x));
            imageStore(notes_img, PILE_NOTES + ivec2(to.x, to.y + WALL + 1), uvec4(full.y));
        }
        // 每一块朝太阳那边还隔着多厚的云，由近到远看四处，所以整朵云从向阳的一头到背阳的一头慢慢暗下去，才有体积
        memoryBarrierImage();
        barrier();
        for (int y = 0; y < STOREYS; y++) {
            if ((y < 32 ? some.x >> y & 1u : some.y >> y - 32 & 1u) == 0u) continue;
            vec3 o = vec3(c.x, float(y), c.y) + 0.5;
            imageStore(brick_img, ivec3(at.x, STOREYS + y, at.y), vec4((0.95 * thereAt(o + sun * 1.1) + 0.75 * thereAt(o + sun * 2.7) + 0.55 * thereAt(o + sun * 5.2) + 0.45 * thereAt(o + sun * 8.5)) / 2.7));
        }
    }
    memoryBarrierShared();
    barrier();
    if (has[me] != 0u) atomicOr(wide_, 1u);
    memoryBarrierShared();
    barrier();
    imageStore(tops_img, seat, vec4(float(wide_ != 0u ? has[me] : 64u) / 255.0));                       // 十六格见方里一块都没有的记 64，走的时候一步跨过一大片
}
#endif
#endif
