// 天空那一层（云、极光、天空里的光柱）的第二步：算新的。屏幕切成一小块一小块，每帧轮到几分之一，和上一步（cloud.fsh）搬过来的混在一起写回去；没轮到的整块马上结束。
// 单独一步，是因为和搬旧画面写在同一个程序里的话，没轮到算的像素也要多花一倍的时间
#include "/lib/common.glsl"
#if !defined SKY_LAYER || defined FRESH_CLOUDS && !defined CLOUD_BEAMS && AURORA == 0                  // 方块云不在这里画（见 blocks.csh），没有光柱也没有极光就没事可做
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#define FOR_CLOUDS
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#define WEATHER_HERE
#include "/lib/clouds.glsl"
#include "/lib/distant.glsl"
layout(local_size_x = 8, local_size_y = 8) in;                       // 一组管一小块：八个像素见方，全分辨率时是十六个，每个线程算四个像素
#if defined CLOUDS_FULL && defined FINE_EFFECTS
const vec2 workGroupsRender = vec2(1.0, 1.0);
#else
const vec2 workGroupsRender = vec2(0.51, 0.51);                      // 多出一点，宽高不是十六的倍数时最边上一条也轮得到
#endif
#if defined CLOUDS_FULL && !defined FINE_EFFECTS
const int EACH = 2;
#else
const int EACH = 1;
#endif
layout(rgba16f) uniform image2D colorimg3;
uniform sampler2D depthtex0, colortex6;
#ifdef MIXED_CLOUDS
layout(r32ui) uniform uimage2D cells_img;
layout(r16f) writeonly uniform image2D cloud_far;                       // 云有多远，一小块记一个
#else
layout(r32ui) readonly uniform uimage2D cells_img;
#endif
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
#ifdef IS_ANGELICA_SDLGPU
shared int wanted_;
#endif
ivec2 spot;                                      // 正在算第几个像素
#define SPOT (vec2(spot) + 0.5)
#include "/lib/skypast.glsl"
#include "/lib/skyopen.glsl"
#include "/lib/blocks.glsl"
vec3 sunDir, lightDir, lightColor, skyLight, bounce;
float shaftPower, gapHere, hillGap;
#include "/lib/beams.glsl"
#ifdef CLOUD_BEAMS
/** 天空那部分的光柱，和云一起叠很多帧，所以每帧几步就够平滑。 */
vec3 beams(vec3 dir, float noise) {
    float mu = dot(dir, lightDir);
    if (SHAFT_WIDE == 0.0 && mu < -0.25 || dot(lightColor, vec3(1.0)) < 1e-3) return vec3(0.0);                       // 背着太阳的那半边天看不出来，不算
    return lightColor * (shafts(dir, NEAR_AIR, noise, max(SHAFT_STEPS / 4, 2)) + farAir(dir, 1e6, noise, 2) * airLit(SPOT / vec2(imageSize(colorimg3)), airEnd(dir, 1e6), hillsNow())) * dustPhase(mu) * mix(smoothstep(-0.25, 0.15, mu), 1.0, min(SHAFT_WIDE, 1.0)) * shaftPower;
}
#endif

