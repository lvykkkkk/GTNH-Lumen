// 云叠很多帧才干净：这块天上一帧在画面的哪里，和这一帧轮不轮到它算。画云的两步都要用
/** 顺着 dir 看过去，云大概在多远。从下面看到的是云底；飞到云上面，看到的是云顶，而且离得近，估不准旧画面就对不上。 */
float skyFar(vec3 dir) {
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
    spot.xz += CLOUD_WIND * frameTime;                                      // 云自己也在走
    vec4 q = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(spot, 1.0));
    vec2 was = q.xy / q.w * 0.5 + 0.5 + jitterAt(frameCounter - 1) * 0.5;
    seen = q.w > 0.0 && abs(was.x - 0.5) < 0.5 && abs(was.y - 0.5) < 0.5;
    return was;
}
/** 上一帧存的是不是好数。刚进游戏、换维度时不是。 */
bool skySane(vec4 old) { float much = dot(old.rgb, old.rgb); return old.a >= 0.0 && old.a <= 1.0 && much < 1e6 && old.a + much > 0.0; }          // 全是 0 的是刚建好、还没画过的
/** 正在变天：云几秒钟就聚拢、散开，算得少了会看出一块快一块慢。 */
bool skyRush() { float f = mod(weatherNow().front, 2.0); return f > 0.004 && f < 0.996; }
/** 每帧只算天空的几分之一，轮着来。帧数越高算得越少，每一块一秒里轮到的次数差不多：125 帧以上算八分之一，75 帧以上算四分之一，再低就算一半，免得跟不上。 */
int skyShare() { return skyRush() ? 2 : frameTime < 0.0080 ? 8 : frameTime < 0.0133 ? 4 : 2; }
/** 这一帧轮不轮到这里算，轮不到就歇着。格子不能小，显卡是一小片一小片干活的，隔一个像素算一个省不下来。 */
bool skyRests() {
    ivec2 tile = ivec2(gl_FragCoord.xy) >> 3;
    int share = skyShare(), odd = tile.x + tile.y & 1, turn = share == 2 ? odd : share == 4 ? (tile.x & 1) << 1 | odd : (tile.x & 1) << 2 | odd << 1 | ((tile.x >> 1) + (tile.y >> 1) & 1);
    return turn != (frameCounter & share - 1);
}
float skyDither() { return fract(ign(gl_FragCoord.xy, 0) + float(frameCounter / skyShare() & 1023) * 0.6180340); }
/** 新算的和旧的各占多少：轮到得少的，每次多占一点，跟上的快慢才一样。 */
float skyFresh() { int share = skyShare(); return skyRush() ? 0.42 : share == 8 ? 0.36 : share == 4 ? 0.24 : 0.17; }
