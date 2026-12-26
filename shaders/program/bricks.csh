// 方块云：哪一格有方块、多大、多实，算好存进立体图（见 clouds.glsl 的 brickMarch）。四格见方的一小片一起算，近处十六帧轮一遍，远处慢四倍；刚进游戏、一下子走远了、每小时归零的时候，过时的当场补上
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
layout(r8) writeonly uniform image3D brick_img;
layout(r32ui) uniform uimage2D brick_mark;                 // 每一小片里现在装的是哪一片
uniform vec3 shadowLightPosition;
shared uint todo, full_;
/** 这一格算不算有方块，0 到 1。s 是 bulk。 */
float there(float s) { return smoothstep(0.03, 0.09, s); }
void main() {
    const int N = WALL / 4;                                                                        // 横着有多少片
    ivec2 corner = ivec2(gl_WorkGroupID.xy) * 4;
    if (max(corner.x, corner.y) >= N) return;
    ivec2 mid = ivec2(floor((cameraPosition.xz + carried()) / (BRICK_WIDE * 4.0)));
    Weather w = weatherNow();
    popping = turning(w);
    ceiling_ = overcast(w);
    turnSpot = spotOf(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition));
    int turn = frameCounter * 7 & 15, share = popping > 0.0 ? 3 : 15;
    if (gl_LocalInvocationIndex == 0u) {                                                          // 每一组看十六片，挑出这一帧要算的
        uint some = 0u;
        for (int j = 0; j < 16; j++) {
            ivec2 i = corner + ivec2(j & 3, j >> 2), off = ivec2(around(i.x - mid.x + N / 2, N), around(i.y - mid.y + N / 2, N)) - N / 2, tile = mid + off;
            bool far_ = max(abs(off.x), abs(off.y)) * 4 > 140 * STOREYS / 48;
            uint mark = uint(tile.x & 4095) | uint(tile.y & 4095) << 12 | 0x5A000000u;
            if ((j & share) == (turn & share) && (!far_ || ((frameCounter >> 4) + tile.x + tile.y * 2 & 3) == 0) || imageLoad(brick_mark, i).r != mark) { some |= 1u << j; imageStore(brick_mark, i, uvec4(mark)); }
        }
        todo = some;
    }
    memoryBarrierShared();
    barrier();
    for (int j = 0; j < 16; j++) {
        if ((todo >> j & 1u) == 0u) continue;
        if (gl_LocalInvocationIndex == 0u) full_ = 0u;
        memoryBarrierShared();
        barrier();
        ivec2 i = corner + ivec2(j & 3, j >> 2), at = i * 4 + ivec2(gl_LocalInvocationID.xy), tile = mid + ivec2(around(i.x - mid.x + N / 2, N), around(i.y - mid.y + N / 2, N)) - N / 2;
        vec2 c = vec2(tile * 4 + ivec2(gl_LocalInvocationID.xy));
        float raised = hang(c), below = -1.0, here = bulk(vec3(c.x, 0.0, c.y), w);
        uint mine = 0u;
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
                if (size > 0.10) { v = size < 1.0 ? size * 0.5 : 0.5 + 0.5 * saturate((s - 0.115) / 0.135); mine |= 1u << y / PILE; }
            }
            below = here;
            here = above;
            imageStore(brick_img, ivec3(at.x, y, at.y), vec4(v));
        }
        imageStore(brick_img, ivec3(at.x, STOREYS, at.y), vec4((raised + heave) / (0.5 * TIERS)));          // 最上面多一层，记这一列的底抬高了几层
        atomicOr(full_, mine);
        memoryBarrierShared();
        barrier();
        imageStore(brick_img, ivec3(at.x, STOREYS + 1, at.y), vec4(float(full_) / 255.0));                      // 再上面一层，记这一片六个大格里各有没有方块
        barrier();
    }
}
#endif