#if AURORA > 0 && !defined OTHER && !defined END && !defined NETHER
/** 极光：很高的地方挂着的一道道光幕。沿着视线走几步，光幕薄，所以下边亮、往上散开。 */
vec3 aurora(vec3 dir, float noise) {
    float amount = auroraNow(sunDir.y) * smoothstep(0.03, 0.22, dir.y);
    if (amount <= 0.0) return vec3(0.0);
    vec3 sum = vec3(0.0);
    const int STEPS = 14;
    float t = frameTimeCounter;                                                          // 每小时归零，所以下面都取整数圈
    const vec3 LAPS = floor(vec3(4.0, 6.0, 25.0) * AURORA_SPEED + 0.5) / 3600.0;
    for (int i = 0; i < STEPS; i++) {
        float h = (float(i) + noise) / float(STEPS), high = 1.0 + h * 0.62;
        vec2 p = dir.xz / (dir.y + 0.10) * high;
        float bend = textureLod(cloud_noise, vec3(p.x * 0.055 + fract(t * LAPS.x), 0.21, p.y * 0.055), 0.0).r;
        float n = textureLod(cloud_noise, vec3(p.x * 0.10 + bend * 0.55, 0.52 + fract(t * LAPS.y), p.y * 0.035 + bend * 0.3), 0.0).r;
        float sheet = saturate(1.0 - abs(n - 0.5) * 8.5), ray = 0.30 + 1.05 * smoothstep(0.30, 0.75, textureLod(cloud_noise, vec3(p.x * 1.3 + bend * 2.0, 0.8, p.y * 1.3 + fract(t * LAPS.z)), 0.0).g);           // 一根一根竖着的光丝
        if (AURORA_RAYS != 1.0) ray = max(mix(0.80, ray, AURORA_RAYS), 0.0);
        float glow = sheet * sheet * sheet * ray * exp(-h * 3.2 / AURORA_TALL) * smoothstep(0.0, 0.05, h + 0.02);
#if AURORA_COLOR == 1
        vec3 c = mix(vec3(0.10, 0.95, 0.90), vec3(0.12, 0.30, 1.00), smoothstep(0.0, 0.7, h));
#elif AURORA_COLOR == 2
        vec3 c = mix(vec3(1.00, 0.35, 0.60), vec3(0.62, 0.22, 1.00), smoothstep(0.0, 0.7, h));
#elif AURORA_COLOR == 3
        vec3 c = saturate(abs(fract(bend * 1.8 + h * 0.6 + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0) * 0.9 + 0.1;
#else
        vec3 c = mix(vec3(0.12, 1.00, 0.42), vec3(0.58, 0.20, 0.95), smoothstep(0.05, 0.65, h));
#endif
        sum += c * glow;
    }
    return sum / float(STEPS) * amount * 1.15 * AURORA_BRIGHTNESS;
}
#endif


#ifdef MIXED_CLOUDS
// 新算的先不急着和旧的混：等这一小块全算完，看看周围几个像素新算的都在什么范围，旧的超出去多少就拉回来多少。
// 云变得快的时候（变天、飞过去），旧画面已经不对了，照着混会拖影、发糊
const int PATCH = 8 * EACH;
shared vec4 patch_[PATCH * PATCH];               // 这一小块刚算好的，没算的不透明度是负的
shared float fars[64];                           // 每个线程看见的云里最近的有多远
shared vec3 moves[64];                           // 每个线程算的几个像素，新的比旧的亮了多少，看得见的天差了多少，原来多亮
shared int pace_;                                // 这一小块这会儿按几分之一算
vec4 olds[EACH * EACH];                          // 这个线程管的几个像素，旧的是什么、新的占多少（负数是不用混）
float shares[EACH * EACH];
int turn_;
int patchAt(ivec2 p) { return p.x + p.y * PATCH; }
#endif

/** 算一个像素。mine 是这一小块这一帧轮到了；没轮到的话，只补露出来、没有旧画面可用的。 */
void fill(bool mine) {
    vec4 old = imageLoad(colorimg3, spot);
    bool seen = old.a >= 0.0;
    if (old.a < 0.0 && old.a > -1500.0) return;                                              // 被地形挡着，以前也没画过
    vec2 size = vec2(imageSize(colorimg3)), at = SPOT / size;
    vec3 dir = towards(at);
    Weather w = weatherNow();
    if (dir.y < SKY_FROM && !aboveClouds(w)) { if (!seen) imageStore(colorimg3, spot, vec4(0.0, 0.0, 0.0, 1.0)); return; }              // 上一步要求补的，不管怎样都得写上一个好数
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;
    float limit, kind;
    if (!skyOpen(at, spot, limit, kind)) { if (!seen) imageStore(colorimg3, spot, LOST); return; }                                             // 被挡住的不算新的，留着以前的
    if (!mine && seen) return;                                                               // 没轮到
    bool there;
    vec2 was = skyWas(dir, at, there);
    float dither = skyDither();
    // 新算的这一下，落在这个像素里的随便哪一点。几次叠起来，边上就不是锯齿
    dir = towards(at + (vec2(fract(dither * 7.0 + float(frameCounter & 255) * 0.7548777), fract(dither * 13.0 + float(frameCounter & 255) * 0.5698403)) - 0.5) / size);
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;
    vec4 now = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef MIXED_CLOUDS
    vec3 light, top, low_;
    cloudLight(dir, sunDir, lightDir, lightColor, skyLight, bounce, light, top, low_);
    now = cloudMarch(cameraPosition, dir, limit, lightDir, light, top, low_, dither);
    fars[gl_LocalInvocationIndex] = min(fars[gl_LocalInvocationIndex], cloudSeen < 0.0 ? 5000.0 : cloudSeen);
#endif
#ifdef CLOUD_BEAMS
#ifdef MIXED_CLOUDS
    if (gapHere < 0.0) { gapHere = sunSeen(); hillGap = ridgeLit(vec3(0.0)); }
#else
    if (gapHere < 0.0) { gapHere = cloudGap(cameraPosition, lightDir); hillGap = ridgeLit(vec3(0.0)); }                       // 头顶有没有云挡着太阳：看得见天的才用得上
#endif
    if (limit > 1e8) now.rgb += beams(dir, dither);
#endif
#if AURORA > 0 && !defined OTHER && !defined END && !defined NETHER
#ifdef FRESH_CLOUDS
    if (limit > 1e8) now.rgb += aurora(dir, dither) * blocksAt(ivec2(at * vec2(viewWidth, viewHeight))).a;
#else
    if (limit > 1e8) now.rgb += aurora(dir, dither) * now.a;                               // 极光比云高，被云挡住
#endif
#endif
    float share = seen ? mix(skyFresh(), 0.44, saturate(length((was - at) * vec2(viewWidth, viewHeight)) * 0.1)) : 1.0;
#ifdef MIXED_CLOUDS
    patch_[patchAt(spot % PATCH)] = now;
    if (seen) moves[gl_LocalInvocationIndex] += vec3(luma(now.rgb) - luma(old.rgb), abs(now.a - old.a), luma(old.rgb));
    olds[turn_] = old;
    shares[turn_] = share;
#else
    imageStore(colorimg3, spot, mix(old, now, share));
#endif
}
#ifdef MIXED_CLOUDS
/** 旧的核对过再混，写回去。 */
void settle(int i) {
    if (shares[i] < 0.0) return;
    ivec2 at = spot % PATCH;
    vec4 now = patch_[patchAt(at)], sum = vec4(0.0), sq = vec4(0.0);
    if (shares[i] < 1.0) {
        float n = 0.0;
        for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
            ivec2 q = at + ivec2(x, y);
            if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(PATCH)))) continue;
            vec4 c = patch_[patchAt(q)];
            if (c.a < 0.0) continue;
            sum += c; sq += c * c; n += 1.0;
        }
        vec4 mean = sum / n, dev = sqrt(max(sq / n - mean * mean, vec4(0.0))) * 1.6 + vec4(vec3(0.03 * luma(mean.rgb) + 1e-4), 0.02);
        now = mix(clamp(olds[i], mean - dev, mean + dev), now, shares[i]);
    }
    imageStore(colorimg3, spot, now);
}
#endif

