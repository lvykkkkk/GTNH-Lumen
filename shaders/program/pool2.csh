// 画水第二步：找出哪些小块里有水、哪些只有粒子和雨雪。一个线程看 4×4 个像素，一组管 64×32
#include "/lib/common.glsl"
#define POOL_WRITES_LIST
#include "/lib/pool.glsl"
layout(r32ui) uniform uimage2D pool_list;
layout(local_size_x = 16, local_size_y = 8) in;
const vec2 workGroupsRender = vec2(0.25, 0.25);
uniform sampler2D colortex7;
shared uint found[16];
void main() {
    if (gl_LocalInvocationIndex < 16u) found[gl_LocalInvocationIndex] = 0u;
    memoryBarrierShared();
    barrier();
    float whole = poolFrame(8).x;                          // 整张画面都要在 water2 里画
    vec2 size = vec2(viewWidth, viewHeight), at = vec2(gl_GlobalInvocationID.xy * 4u);
    if (at.x < size.x && at.y < size.y) {
        vec4 a = textureGather(colortex7, (at + 1.0) / size, 1), b = textureGather(colortex7, (at + vec2(3.0, 1.0)) / size, 1), c = textureGather(colortex7, (at + vec2(1.0, 3.0)) / size, 1), d = textureGather(colortex7, (at + 3.0) / size, 1);
        a = max(max(a, b), max(c, d));
        float m = max(max(a.x, a.y), max(a.z, a.w));
        uint kind = m > 0.5 || whole > 0.5 ? 2u : m > 0.0 ? 1u : 0u;
        if (kind > 0u) atomicMax(found[(gl_LocalInvocationID.x >> 2) + (gl_LocalInvocationID.y >> 1) * 4u], kind);
    }
    memoryBarrierShared();
    barrier();
    uint i = gl_LocalInvocationIndex;
    if (i < 16u && found[i] > 0u) {
        uint tile = gl_WorkGroupID.x * 4u + (i & 3u) | gl_WorkGroupID.y * 4u + (i >> 2) << 16;
        if (found[i] == 2u) imageStore(pool_list, poolSeat(imageAtomicAdd(pool_list, ivec2(0, 0), 1u)), uvec4(tile));
        else imageStore(pool_list, poolSeat(POOL_LAST - imageAtomicAdd(pool_list, ivec2(1, 0), 1u)), uvec4(tile));
    }
}
