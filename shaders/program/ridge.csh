// 远处的山挡住太阳：记下哪里有多高，算出每处的山影有多高、眼前的空气晒得到几成太阳。存法见 lib/ridge.glsl。
// 三件事各管一批小组，互不相干，用的都是上一帧的结果，晚一帧看不出来
#include "/lib/common.glsl"
#include "/lib/distant.glsl"
#include "/lib/ridge.glsl"
#ifndef RIDGES
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
layout(local_size_x = 8, local_size_y = 8) in;
const int LOOKS = 40 * 23, TURNS = 137, AIRS = 12 * 7;                   // 看地形的、算山影的（每帧八分之一）、算空气的
const ivec3 workGroups = ivec3(1141, 1, 1);
layout(r32ui) coherent uniform uimage2D notes_img;
layout(rg16f) writeonly uniform image2D ridge_img;
uniform sampler2D depthtex0, colortex1;
uniform vec3 shadowLightPosition, sunPosition;
#include "/lib/weather.glsl"
const float NOBODY = -1000.0, PEAK = 256.0;                              // 还没见过那里有多高；世界最高到哪
/** 配套模组把真正的地面高度写进来了（Hills.java）。这时候不用自己攒。 */
bool surveyed() { return texelFetch(notes_at, ivec2(RIDGE_FLAG, 0), 0).r == 0x48494C4Cu; }

uint markOf(ivec2 cell) { return uint(cell.x >> 8 & 255) << 8 | uint(cell.y >> 8 & 255); }

/** 记下这一点有多高。几个线程可能同时写一格，先把装着别处的换掉，再比谁高。 */
void note(vec3 world) {
    ivec2 off = ivec2(floor((vec2(cameraPositionInt.xz & 15) + cameraPositionFract.xz + world.xz) / RIDGE_CELL)), cell = ridgeMid() + off, seat = RIDGE_NOTES + (cell & 255);
    if (any(greaterThan(abs(off), ivec2(124)))) return;
    uint mine = uint(clamp((world.y + cameraPosition.y + 128.0) * 8.0, 1.0, 65535.0)) << 16 | markOf(cell), was = imageLoad(notes_img, seat).r;
    if ((was & 65535u) != (mine & 65535u)) imageAtomicCompSwap(notes_img, seat, was, mine);
    imageAtomicMax(notes_img, seat, mine);
}
/** 画面每八个像素见方看一个点，下一帧换一个。只认方块；树叶往下扣 10 格，大约就是树底下的地：稀稀拉拉几棵树挡不住多少太阳，不能当成一座山。 */
void look(ivec2 i) {
    vec2 size = vec2(viewWidth, viewHeight);
    ivec2 px = ivec2((vec2(i) + fract(vec2(0.7548777, 0.5698403) * float(frameCounter & 1023))) / vec2(320.0, 184.0) * size);
    vec2 at = (vec2(px) + 0.5) / size;
    float d = texelFetch(depthtex0, px, 0).r, f = texelFetch(dhDepthTex0, px, 0).r;
    int mat = int(texelFetch(colortex1, px, 0).z * 65535.0 + 0.5) & 15;
    if (min(d, f) >= 1.0 || mat != M_BLOCK && mat != M_PBR && mat != M_LEAF) return;
    vec3 world = worldFromView(d < 1.0 ? viewFromScreen(vec3(at, d)) : viewFromDistant(vec3(at, f)));
    if (dot(world.xz, world.xz) > 2304.0) note(world - vec3(0.0, mat == M_LEAF ? 10.0 : 0.0, 0.0));
}

float tall(ivec2 cell) {
    uint v = texelFetch(notes_at, RIDGE_NOTES + (cell & 255), 0).r;
    return (v & 65535u) == markOf(cell) && v > 65535u ? float(v >> 16) / 8.0 - 128.0 : NOBODY;
}
/** 算一格的山影：朝太阳一格一格走过去，看哪座山的影子盖得最高。32 格以内的不算，那是影子图的事。 */
void turn(ivec2 t, vec3 light) {
    if (any(greaterThan(t, ivec2(257)))) return;
    ivec2 mid = ridgeMid(), cell = mid + ((t - 1 - mid + 128) & 255) - 128;
    // 自己攒的分不清是什么。单独一格特别高的是大树、高塔、信标的光柱，不是山：最多只比周围第三高的高 8 格
    float own = tall(cell);
    vec3 best = vec3(NOBODY);
    float least = 1e4;
    if (own > NOBODY && !surveyed()) {
        for (int k = 0; k < 9; k++) {
            float h = k == 4 ? NOBODY : tall(cell + ivec2(k % 3, k / 3) - 1);
            if (h > NOBODY) least = min(least, h);
            if (h > best.x) best = vec3(h, best.xy); else if (h > best.y) best = vec3(best.x, h, best.y); else if (h > best.z) best.z = h;
        }
        if (least < 1e4) own = min(own, (best.z > NOBODY ? best.z : least) + 8.0);
    }
    float top = NOBODY, flat_ = max(length(light.xz), 1e-3), drop = max(light.y, 0.0) / flat_ * RIDGE_CELL;
    vec2 way = light.xz / flat_;
    for (int k = 2; k < 128; k++) {
        ivec2 q = ivec2(floor(vec2(cell) + 0.5 + way * float(k)));
        if (PEAK - drop * float(k) < max(top, 0.0) || any(greaterThan(abs(q - mid), ivec2(124)))) break;                 // 再远的山影也盖不到更高，或者走出图了
        top = max(top, texelFetch(ridge_at, (q & 255) + 1, 0).g - drop * float(k));
    }
    imageStore(ridge_img, t, vec4(top, own, 0.0, 0.0));
}

