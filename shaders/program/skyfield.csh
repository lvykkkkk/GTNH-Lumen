// 更新方块云的云场（见 clouds.glsl）；写实云的在 heaps.csh。横着 256×256 根柱子，每帧轮到十六分之一；人一下子走远了、刚进游戏、每小时归零的时候，过时的柱子当场补上
#include "/lib/common.glsl"
#ifdef MIXED_CLOUDS
#include "/program/heaps.csh"
#elif !defined CLOUDS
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
layout(r32ui) uniform uimage2D notes_img;                  // 从 FIELD_NOTES 起：每根柱子里现在装的是哪一格
#ifdef MIST_CLOUDS
layout(rgba8) writeonly uniform image2D mist_img;          // 光雾方块：每根柱子的顶多高、多浓、底抬高多少
#endif

uniform vec3 shadowLightPosition;
const bool BILLOWS = CLOUD_BILLOW > 0.0;                                 // 方块云在翻涌，柱子更新得勤一倍，动起来才顺
void column(ivec2 i, ivec2 cell, Weather w) {
    vec2 q = (vec2(cell) + 0.5) * CELL, xz = q - carried(), map = cloudMap(xz), rule = cloudRule(xz, map, w), low = blownFar(q, 0.0), high = blownFar(q, 1.0);
    float over = w.front > 0.0 ? frontAt(xz, w, map.g) : 0.0;
    if (w.front > 0.0) { vec2 flow = flowAt(xz, w, over); low += flow; high += flow; }
    float life = cloudLife(q - low) * (1.0 - smoothstep(0.25, 0.65, cloudCover(w)));                         // 满天厚云里没有“一朵”，不然会漏出亮洞
    float top = cloudTop(rule.y), much = CLOUD_BILLOW * (1.0 - 0.5 * smoothstep(0.35, 0.75, cloudCover(w))) * (1.0 - w.calm), raise = 0.0, clock = 0.0, core = 0.0;            // raise 是翻涌把方块云的底抬高了几层，core 是这里的云有多厚实，attached 是这里或者旁边一格有没有云
    float attached = 0.0;
    vec2 way = vec2(0.0);
    if (CLOUD_BILLOW > 0.0) {
        vec2 from = q - mix(low, high, 0.2), e = vec2(CELL, 0.0);
#ifdef BLOCK_CLOUDS
        rule.x += 0.004 * much;
#else
        rule.x += 0.018 * much;                                                    // 鼓包是往外加的，云本身收一点，云量才不变
#endif
        float firm = cloudBody(from, 0.2, rule, life);
        core = smoothstep(0.02, 0.12, firm);
        vec4 round_ = vec4(cloudBody(from + e, 0.2, rule, life), cloudBody(from - e, 0.2, rule, life), cloudBody(from + e.yx, 0.2, rule, life), cloudBody(from - e.yx, 0.2, rule, life));          // 前后左右四格
        attached = smoothstep(-0.03, 0.02, max(firm, max(max(round_.x, round_.y), max(round_.z, round_.w))));
        way = churnWay((round_.xz - round_.yw) / (2.0 * CELL));
        clock = churnClock(q);
#if defined BLOCK_CLOUDS && !defined MIST_CLOUDS
        raise = TIERS / 24.0 * 2.5 * much * smoothstep(0.34, 0.70, churn(q, 0.05, way, 0.0, clock)) * smoothstep(0.07, 0.20, firm);              // 薄的地方不抬，抬穿了就是一个洞
#endif
    }
#ifdef MIST_CLOUDS
    float pop = turning(w), raw = 0.0, own = (hash12(mod(vec2(cell), 48.0)) - 0.5) * 0.22 * pop;                  // 变天的时候，一根根先后不一地冒出来、化掉
#endif
    for (int y = 0; y < FIELD.y; y++) {
        float h = (float(y) + 0.5) / float(FIELD.y) * TALL;
        vec2 moved = mix(low, high, min(h, 1.0));
        vec4 v = vec4(cloudBody(q - moved, h, w.front > 0.0 ? rule + vec2(taper(w, over, h), 0.0) : rule, life), rule.y, moved);
        float x = h / top, deep = v.x - x * x * 0.34;                              // 离云的表面多深，外面是负的
        if (CLOUD_BILLOW > 0.0 && deep > -0.09) v.x += SWELL * much * attached * (smoothstep(0.30, 0.74, churn(q, h, way, RISE, clock)) - DENT * core) * smoothstep(-0.09, -0.01, deep);          // 只长在云身上，不会凭空冒出小碎云；薄的地方只往外鼓、不往里凹，不然会破洞
#ifdef MIST_CLOUDS
        raw += smoothstep(0.03, 0.10, v.x + (1.0 - saturate(1.0 - rule.y * 2.6)) * 0.115 * (1.0 - smoothstep(0.0, 0.62, x)) - x * x * 0.34 + own);
#endif
#ifdef BLOCK_CLOUDS
        v.zw = vec2(raise, 0.0);
#endif
        // 图是首尾相接的，边上多抄一圈，查图时接缝处才连得上
        bvec2 first = equal(i, ivec2(0)), last = equal(i, FIELD.xz - 1);
        ivec2 far_ = ivec2(first.x ? FIELD.x + 1 : last.x ? 0 : -1, first.y ? FIELD.z + 1 : last.y ? 0 : -1);
        imageStore(cloud_img, ivec3(i.x + 1, y, i.y + 1), v);
        if (far_.x >= 0) imageStore(cloud_img, ivec3(far_.x, y, i.y + 1), v);
        if (far_.y >= 0) imageStore(cloud_img, ivec3(i.x + 1, y, far_.y), v);
        if (far_.x >= 0 && far_.y >= 0) imageStore(cloud_img, ivec3(far_.x, y, far_.y), v);
    }
#ifdef MIST_CLOUDS
    // 满天厚云时，底一根根高低错落，不然头顶只是一整块平板
    float dull = overcast(w), hung = dull > 0.0 ? dull * (0.80 * smoothstep(0.30, 0.74, textureLod(cloud_noise, vec3(cell.x, 0.0, cell.y) / 24.0 + vec3(0.0, 0.41, 0.0) + blown(9.0 * GROW), 0.0).g) + 0.20 * hash12(mod(vec2(cell), 48.0))) : 0.0;
    imageStore(mist_img, i, vec4(mistPillar(raw / float(FIELD.y) * TALL * THICK * MIST_RISE, pop), floor(hung * 6.0 + 0.5) / 6.0, 0.0));
#endif
}

void main() {
    Weather w = weatherNow();
    turnSpot = spotOf(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition));
    ivec2 mid = ivec2(floor((cameraPosition.xz + carried()) / CELL)), corner = ivec2(gl_GlobalInvocationID.xy) * 4;
    int turn = frameCounter * 7 & 15, share = turning(w) > 0.0 ? 3 : BILLOWS ? 7 : 15;                      // 打散了轮，相邻的柱子不会一起更新。变天的那十来秒更新得勤一些，不然云会一格一格地跳
    for (int k = 0; k < 16; k++) {
        ivec2 i = corner + ivec2(k & 3, k >> 2), cell = mid + ((i - mid + 128) & 255) - 128;
        uint mark = uint(cell.x & 4095) | uint(cell.y & 4095) << 12 | 0x5A000000u;
        if ((k & share) != (turn & share) && imageLoad(notes_img, i + FIELD_NOTES).r == mark) continue;
        column(i, cell, w);
        imageStore(notes_img, i + FIELD_NOTES, uvec4(mark));
    }
}
#endif
