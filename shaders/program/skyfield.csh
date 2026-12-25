// 更新云场（见 clouds.glsl）。横着 256×256 根柱子，每帧轮到十六分之一；人一下子走远了、刚进游戏、每小时归零的时候，过时的柱子当场补上
#include "/lib/common.glsl"
#ifndef CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#define FIELD_MAKER
#include "/lib/atmosphere.glsl"
#include "/lib/clouds.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(8, 8, 1);
layout(rgba16f) writeonly uniform image3D cloud_img;
layout(r32ui) uniform uimage2D cloud_mark;                 // 每根柱子里现在装的是哪一格

uniform vec3 shadowLightPosition;
void column(ivec2 i, ivec2 cell, Weather w) {
    vec2 q = (vec2(cell) + 0.5) * CELL, xz = q - carried(), map = cloudMap(xz), rule = cloudRule(xz, map, w), low = blownFar(q, 0.0), high = blownFar(q, 1.0);
    float over = w.front > 0.0 ? frontAt(xz, w, map.g) : 0.0;
    if (w.front > 0.0) { vec2 flow = flowAt(xz, w, over); low += flow; high += flow; }
    float life = cloudLife(q - low) * (1.0 - smoothstep(0.25, 0.65, cloudCover(w)));                         // 满天厚云里没有“一朵”，不然会漏出亮洞
    for (int y = 0; y < FIELD.y; y++) {
        float h = (float(y) + 0.5) / float(FIELD.y) * TALL;
        vec2 moved = mix(low, high, min(h, 1.0));
        vec4 v = vec4(cloudBody(q - moved, h, w.front > 0.0 ? rule + vec2(taper(w, over, h), 0.0) : rule, life), rule.y, moved);
        // 图是首尾相接的，边上多抄一圈，查图时接缝处才连得上
        bvec2 first = equal(i, ivec2(0)), last = equal(i, FIELD.xz - 1);
        ivec2 far_ = ivec2(first.x ? FIELD.x + 1 : last.x ? 0 : -1, first.y ? FIELD.z + 1 : last.y ? 0 : -1);
        imageStore(cloud_img, ivec3(i.x + 1, y, i.y + 1), v);
        if (far_.x >= 0) imageStore(cloud_img, ivec3(far_.x, y, i.y + 1), v);
        if (far_.y >= 0) imageStore(cloud_img, ivec3(i.x + 1, y, far_.y), v);
        if (far_.x >= 0 && far_.y >= 0) imageStore(cloud_img, ivec3(far_.x, y, far_.y), v);
    }
}

void main() {
    Weather w = weatherNow();
    turnSpot = spotOf(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition));
    ivec2 mid = ivec2(floor((cameraPosition.xz + carried()) / CELL)), corner = ivec2(gl_GlobalInvocationID.xy) * 4;
    int turn = frameCounter * 7 & 15, share = turning(w) > 0.0 ? 3 : 15;                      // 打散了轮，相邻的柱子不会一起更新。变天的那十来秒更新得勤一些，不然云会一格一格地跳
    for (int k = 0; k < 16; k++) {
        ivec2 i = corner + ivec2(k & 3, k >> 2), cell = mid + ((i - mid + 128) & 255) - 128;
        uint mark = uint(cell.x & 4095) | uint(cell.y & 4095) << 12 | 0x5A000000u;
        if ((k & share) != (turn & share) && imageLoad(cloud_mark, i).r == mark) continue;
        column(i, cell, w);
        imageStore(cloud_mark, i, uvec4(mark));
    }
}
#endif
