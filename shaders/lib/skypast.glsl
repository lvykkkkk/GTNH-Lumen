// 云叠很多帧才干净：这块天上一帧在画面的哪里，和这一帧轮不轮到它算。画云的两步都要用
#ifndef SPOT
#define SPOT gl_FragCoord.xy                                  // 正在算哪个像素的正中间。计算着色器里没有 gl_FragCoord，自己另外定义
#endif
/** 顺着 dir 看过去，云大概在多远。从下面看到的是云底；飞到云上面，看到的是云顶，而且离得近，估不准旧画面就对不上。 */
float skyFar(vec3 dir) {
#ifndef CLOUDS
    return 1e6;                                                            // 只有极光：远在天边，人走动它不动
#endif
    Weather w = weatherNow();
    float eye = eyeHigh(w);
#ifdef CLOUDS
    if (aboveClouds(w)) {
        float level = CLOUD_LOW + 0.35 * THICK;
        level = dir.y < 0.0 ? min(level, eye - 12.0) : max(level, eye + 12.0);
        return clamp((level - eye) / dir.y, 30.0, 3000.0);
    }
#endif
    return clamp((CLOUD_LOW + 40.0 - eye) / dir.y, 80.0, 3000.0);
}
/** seen 是上一帧在不在画面里。 */
vec2 skyWas(vec3 dir, out bool seen) {
    vec3 spot = dir * skyFar(dir) + gbufferModelViewInverse[3].xyz + (cameraPosition - previousCameraPosition);
#ifdef CLOUDS
    spot.xz += CLOUD_WIND * frameTime;                                      // 云自己也在走
#endif
    vec4 q = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(spot, 1.0));
    vec2 was = q.xy / q.w * 0.5 + 0.5;                                      // 云的图不跟着抗锯齿抖，所以不用算上一帧抖到了哪
    seen = q.w > 0.0 && abs(was.x - 0.5) < 0.5 && abs(was.y - 0.5) < 0.5 && distance(cameraPosition, previousCameraPosition) < 64.0;             // 一下子传送走了，旧画面全不能用
    return was;
}
/** 上一帧存的是不是好数。刚进游戏、换维度时不是。 */
bool skySane(vec4 old) { float much = dot(old.rgb, old.rgb); return old.a >= 0.0 && old.a <= 1.0 && much < 1e6 && old.a + much > 0.0; }          // 全是 0 的是刚建好、还没画过的
/** 正在变天：云几秒钟就聚拢、散开，算得少了会看出一块快一块慢。 */
bool skyRush() { float f = mod(weatherNow().front, 2.0); return f > 0.004 && f < 0.996; }
/** 每帧只算天空的几分之一，轮着来。帧数越高算得越少，每一块一秒里轮到的次数差不多：125 帧以上算八分之一，75 帧以上算四分之一，再低就算一半，免得跟不上。云按全分辨率画的话，再少算一半：像素多了三倍，活儿只多一倍。 */
#ifdef CLOUDS_FULL
const int SPARE = 2;
#else
const int SPARE = 1;
#endif
int skyShare() { return (skyRush() ? 2 : frameTime < 0.0080 ? 8 : frameTime < 0.0133 ? 4 : 2) * SPARE; }
/** 这一帧轮不轮到这里算，轮不到就歇着。格子不能小，显卡是一小片一小片干活的，隔一个像素算一个省不下来。 */
bool skyRests() {
#if defined CLOUDS_FULL && !defined FINE_EFFECTS && !defined HALF_SKY
    ivec2 tile = ivec2(SPOT) >> 4;                                 // 大云那一步是半分辨率的，它的八格就是这里的十六格：两步算的必须是同一块
#else
    ivec2 tile = ivec2(SPOT) >> 3;
#endif
    int share = skyShare(), odd = tile.x ^ tile.y, turn = (odd & 1) << 3 | (tile.y & 1) << 2 | (odd >> 1 & 1) << 1 | tile.y >> 1 & 1;               // 4×4 一轮，挨着的几块尽量错开
    return turn * share >> 4 != (frameCounter & share - 1);
}
float skyDither() { return fract(ign(SPOT, 0) + float(frameCounter / skyShare() & 1023) * 0.6180340); }
/** 新算的和旧的各占多少：轮到得少的，每次多占一点，跟上的快慢才一样。 */
#ifdef CLOUDS_FULL
float skyFresh() { int share = skyShare() / SPARE; return skyRush() ? 0.42 : share == 8 ? 0.26 : share == 4 ? 0.19 : 0.14; }                  // 全分辨率的每个像素自己攒自己的，多攒几次才没有细颗粒
#else
float skyFresh() { int share = skyShare(); return skyRush() ? 0.42 : share == 8 ? 0.36 : share == 4 ? 0.24 : 0.17; }
#endif