/** 上一帧数出来的：山影里的雾，画面上最重的地方有多重。不到 FAINT 就当没有：那一帧谁也不会来查 airLit，算出来的也不用存。 */
const float FAINT = 0.01;
float heaviest() { return float(texelFetch(notes_at, ivec2(HILL_NOTES + (frameCounter + 3 & 3), 0), 0).r) / 4096.0; }
/** 一条视线：由近到远，把每一段晒不晒得到太阳加起来。shine 是太阳（月亮）这会儿还照不照得到地面上的空气。 */
void air(ivec2 i, float shine) {
    if (rainNow().gather >= 1.0) return;                                 // 满天雨云时哪里都晒不到太阳，也就没有山影
    vec2 at = ((vec2(i) + 0.5) / vec2(AIR_TILE)) * 2.0 - 1.0;
    vec3 dir = mat3(gbufferModelViewInverse) * normalize(vec3((at + gbufferProjection[2].xy) / vec2(gbufferProjection[0].x, gbufferProjection[1].y), -1.0));
    bool around = i.y >= AIR_TILE.y;
    if (around) {                                                        // 多出来的两排不在画面里，拿来朝四周看一圈：镜头还没转过去就知道那边有山影，转过去的那一帧才不会先亮一下
        int n = (i.y - AIR_TILE.y) * AIR_TILE.x + i.x;
        float way = float(n >> 2) * 0.1308997, up = (n & 3) == 0 ? -0.25 : (n & 3) == 1 ? -0.08 : (n & 3) == 2 ? 0.04 : 0.18;
        dir = vec3(sqrt(1.0 - up * up) * vec2(cos(way), sin(way)), up).xzy;
    }
    const float HAZE = 0.0009, SOFT = 9.0;
    float sum = 0.0, all = 1e-6, most = 0.0, last = smoothstep(-SOFT, SOFT, cameraPosition.y + 4.0 - ridgeAt(vec2(0.0)).r) * shine;
    bool wanted = !around && heaviest() > FAINT, seen = true;            // seen：视线还没碰到地面，这一段看得见
    for (int k = 0; k < AIR_LAYERS && (wanted || seen); k++) {
        float a = AIR_FAR * sqr(float(k) / float(AIR_LAYERS)), b = AIR_FAR * sqr(float(k + 1) / float(AIR_LAYERS)), w = exp(-a * HAZE) - exp(-b * HAZE), lit = 0.0;
        bool hit = false;
        if (b < 1900.0) {
            if (cameraPosition.y + dir.y * a > PEAK && dir.y > 0.0) lit = 1.0;                            // 比最高的山还高了
            else for (int j = 0; j < 2; j++) {
                float t = mix(a, b, 0.25 + 0.5 * float(j));
                vec3 p = dir * t;
                vec2 hill = ridgeAt(p.xz);
                lit += 0.5 * smoothstep(-SOFT, SOFT, p.y + cameraPosition.y + 4.0 - hill.r);
                hit = hit || t > 32.0 && p.y + cameraPosition.y < hill.g - 6.0;                           // 一格 16 格宽，贴着悬崖根时算出来的地面比人还高，近处不能信
            }
            sum += w * lit * shine;
            all += w;
        }
        if (seen && a > 40.0) most = max(most, (1.0 - last) * (1.0 - exp(-a * HAZE)));                    // 走到这里，有几成在山影里，再乘这么远的雾有多浓
        seen = seen && !hit;
        float now = sum / all;
        if (wanted) imageStore(ridge_img, ivec2(k % AIR_ACROSS, k / AIR_ACROSS) * AIR_TILE + ivec2(i.x, i.y + AIR_ROW), vec4(last, now, 0.0, 0.0));
        last = now;
    }
    imageAtomicMax(notes_img, ivec2(HILL_NOTES + (frameCounter & 3), 0), uint(most * 4096.0));
}

void main() {
    if (MOUNTAIN_SHADE <= 0.0) return;
    int g = int(gl_WorkGroupID.x);
    ivec2 in_ = ivec2(gl_LocalInvocationID.xy);
    if (g < LOOKS) {
        bool given = surveyed();
        if (gl_GlobalInvocationID == uvec3(0u)) {
            imageStore(ridge_img, RIDGE_GIVEN, vec4(given ? 1.0 : 0.0, smoothstep(FAINT, 0.05, heaviest()) * (1.0 - rainNow().gather), 0.0, 0.0));
            imageStore(notes_img, ivec2(HILL_NOTES + (frameCounter + 1 & 3), 0), uvec4(0u));
        }
        if (!given) look(ivec2(g % 40, g / 40) * 8 + in_);
        return;
    }
    vec3 light = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition), sun = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    g -= LOOKS;
    if (g < TURNS) {
        g = g * 8 + (frameCounter & 7);
        if (g < 33 * 33) turn(ivec2(g % 33, g / 33) * 8 + in_, light);
        return;
    }
    g -= TURNS;
    air(ivec2(g % 12, g / 12) * 8 + in_, dot(light, sun) > 0.0 ? smoothstep(0.0, 0.03, sun.y) : smoothstep(0.10, 0.22, -sun.y));             // 太阳落下去以后，地面上的空气都在地球自己的影子里，要到天全黑了才轮到月光
}
#endif
