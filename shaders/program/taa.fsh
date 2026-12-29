// 时域抗锯齿：把前面许多帧叠在一起，抹平锯齿和噪点。读这一帧的画面时，顺手加上光柱，把画好的水和粒子（lib/pool.glsl）换进来，不用再为它们把整张图多抄一遍
#extension GL_ARB_derivative_control : enable
#include "/lib/common.glsl"
#include "/lib/distant.glsl"
#include "/lib/past.glsl"
uniform sampler2D colortex0, colortex1, colortex2, colortex4, colortex7, depthtex0, pool_at;
#ifdef LAMP_AIR
uniform sampler2D colortex12;        // 灯周围发亮的空气（half.fsh）
#endif
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
in vec2 uv;
in vec3 ray;                         // 前两个数是视线往右、往上偏多少，第三个是它和光的方向的点积（还没除以长度）
flat in vec3 beam;                   // 光柱多亮、什么颜色。是负的就是整张画面都由 water2 画好了
flat in float still;                 // 1：镜头和上一帧比一点没动
#ifdef FRESH_CLOUDS
uniform sampler2D block_far_at;      // 方块云有多远，见 lib/blockdraw.glsl：一个个算的在这一张，其他的看格点（cells_at）
uniform usampler2D cells_at;
flat in vec2 drift;                  // 方块云这一帧飘了多远
flat in float height;                // 人比云底高多少
flat in float crowded;               // 1：这一帧要细算的太多，近处的云也粗一些算
#define cloudsBelow (height > -2.0)  // 人在云上面，云会挡在地形前面
#endif
/* RENDERTARGETS: 2 */
layout(location = 0) out vec4 color;

// 抗锯齿的取舍：旧画面最多留几成（没动时、动起来），允许旧画面和周围差多少（没动时、动起来）
#if TAA_STYLE == 0                   // 更清楚：多信这一帧
const vec2 KEEP = vec2(0.90, 0.72), ROOM = vec2(1.35, 0.62);
#elif TAA_STYLE == 2                 // 更稳：多信以前的
const vec2 KEEP = vec2(0.965, 0.92), ROOM = vec2(1.75, 1.15);
#else
const vec2 KEEP = vec2(0.94, 0.86), ROOM = vec2(1.35, 0.9);
#endif

float peakOf(vec3 c) { return max(c.r, max(c.g, c.b)); }
// 亮暗和两个色差。没有除成 0 到 1：后面只比“差了几个半宽”，三个数各自放大几倍都一样，省几次乘法
vec3 toYcc(vec3 c) { float t = c.r + c.b; return vec3(2.0 * c.g + t, c.r - c.b, 2.0 * c.g - t); }
vec3 fromYcc(vec3 c) { float t = (c.x - c.z) * 0.25, o = c.y * 0.5; return vec3(t + o, (c.x + c.z) * 0.25, t - o); }
vec3 bright(ivec2 at) { return min(texelFetch(colortex0, at, 0).rgb, vec3(4000.0)); }
vec3 pooled(ivec2 at) { return min(texelFetch(pool_at, at, 0).rgb, vec3(4000.0)); }

/** 光柱，和灯周围发亮的空气。 */
vec3 airGlow(ivec2 px) {
    vec3 glow = vec3(0.0);
#ifdef LIGHT_SHAFTS
    vec4 half_ = textureLod(colortex4, uv, 0.0);
#ifdef CLOUD_BEAMS                                  // 天空的光柱已经和云一起画了，再加就重了
#ifdef DISTANT_HORIZONS
    if (texelFetch(depthtex0, px, 0).r < 1.0 || texelFetch(dhDepthTex0, px, 0).r < 1.0)
#else
    if (texelFetch(depthtex0, px, 0).r < 1.0)
#endif
#endif
    {
        vec2 k = inversesqrt(vec2(1.3025, 1.7056) - vec2(1.10, 1.68) * (ray.z * inversesqrt(dot(ray.xy, ray.xy) + 1.0)));            // 就是 atmosphere.glsl 里的 dustPhase，少开几次方
        glow = beam * (half_.y * (0.026 + 0.045 * SHAFT_WIDE + dot(k * k * k, vec2(0.40 * 0.0796 * 0.6975, 0.085 * 0.0796 * 0.2944))));
    }
#endif
#ifdef LAMP_AIR
    glow += textureLod(colortex12, uv, 0.0).rgb;
#endif
    return glow;
}

