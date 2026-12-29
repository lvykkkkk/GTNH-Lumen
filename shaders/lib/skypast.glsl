// 云叠很多帧才干净：这块天上一帧在画面的哪里，和这一帧轮不轮到它算。画云的两步都要用
#include "/lib/stall.glsl"
#ifndef SPOT
#define SPOT gl_FragCoord.xy                                  // 正在算哪个像素的正中间。计算着色器里没有 gl_FragCoord，自己另外定义
#endif
/** 画面上 at 这个位置的云大概在多远。写实的云近的几百格、远的上万格，画的时候每一小块记一个数（skynew.csh），是里面最近的，人走动时旧画面才对得上。 */
#ifdef MIXED_CLOUDS
uniform sampler2D cloud_far_at;
float skyFar(vec2 at) { return clamp(textureLod(cloud_far_at, at, 0.0).r, 60.0, 12000.0); }
#else
float skyFar(vec2 at) { return 1e6; }                                      // 只有极光：远在天边，人走动它不动
#endif
/** seen 是上一帧在不在画面里。 */
vec2 skyWas(vec3 dir, vec2 at, out bool seen) {
    vec3 spot = dir * skyFar(at) + gbufferModelViewInverse[3].xyz + (cameraPosition - previousCameraPosition);
#ifdef MIXED_CLOUDS
    spot.xz += cloudRun() * frameTime;                                      // 云自己也在走
#endif
    vec4 q = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(spot, 1.0));
    vec2 was = q.xy / q.w * 0.5 + 0.5;                                      // 云的图不跟着抗锯齿抖，所以不用算上一帧抖到了哪
    seen = q.w > 0.0 && abs(was.x - 0.5) < 0.5 && abs(was.y - 0.5) < 0.5 && distance(cameraPosition, previousCameraPosition) < 64.0;             // 一下子传送走了，旧画面全不能用
    return was;
}
/** 上一帧存的是不是好数。刚进游戏、换维度时不是。 */
bool skySane(vec4 old) { float much = dot(old.rgb, old.rgb); return old.a >= 0.0 && old.a <= 1.0 && much < 1e6 && old.a + much > 0.0; }          // 全是 0 的是刚建好、还没画过的
/** 正在变天：云几秒钟就聚拢、散开，算得少了会看出一块快一块慢。 */
bool skyRush() {
#ifndef MIXED_CLOUDS
    return false;
#endif
    float f = mod(weatherNow().front, 2.0); return f > 0.004 && f < 0.996;
}
/** 每帧只算天空的几分之一，轮着来。帧数越高算得越少，每一块一秒里轮到的次数差不多：125 帧以上算八分之一，75 帧以上算四分之一，再低就算一半，免得跟不上。云按全分辨率画的话，再少算一半：像素多了三倍，活儿只多一倍。
    上一帧和平常都慢，才算慢：只看平常的话，载入时卡过以后好几秒都在白白多算。
    skyCalm 是平常的，skyShare 是这会儿最勤的：变天时，正在变的小块按它算，别的照平常（见 skynew.csh）。 */
#ifdef CLOUDS_FULL
const int SPARE = 2;
#else
const int SPARE = 1;
#endif
#ifdef MIXED_CLOUDS
int skyCalm() { return (min(frameTime, frame_usual) < 0.0133 ? 8 : 4) * SPARE; }                     // 写实的云每个像素算得多，帧数低的显卡也别一次算太多
#else
int skyCalm() { float t = min(frameTime, frame_usual); return (t < 0.0080 ? 8 : t < 0.0133 ? 4 : 2) * SPARE; }
#endif
int skyShare() { return skyRush() ? 2 * SPARE : skyCalm(); }
/** 每帧算 share 分之一的话，这一帧轮不轮到这一小块。块不能小，显卡是一小片一小片干活的，隔一个像素算一个省不下来。
    按余数轮：八分之一轮到的，四分之一、一半时也一定轮到。帧数在两档之间来回跳的时候，每一块照样最多隔 8 帧（全分辨率 16 帧）轮到一次。 */
bool skyDue(ivec2 tile, int share) {
    int odd = tile.x ^ tile.y, turn = odd & 1 | (tile.y & 1) << 1 | (odd >> 1 & 1) << 2 | (tile.y >> 1 & 1) << 3;               // 4×4 一轮，挨着的几块尽量错开
    return (turn & share - 1) == (frameCounter & share - 1);
}
float skyDither() { return fract(ign(SPOT, 0) + float(frameCounter / skyShare() & 1023) * 0.6180340); }
/** 新算的和旧的各占多少：轮到得少的，每次多占一点，跟上的快慢才一样。 */
#ifdef CLOUDS_FULL
float skyFresh() { int share = skyShare() / SPARE; return skyRush() ? 0.42 : share == 8 ? 0.26 : share == 4 ? 0.19 : 0.14; }                  // 全分辨率的每个像素自己攒自己的，多攒几次才没有细颗粒
#else
float skyFresh() { int share = skyShare(); return skyRush() ? 0.42 : share == 8 ? 0.36 : share == 4 ? 0.24 : 0.17; }
#endif
