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
bool skySane(vec4 old) { return old.a >= 0.0 && old.a <= 1.0 && dot(old.rgb, old.rgb) < 1e6; }
/** 像棋盘那样每帧只算一半，两帧轮完。格子不能小，显卡是一小片一小片干活的，隔一个像素算一个省不下来。 */
bool skyRests() { return ((int(gl_FragCoord.x) >> 3) + (int(gl_FragCoord.y) >> 3) + frameCounter & 1) == 0; }
float skyDither() { return fract(ign(gl_FragCoord.xy, 0) + float(frameCounter >> 1 & 1023) * 0.6180340); }