/** 双三次采样上一帧，只要 5 次，比直接取清楚。取出来的还是压着的。 */
vec3 sharpHistory(vec2 at) {
    vec2 size = vec2(viewWidth, viewHeight), pixel = 1.0 / size, p = at * size, c = floor(p - 0.5) + 0.5, f = p - c;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f);
    vec2 w12 = w1 + w2, t0 = (c - 1.0) * pixel, t12 = (c + w2 / w12) * pixel, t3 = (c + 2.0) * pixel;
    vec4 sum = vec4(textureLod(colortex2, vec2(t12.x, t0.y), 0.0).rgb, 1.0) * w12.x * w0.y;
    sum += vec4(textureLod(colortex2, vec2(t0.x, t12.y), 0.0).rgb, 1.0) * w0.x * w12.y;
    sum += vec4(textureLod(colortex2, t12, 0.0).rgb, 1.0) * w12.x * w12.y;
    sum += vec4(textureLod(colortex2, vec2(t3.x, t12.y), 0.0).rgb, 1.0) * w3.x * w12.y;
    sum += vec4(textureLod(colortex2, vec2(t12.x, t3.y), 0.0).rgb, 1.0) * w12.x * w3.y;
    return openSqueezed(max(sum.rgb / sum.a, vec3(0.0)));
}

// 要看周围九个像素。显卡总是两个乘两个、四个像素一组地算，所以每个像素只取自己和朝外的三个，朝里的跟同组的要：
// dFdx 是右边的减左边的，加减一下，就是旁边那个像素手里的数。九次取样变成四次
vec2 way;                            // 哪边是这一组的外面，-1 或者 1
#define BESIDE(v) ((v) - way.x * dFdxFine(v))         // 左右那个同组像素手里的数
#define ACROSS(v) ((v) - way.y * dFdyFine(v))         // 上下那个
/** 一次取四个的那种取样，把顺序换成：自己、横着朝外的、竖着朝外的、角上的。 */
vec4 fromOwn(vec4 z) { z = way.y < 0.0 ? z : z.wzyx; return way.x < 0.0 ? z.yxzw : z.xywz; }

