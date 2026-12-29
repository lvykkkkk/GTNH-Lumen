// 画方块云第三步（见 lib/blockdraw.glsl）：名单上的小格，一个像素一个像素地算。开着抗锯齿时隔一个像素算一个，下一帧换另一半（notes.glsl 的 drawnNow），一组管八格；关着就每个都算，一组管四格。
// 很远的两个像素见方算一条，一组管十六格。组数只开够用的：空着的组也要钱，满屏全开、一格活都没有也要 0.14 毫秒。平常最多用到四成多；万一装不下（小块的云满天都是），就全都两个像素见方算一条
#include "/lib/common.glsl"
#ifndef FRESH_CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#include "/lib/blockdraw.glsl"
#include "/lib/distant.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
#if defined TAA && defined BLOCKS_HALF
const vec2 workGroupsRender = vec2(0.29, 0.28);
#elif defined TAA
const vec2 workGroupsRender = vec2(0.57, 0.55);
#elif defined BLOCKS_HALF
const vec2 workGroupsRender = vec2(0.38, 0.38);
#else
const vec2 workGroupsRender = vec2(0.75, 0.73);
#endif
#ifdef TAA
const int RAYS = 8;                              // 近的一小格算几条
#else
const int RAYS = 16;
#endif
const int CELLS = 64 / RAYS;                     // 一组管近的几格
layout(rgba16f) writeonly uniform image2D block_img;
layout(r16f) writeonly uniform image2D block_far;
uniform usampler2D cells_at;
uniform sampler2D depthtex0, frame_at;
/** 这一格后面的地形有多远，是天空就返回 0。 */
float ground(ivec2 px) {
    float near_ = 0.0;
    bool open = false;
    for (int i = 0; i < EACH * EACH; i++) {
        ivec2 q = min(px * EACH + ivec2(i & 1, i >> 1), ivec2(viewWidth, viewHeight) - 1);
        float d = texelFetch(depthtex0, q, 0).r;
        vec3 view = viewFromScreen(vec3(placed(vec2(px)), d));
#ifdef DISTANT_HORIZONS
        if (d >= 1.0) { d = texelFetch(dhDepthTex0, q, 0).r; view = viewFromDistant(vec3(placed(vec2(px)), d)); }
#endif
        if (d >= 1.0) open = true; else near_ = max(near_, length(worldFromView(view)));
    }
    return open ? 0.0 : near_;
}
void main() {
    int g = int(gl_WorkGroupID.y * gl_NumWorkGroups.x + gl_WorkGroupID.x), me = int(gl_LocalInvocationIndex), near_ = int(texelFetch(notes_at, ivec2(BLOCK_NOTES, 0), 0).r), far_ = int(texelFetch(notes_at, ivec2(BLOCK_NOTES + 1, 0), 0).r), first = (near_ + CELLS - 1) / CELLS, n = g * CELLS + me / RAYS;
    if (first + (far_ + 15) / 16 > int(gl_NumWorkGroups.x * gl_NumWorkGroups.y)) first = 0;
    ivec2 room = ivec2(textureSize(cells_at, 0).x, cellRows());
    bool wide = g >= first;
    if (!wide) { if (n >= near_) return; }
    else {
        n = (g - first) * 16 + (me >> 2);
        if (first == 0 && n < near_) { }                                                           // 装不下的时候，先是近的，再是远的
        else {
            if (first == 0) n -= near_;
            if (n >= far_) return;
            n = room.x * room.y - 1 - n;
        }
    }
    uint one = texelFetch(cells_at, ivec2(n % room.x, n / room.x), 0).r;
    ivec2 cell = ivec2(one & 0xFFFFu, one >> 16), from = cellAt(cell), size = screen(), px, other;               // px 是这条视线穿过的像素，other 是顺手抄一份给它的
#ifdef TAA
    if (wide) { ivec2 base = from + ivec2(me & 1, me >> 1 & 1) * 2, beat = (farBeat() ^ base) & 1; px = base + beat; other = base + 1 - beat; }
    else { int i = me & 7, y = i >> 1, x = (i & 1) * 2 + (from.x + from.y + y + cloudBeat() & 1); px = from + ivec2(x, y); other = from + ivec2(x ^ 1, y); }
#else
    if (wide) { px = from + ivec2(me & 1, me >> 1 & 1) * 2; other = px + 1; } else { px = from + ivec2(me & 3, me >> 2 & 3); other = px; }
#endif
    vec4 v0 = texelFetch(frame_at, ivec2(BLOCK_FRAME, 0), 0), v1 = texelFetch(frame_at, ivec2(BLOCK_FRAME + 1, 0), 0), v2 = texelFetch(frame_at, ivec2(BLOCK_FRAME + 2, 0), 0), v3 = texelFetch(frame_at, ivec2(BLOCK_FRAME + 3, 0), 0);
    keptWeather = Weather(v0.x, v0.y, v0.z, v0.w, v1.x, v1.y, v1.z, v1.w, v2.x, v2.y, v2.z, v2.w, v3.x, v3.y, v3.z, v3.w);
    sunDir = texelFetch(frame_at, ivec2(BLOCK_FRAME + 4, 0), 0).xyz; lightDir = texelFetch(frame_at, ivec2(BLOCK_FRAME + 5, 0), 0).xyz; lightColor = texelFetch(frame_at, ivec2(BLOCK_FRAME + 6, 0), 0).rgb; skyLight = texelFetch(frame_at, ivec2(BLOCK_FRAME + 7, 0), 0).rgb; bounce = texelFetch(frame_at, ivec2(BLOCK_FRAME + 8, 0), 0).rgb;
    float past = 1e9;
#ifndef MIST_CLOUDS
    // 四角有的碰到了云、有的是天：这一格正压在云的边上。越过碰到的那块还没碰着东西，后面就是天了，不用一路走到头
    vec4 corner = uintBitsToFloat(textureGather(cells_at, (vec2(farCell(cell)) + 1.0) / vec2(textureSize(cells_at, 0)), 0)), met = mix(corner, vec4(0.0), greaterThan(corner, vec4(50000.0)));
    float most = max(max(met.x, met.y), max(met.z, met.w));
    bool open = min(min(met.x, met.y), min(met.z, met.w)) == 0.0 && most > 0.0;
    if (open) past = most * 1.10 + 4.0 * BRICK_WIDE;
#endif
    float limit = 0.0, away_ = NOTHING;                                                             // 后面的地形有多远，是天空就是 0
    if (aboveClouds(keptWeather)) limit = ground(clamp(px, ivec2(0), size - 1));
    else if (!wide) { limit = ground(clamp(px, ivec2(0), size - 1)); if (limit > 0.0 && other != px) limit = ground(clamp(other, ivec2(0), size - 1)); }        // 自己是地形、抄的那个是天，也要算
    vec4 now = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef TAA
    vec2 at = vec2(px);
#else
    vec2 at = 0.5 * vec2(px + other);
#endif
    if (limit == 0.0 || aboveClouds(keptWeather)) now = drawn(lookAt(at), limit == 0.0 ? 1e9 : limit, past, away_);
    for (int i = 0; i < 4; i++) {                                                                   // 近的写自己和抄的那个；远的写满两个见方
        ivec2 q = ivec2((i & 1) == 0 ? px.x : other.x, i < 2 ? px.y : other.y);
        if (!wide && i > (other == px ? 0 : 1)) break;
        if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, size))) continue;
        imageStore(block_img, q, now);
        imageStore(block_far, q, vec4(away_));
    }
}
#endif