void main() {
    ivec2 tile = ivec2(gl_WorkGroupID.xy);
    spot = tile * 8 * EACH;
    keptWeather.front = rainNow().front;                                                    // 只为了知道是不是正在变天；整套天气等确定要算了再算
    int share = skyCalm();
#ifdef MIXED_CLOUDS
    if (skyRush()) {                                                                        // 变天时，云边扫过的算得勤些。记号只让一个线程看：隔壁的小块这时正往里写，各看各的会看到不一样的，有的走了、有的还在下面等，显卡就卡住了
        if (gl_LocalInvocationIndex == 0u) pace_ = stalled() ? 1 : (uint(frameCounter) + 720720u - imageLoad(cells_img, rushCell(tile)).r) % 720720u < 40u ? skyShare() : share;                 // 帧数数到 720720 归零
        memoryBarrierShared();
        barrier();
        share = pace_;
    }
#endif
    bool mine = skyDue(tile, share);
#ifdef IS_ANGELICA_SDLGPU
    if (!mine) {                                                                            // 上一步没法记名单，这里自己看：这一小块里有没有马上要算的（WANTED）
        wanted_ = 0;
        memoryBarrierShared();
        barrier();
        for (int i = 0; i < EACH * EACH; i++) {
            ivec2 q = spot + ivec2(gl_LocalInvocationID.xy) + ivec2(i & 1, i >> 1) * 8;
            if (all(lessThan(q, imageSize(colorimg3))) && imageLoad(colorimg3, q).a < -1500.0) wanted_ = 1;
        }
        memoryBarrierShared();
        barrier();
        if (wanted_ == 0) return;
    }
#else
    if (!mine && imageLoad(cells_img, skyCell(tile)).r != uint(frameCounter) + 1u) return;
#endif
    keptWeather = weatherNew();
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    shaftPower = shaftStrength(lightDir.y, saturate(float(eyeBrightnessSmooth.y) / 240.0));
    gapHere = -1.0;
#ifdef CLOUDS
    turnSpot = spotOf(lightDir);
#endif
#ifdef MIXED_CLOUDS
    fars[gl_LocalInvocationIndex] = 1e9;
    moves[gl_LocalInvocationIndex] = vec3(0.0);
#endif
    for (int i = 0; i < EACH * EACH; i++) {
        spot = tile * 8 * EACH + ivec2(gl_LocalInvocationID.xy) + ivec2(i & 1, i >> 1) * 8;
#ifdef MIXED_CLOUDS
        turn_ = i;
        shares[i] = -1.0;
        patch_[patchAt(spot % PATCH)] = vec4(-1.0);
#endif
        if (all(lessThan(spot, imageSize(colorimg3)))) fill(mine);
    }
#ifdef MIXED_CLOUDS
    memoryBarrierShared();
    barrier();
    if (gl_LocalInvocationIndex == 0u) {                                                    // 整块记一个：最近的云有多远，搬旧画面时用
        float near = 1e9;
        for (int k = 0; k < 64; k++) near = min(near, fars[k]);
#ifdef CLOUDS_FULL
        if (near < 1e8) imageStore(cloud_far, tile * 8 * EACH >> 4, vec4(near));
#else
        if (near < 1e8) imageStore(cloud_far, tile * 8 * EACH >> 3, vec4(near));
#endif
        if (skyRush()) {                                                                    // 正在变天，这一小块变得快：连同周围一圈，接下来都算得勤些，云边扫过来时才跟得上。没怎么变的（蓝天、云墙中间）照平常
            vec3 m = vec3(0.0);
            for (int k = 0; k < 64; k++) m += moves[k];
            if (m.y > 0.03 * float(64 * EACH * EACH) || abs(m.x) > 0.04 * m.z) for (int k = 0; k < 9; k++) imageStore(cells_img, rushCell(tile + ivec2(k % 3, k / 3) - 1), uvec4(frameCounter));
        }
    }
    for (int i = 0; i < EACH * EACH; i++) { spot = tile * 8 * EACH + ivec2(gl_LocalInvocationID.xy) + ivec2(i & 1, i >> 1) * 8; settle(i); }
#endif
}
#endif
