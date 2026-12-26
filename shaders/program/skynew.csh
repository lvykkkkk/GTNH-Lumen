// 天空那一层（云、极光、天空里的光柱）的第二步：算新的。屏幕切成一小块一小块，每帧轮到几分之一，和上一步（cloud.fsh）搬过来的混在一起写回去；没轮到的整块马上结束。
// 单独一步，是因为和搬旧画面写在同一个程序里的话，没轮到算的像素也要多花一倍的时间
#include "/lib/common.glsl"
#ifndef SKY_LAYER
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
layout(r32ui) readonly uniform uimage2D sky_wanted;
uniform sampler2D depthtex0, colortex6;
#ifdef CLOUDS
uniform sampler2D colortex12;                    // 画好的荚状云和雷雨云
#endif
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
uniform float frameTime;
ivec2 spot;                                      // 正在算第几个像素
#define SPOT (vec2(spot) + 0.5)
#include "/lib/skypast.glsl"
#include "/lib/skyopen.glsl"
vec3 sunDir, lightDir, lightColor, skyLight, bounce;
float shaftPower, gapHere;
#include "/lib/beams.glsl"
#ifdef CLOUD_BEAMS
/** 天空那部分的光柱，和云一起叠很多帧，所以每帧几步就够平滑。 */
vec3 beams(vec3 dir, float noise) {
    float mu = dot(dir, lightDir);
    if (mu < -0.25 || dot(lightColor, vec3(1.0)) < 1e-3) return vec3(0.0);                       // 背着太阳的那半边天看不出来，不算
    return lightColor * (shafts(dir, NEAR_AIR, noise, max(SHAFT_STEPS / 4, 2)) + farAir(dir, 1e6, noise, 2)) * dustPhase(mu) * smoothstep(-0.25, 0.15, mu) * shaftPower;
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
    for (int i = 0; i < STEPS; i++) {
        float h = (float(i) + noise) / float(STEPS), high = 1.0 + h * 0.62;
        vec2 p = dir.xz / (dir.y + 0.10) * high;
        float bend = textureLod(cloud_noise, vec3(p.x * 0.055 + fract(t * 4.0 / 3600.0), 0.21, p.y * 0.055), 0.0).r;
        float n = textureLod(cloud_noise, vec3(p.x * 0.10 + bend * 0.55, 0.52 + fract(t * 6.0 / 3600.0), p.y * 0.035 + bend * 0.3), 0.0).r;
        float sheet = saturate(1.0 - abs(n - 0.5) * 8.5), ray = 0.30 + 1.05 * smoothstep(0.30, 0.75, textureLod(cloud_noise, vec3(p.x * 1.3 + bend * 2.0, 0.8, p.y * 1.3 + fract(t * 25.0 / 3600.0)), 0.0).g);           // 一根一根竖着的光丝
        float glow = sheet * sheet * sheet * ray * exp(-h * 3.2) * smoothstep(0.0, 0.05, h + 0.02);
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


/** 算一个像素。mine 是这一小块这一帧轮到了；没轮到的话，只补露出来、没有旧画面可用的。 */
void fill(bool mine, bool rush, bool flying) {
    vec4 old = imageLoad(colorimg3, spot);
    bool seen = old.a >= 0.0;
    if (old.a < 0.0 && old.a > -1500.0) return;                                              // 被地形挡着，以前也没画过
    vec2 size = vec2(imageSize(colorimg3)), at = SPOT / size;
    vec3 dir = towards(at);
    Weather w = weatherNow();
    if (dir.y < 0.015 && eyeHigh(w) < CLOUD_LOW) { if (!seen) imageStore(colorimg3, spot, vec4(0.0, 0.0, 0.0, 1.0)); return; }              // 上一步要求补的，不管怎样都得写上一个好数
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;
    float limit, kind;
    if (!skyOpen(at, spot, limit, kind)) { if (!seen) imageStore(colorimg3, spot, LOST); return; }                                             // 被挡住的不算新的，留着以前的
    bool rest = !mine;
#ifdef CLOUDS
    if (rest && rush) {                                                                    // 变天时，正在化开、合拢的那一圈算得勤：变得太快，隔格算会看出棋盘一样的印子
#ifdef CLOUDS_FULL
        ivec2 bit = spot >> 3;
        bool often = (bit.x + bit.y + frameCounter & 1) == 0;                              // 全分辨率的每帧都算太慢，八个像素一小块，隔一帧算一次
#else
        const bool often = true;
#endif
#ifdef BLOCK_CLOUDS
        rest = !often;                                                                     // 方块到处都在弹出来、缩回去
#else
        vec2 away_ = (CLOUD_LOW + vec2(10.0, 0.9 * THICK) - eyeHigh(w)) / dir.y;                  // 云有厚度，底和顶各看一眼
        if (away_.x > 0.0 && away_.x < 3000.0) {
            vec2 low = cameraPosition.xz + dir.xz * away_.x, high = cameraPosition.xz + dir.xz * away_.y;
            float even = cloudMap(low).g, a = frontAt(low, w, even), b = frontAt(high, w, even);
            if (max(a, b) > 0.005 && min(a, b) < 0.995) rest = !often;
        }
#endif
    }
    if (flying && aboveClouds(w)) rest = false;                                            // 贴着云飞，云在画面上挪得快，隔格算边上会有锯齿
#endif
    if (rest && seen) return;
    bool there;
    vec2 was = skyWas(dir, there);
    float dither = skyDither();
    // 新算的这一下，落在这个像素里的随便哪一点。几次叠起来，边上就不是锯齿
    dir = towards(at + (vec2(fract(dither * 7.0 + float(frameCounter & 255) * 0.7548777), fract(dither * 13.0 + float(frameCounter & 255) * 0.5698403)) - 0.5) / size);
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;
    vec4 now = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef CLOUDS
    vec3 light, top, low_;
    cloudLight(dir, sunDir, lightDir, lightColor, skyLight, bounce, light, top, low_);
    now = cloudMarch(cameraPosition, dir, limit, lightDir, light, top, low_, dither);
    if (max(w.lens, w.storm) > 0.01) { vec4 far_ = texelFetch(colortex12, ivec2(SPOT * vec2(textureSize(colortex12, 0)) / size), 0); now = vec4(now.rgb + far_.rgb * now.a, now.a * far_.a); }          // 大云在这一层后面
#endif
#ifdef CLOUD_BEAMS
    if (gapHere < 0.0) gapHere = cloudGap(cameraPosition, lightDir);                       // 头顶有没有云挡着太阳：看得见天的才用得上
    if (limit > 1e8) now.rgb += beams(dir, dither);
#endif
#if AURORA > 0 && !defined OTHER && !defined END && !defined NETHER
    if (limit > 1e8) now.rgb += aurora(dir, dither) * now.a;                               // 极光比云高，被云挡住
#endif
#ifdef BLOCK_CLOUDS
    if (seen) now = mix(old, now, 0.40);                                   // 方块云没有噪点，叠几次把边上的锯齿磨平就够，叠多了会拖影
#else
    if (seen) now = mix(old, now, mix(skyFresh(), 0.44, saturate(length((was - at) * vec2(viewWidth, viewHeight)) * 0.1)));
#endif
    imageStore(colorimg3, spot, now);
}

void main() {
    ivec2 tile = ivec2(gl_WorkGroupID.xy);
    spot = tile * 8 * EACH;
    keptWeather.front = rainNow().front;                                                    // 只为了知道是不是正在变天；整套天气等确定要算了再算
    bool rush = skyRush(), mine = !skyRests(), flying = cameraPosition.y + (rain_gather > 0.0 ? 80.0 : 24.0) > CLOUD_LOW && distance(cameraPosition, previousCameraPosition) > 0.05;
    if (!mine && !rush && !flying && imageLoad(sky_wanted, tile).r != uint(frameCounter) + 1u) return;
    keptWeather = weatherNew();
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    shaftPower = shaftStrength(lightDir.y, saturate(float(eyeBrightnessSmooth.y) / 240.0));
    gapHere = -1.0;
#ifdef CLOUDS
    turnSpot = spotOf(lightDir);
#endif
    for (int i = 0; i < EACH * EACH; i++) {
        spot = tile * 8 * EACH + ivec2(gl_LocalInvocationID.xy) + ivec2(i & 1, i >> 1) * 8;
        if (all(lessThan(spot, imageSize(colorimg3)))) fill(mine, rush, flying);
    }
}
#endif