void main() {
    ivec2 own = ivec2(gl_FragCoord.xy), px = min(own, ivec2(viewWidth, viewHeight) - 1);                // 画面的宽、高是奇数时，最边上那一组有几个像素在画面外面
    vec2 size = vec2(viewWidth, viewHeight);
    float noise = fract(dot(vec2(px), vec2(0.75487767, 0.56984029)) + float(frameCounter & 1023) * 0.61803399);
    vec3 glow = airGlow(px);
    bool ready = beam.r < 0.0;
#ifndef TAA
    vec3 now = ready || texelFetch(colortex7, px, 0).g > 0.0 ? pooled(px) : bright(px) + glow;
    color = vec4(packScene(now / (1.0 + peakOf(now)), noise), 1.0);
#else
    way = vec2(own & 1) * 2.0 - 1.0;
    ivec2 to = clamp(px + ivec2(way), ivec2(0), ivec2(size) - 1);
    vec2 corner = (vec2(px) + 0.5 + 0.5 * way) / size;
    vec3 a0 = bright(px) + glow, a1 = bright(ivec2(to.x, px.y)) + glow, a2 = bright(ivec2(px.x, to.y)) + glow, a3 = bright(to) + glow;            // 光柱变化很慢，旁边的跟自己用一样的
    vec4 mark = fromOwn(textureGather(colortex7, corner, 1));
    if (ready || mark.x + mark.y + mark.z + mark.w > 0.0) {                                        // 有水、有粒子的，换成画好的
        if (ready || mark.x > 0.0) a0 = pooled(px);
        if (ready || mark.y > 0.0) a1 = pooled(ivec2(to.x, px.y));
        if (ready || mark.z > 0.0) a2 = pooled(ivec2(px.x, to.y));
        if (ready || mark.w > 0.0) a3 = pooled(to);
    }
    vec4 peak = 1.0 + vec4(peakOf(a0), peakOf(a1), peakOf(a2), peakOf(a3));                         // 压到 0 到 1。四个都要除，合起来只除一次
    vec2 two = peak.xz * peak.yw;
    peak = peak.yxwz * two.yyxx / (two.x * two.y);
    vec3 c0 = toYcc(a0 * peak.x), c1 = toYcc(a1 * peak.y), c2 = toYcc(a2 * peak.z), c3 = toYcc(a3 * peak.w);
    // 周围的颜色范围，上一帧超出这个范围的不可信。一竖排一竖排地加：朝里的那一排，同组左右那个像素正好加好了
    vec3 b1 = BESIDE(c0), b2 = ACROSS(c0), b3 = ACROSS(c1);
    vec3 sum = c0 + c2 + b2, sq = c0 * c0 + c2 * c2 + b2 * b2;
    vec3 mean = (sum + BESIDE(sum) + c1 + c3 + b3) / 9.0;
    vec3 dev = sqrt(max((sq + BESIDE(sq) + c1 * c1 + c3 * c3 + b3 * b3) / 9.0 - mean * mean, vec3(0.0)));
    vec3 lo = min(min(min(c0, c1), min(c2, b1)), b2), hi = max(max(max(c0, c1), max(c2, b1)), b2);

    vec2 before = uv;
    bool moved = still < 0.5;                   // 镜头没动的话，上一帧就在原来的地方
#ifdef FRESH_CLOUDS
#ifdef BLOCKS_HALF
    ivec2 seat = min(px, ivec2(size) / 2 * 2 - 1) >> 1;
#else
    ivec2 seat = px;
#endif
    ivec2 shift = ivec2(frameCounter * 5, frameCounter * 7) >> 2 & 3, cell = seat + shift >> 2, first = cell * 4 - shift;
    float puff = 60000.0, clear = texelFetch(depthtex0, px, 0).r;                                    // clear 是 1：这一组四个像素里有看得见天的
    uint kind = 0u;
    clear = max(clear, BESIDE(clear));
    clear = max(clear, ACROSS(clear));
    if (clear >= 1.0 || cloudsBelow) {
        // 镜头不动，云也在飘。连周围的一起看，云边外面那一圈天空也跟着云走，边才不会虚。一个个算的，只看自己这一小格里面的四个：隔壁那一格要是没有重算，里面还是老早以前的远近
        ivec2 low = max(clamp(seat + ivec2(min(way, vec2(0.0))), first, first + 2), ivec2(0));
        kind = texelFetch(cells_at, roughCell(cell), 0).r;
        if (kind == 1u && crowded > 0.5) kind = 2u;                                                  // 名单装不下，近的也照很远的那样算（edges.csh）
        vec4 puffs = kind != 0u ? textureGather(block_far_at, (vec2(low) + 1.0) / vec2(textureSize(block_far_at, 0))) : uintBitsToFloat(textureGather(cells_at, vec2(farCell(cell + 1)) / vec2(textureSize(cells_at, 0)), 0));
        bool open = texelFetch(depthtex0, px, 0).r >= 1.0;
        if (open || cloudsBelow) puff = min(min(puffs.x, puffs.y), min(puffs.z, puffs.w));
        if (!open) kind = 0u;                                                                       // 看见的是地形、生物、手，每帧都是新画的
#ifdef DISTANT_HORIZONS
        if (texelFetch(dhDepthTex0, px, 0).r < 1.0) kind = 0u;                                       // 看见的是远景里的地形
#endif
    }
    puff = min(puff, BESIDE(puff));
    puff = min(puff, ACROSS(puff));                                                                 // 四个像素一组，得一样：下面走不走进去，整组要一起
    moved = moved || puff < 50000.0;
#endif
    if (moved) {
        // 自己和四个角里离得最近的，一样是同组的四个像素凑起来的
        vec4 z = fromOwn(textureGather(depthtex0, corner));
        vec2 best = vec2(0.0);
        float closest = z.x, d1 = BESIDE(z.z), d2 = ACROSS(z.y), d3 = ACROSS(z.x);
        d3 = BESIDE(d3);
        if (z.w < closest) { closest = z.w; best = way; }
        if (d1 < closest) { closest = d1; best = vec2(-way.x, way.y); }
        if (d2 < closest) { closest = d2; best = vec2(way.x, -way.y); }
        if (d3 < closest) { closest = d3; best = -way; }
        if (closest > 0.56) {                       // 手一直在同一个地方，不用算
            vec2 at = (vec2(px) + best + 0.5) / size - jitter() * 0.5;
            ivec2 there = px + ivec2(best);
            bool sky = closest >= 1.0;
            vec3 view = viewFromScreen(vec3(at, closest));
            float down = -dot(normalize(view), gbufferModelView[1].xyz);                     // 低头看水，看到的是水底：上一帧要到水底那一点原来的地方去找，不然人一动，水底就糊成一片、跟着拖
            if (down > 0.25 && cameraPosition != previousCameraPosition && texelFetch(colortex7, there, 0).g > 0.5 && (int(texelFetch(colortex1, there, 0).z * 65535.0 + 0.5) & 15) == M_WATER) {
                float ground = textureLod(colortex4, at, 0.0).z;
                if (ground > -view.z) view *= mix(1.0, min(ground / -view.z, 4.0), smoothstep(0.25, 0.55, down));
            }
#ifdef DISTANT_HORIZONS
            if (sky) { float d = texelFetch(dhDepthTex0, there, 0).r; if (d < 1.0) { sky = false; view = viewFromDistant(vec3(at, d)); } }
#endif
            vec3 world = sky ? mat3(gbufferModelViewInverse) * view : worldFromView(view) + (cameraPosition - previousCameraPosition);
            vec4 p = gbufferPreviousProjection * vec4(sky ? mat3(gbufferPreviousModelView) * world : (gbufferPreviousModelView * vec4(world, 1.0)).xyz, 1.0);
#ifdef FRESH_CLOUDS
            if (sky ? puff < 50000.0 : cloudsBelow && puff < length(view)) {                              // 看见的是云，按云有多远、飘了多少来找。人在云下面时，地形前面不会有云
                vec3 q = normalize(mat3(gbufferModelViewInverse) * view) * puff + gbufferModelViewInverse[3].xyz + (cameraPosition - previousCameraPosition);
                p = gbufferPreviousProjection * vec4((gbufferPreviousModelView * vec4(q + vec3(drift.x, 0.0, drift.y), 1.0)).xyz, 1.0);
            }
#endif
            before = p.w > 1e-3 ? uv - (at - (p.xy / p.w * 0.5 + 0.5)) : vec2(-1.0);        // 转到背后去的，上一帧没有
        }
    }
    if (before.x <= 0.0 || before.x >= 1.0 || before.y <= 0.0 || before.y >= 1.0) { color = vec4(packScene(a0 * peak.x, noise), 1.0); return; }
    float speed = length((before - uv) * size);
    vec3 past = speed < 0.01 ? openSqueezed(texelFetch(colortex2, px, 0).rgb) : sharpHistory(before);     // 没动就直接取，省几次采样
#ifndef SCENE_PACKED
    if (!(dot(past, past) < 4.0)) past = a0 * peak.x;                                              // 万一混进坏数，别让它一直留着
#endif
    float room = mix(ROOM.x, ROOM.y, saturate(speed * 0.1)), keep = mix(KEEP.x, KEEP.y, saturate(speed * 0.05));
#if TAA_STYLE == 0
    vec2 off_ = jitterStep(frameCounter) * 0.5;
    keep = 1.0 - (1.0 - keep) * exp(-2.2 * dot(off_, off_)) * 1.35;                          // 这一帧看的地方离像素正中间越近，越算数，画面就越锐
#endif
#ifdef FRESH_CLOUDS
    if (kind != 0u) room *= kind == 2u ? 1.5 : 1.25;                                              // 周围九个里有抄来的，真的颜色没那么多种，放宽一些，不然细的东西一帧有一帧没有
#endif
    // 超出范围的，朝着范围正中间拉回来，刚好拉到边上。下面都是两倍的数，省几次乘法；“离中间几个半宽”三个数最后一起除
    vec3 a = max(mean - dev * room, min(lo, mean)), b = min(mean + dev * room, max(hi, mean));
    vec3 mid = a + b, wide = b - a + vec3(8e-4, 4e-4, 8e-4), off = 2.0 * toYcc(past) - mid, others = wide.yzx * wide.zxy, u = abs(off) * others;
    float fits = min(wide.x * others.x / max(max(u.x, max(u.y, u.z)), 1e-20), 1.0);                // 1：旧画面在范围里面。越小，超出去越多
    vec3 old = mid + off * fits;
#ifdef FRESH_CLOUDS
    // 方块云一个个算的地方，每帧只算了一部分像素（notes.glsl 的 drawnNow）。抄来的不信，全用以前的，除非以前的明显不对（刚从东西后面露出来）；算过的多信一些，补回来
    if (kind != 0u) keep = drawnNow(seat, kind) ? 1.0 - min((1.0 - keep) * (kind == 2u ? 3.2 : 1.9), 0.6) : mix(0.4, 1.0, smoothstep(0.25, 0.75, fits));
#endif
    color = vec4(packScene(fromYcc(c0 * (1.0 - keep) + old * (0.5 * keep)), noise), 1.0);
#endif
}
