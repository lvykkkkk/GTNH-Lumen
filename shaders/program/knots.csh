// 画方块云第一步（见 lib/blockdraw.glsl）：每隔四个像素走一条视线。一组管八乘八个格点。这一片里看不见天、眼前也没有水的，整组都不用走；看不见天、但眼前有水要倒影的，四个格点走一条，其余匀出来
#include "/lib/common.glsl"
#ifndef FRESH_CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#define FOR_CLOUDS
#include "/lib/blockdraw.glsl"
#include "/lib/distant.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const vec2 workGroupsRender = vec2(0.26, 0.27);
layout(rgba16f) writeonly uniform image2D knot_img;                  // 格点的颜色和透过率
layout(r32ui) writeonly uniform uimage2D cells_img;                  // farCell：云有多远，没有云是 NOTHING。roughCell：先借来记这一小格里有没有天（1）、有没有地形（2），下一步看完就改写
layout(rgba32f) writeonly uniform image2D frame_img;                 // 从 BLOCK_FRAME 起：这一帧的天气和光，整个画面都一样，算一次给后两步用
layout(r32ui) uniform uimage2D notes_img;                            // BLOCK_NOTES：名单有多长，每帧从零数起。第 0 个数是上一帧有几块水
uniform sampler2D colortex6, depthtex0;
shared Weather today;
shared vec3 lamp[5];
shared uint open_;                                                   // 这一组管的地方看不看得见天
shared vec4 seen[16];                                                // 四个格点走一条的时候，走了的那些
/** 一小格里有没有天（1）、有没有地形（2）。 */
uint sight(ivec2 c) {
    ivec2 from = cellAt(c) * EACH;
    vec2 lo = vec2(1.0, 0.0);
    for (int i = 0; i < 4 * EACH * EACH; i++) {                                                          // 一次取四个像素
        vec2 at = (vec2(from + ivec2(i % (2 * EACH), i / (2 * EACH)) * 2) + 1.0) / vec2(viewWidth, viewHeight);
        vec4 d = textureGather(depthtex0, at);
#ifdef DISTANT_HORIZONS
        d = min(d, textureGather(dhDepthTex0, at));
#endif
        lo = vec2(min(lo.x, min(min(d.x, d.y), min(d.z, d.w))), max(lo.y, max(max(d.x, d.y), max(d.z, d.w))));
    }
    return (lo.y >= 1.0 ? 1u : 0u) | (lo.x < 1.0 ? 2u : 0u);
}
void main() {
    ivec2 c = ivec2(gl_GlobalInvocationID.xy);
    if (gl_LocalInvocationIndex == 0u) open_ = max(gl_WorkGroupID.x, gl_WorkGroupID.y) == 0u || cameraPosition.y > CLOUD_LOW - 80.0 ? 1u : 0u;
    memoryBarrierShared();
    barrier();
    uint all_ = 0u;                                                                                    // 一个格点是左上、右下几格共用的：各看左上那一格，靠右、靠下的再多看一格
    for (int j = 0; j < (gl_LocalInvocationID.y == 7u ? 2 : 1); j++) for (int i = 0; i < (gl_LocalInvocationID.x == 7u ? 2 : 1); i++) {
        uint s = sight(c - 1 + ivec2(i, j));
        if (i + j == 0 && c.x > 0 && c.y > 0 && c.y <= cellRows()) imageStore(cells_img, roughCell(c - 1), uvec4(s));                // 派的组比画面大一圈，多出来的不能写，不然写进隔壁那一段
        all_ |= s;
    }
    if ((all_ & 1u) != 0u) atomicOr(open_, 1u);
    memoryBarrierShared();
    barrier();
    bool wet = imageLoad(notes_img, ivec2(0)).r > 0u;
    if (open_ == 0u && !wet) {
        imageStore(knot_img, c, vec4(0.0, 0.0, 0.0, 1.0));
        if (c.y < cellRows()) imageStore(cells_img, farCell(c), uvec4(floatBitsToUint(NOTHING)));
        return;
    }
    if (gl_LocalInvocationIndex == 0u) {
        vec3 a, b, c, d, e, sunShine, moonShine;
        today = weatherNew();
        frameLight(colortex6, a, b, c, d, e, sunShine, moonShine);
        lamp[0] = a; lamp[1] = b; lamp[2] = c; lamp[3] = d; lamp[4] = e;
    }
    memoryBarrierShared();
    barrier();
    keptWeather = today;
    sunDir = lamp[0]; lightDir = lamp[1]; lightColor = lamp[2]; skyLight = lamp[3]; bounce = lamp[4];
    if (c == ivec2(0)) {
        vec4 v[4];
        giveWeather(today, v[0], v[1], v[2], v[3]);
        for (int i = 0; i < 4; i++) imageStore(frame_img, ivec2(BLOCK_FRAME + i, 0), v[i]);
        for (int i = 0; i < 5; i++) imageStore(frame_img, ivec2(BLOCK_FRAME + 4 + i, 0), vec4(lamp[i], 0.0));
        imageStore(notes_img, ivec2(BLOCK_NOTES, 0), uvec4(0u));
        imageStore(notes_img, ivec2(BLOCK_NOTES + 1, 0), uvec4(0u));
    }
    float away_;
    if (open_ == 0u) {
        ivec2 q = ivec2(gl_LocalInvocationID.xy), low = q >> 1, high = min(low + 1, 3);
        if ((q & 1) == ivec2(0)) seen[low.y * 4 + low.x] = drawn(lookAt(vec2(cellAt(c))), 1e9, 1e9, away_);
        memoryBarrierShared();
        barrier();
        vec2 f = 0.5 * vec2(q & 1);
        imageStore(knot_img, c, mix(mix(seen[low.y * 4 + low.x], seen[low.y * 4 + high.x], f.x), mix(seen[high.y * 4 + low.x], seen[high.y * 4 + high.x], f.x), f.y));
        if (c.y < cellRows()) imageStore(cells_img, farCell(c), uvec4(floatBitsToUint(NOTHING)));
        return;
    }
    if (any(greaterThan(cellAt(c), screen() + 4))) return;
    imageStore(knot_img, c, drawn(lookAt(vec2(cellAt(c))), 1e9, 1e9, away_));
    imageStore(cells_img, farCell(c), uvec4(floatBitsToUint(away_)));
}
#endif
