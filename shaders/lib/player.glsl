// 玩家自己的影子。真的去影子图里画一遍玩家，每帧要多花处理器 0.4 毫秒（盔甲、饰品、背包都得画），
// 所以直接用六个方盒子算：头、身子、两条胳膊、两条腿，走路时会摆。
uniform vec3 playerBodyVector, previousCameraPosition;            // relativeEyePosition、firstPersonCamera 在 light.glsl 里
uniform float frameTime;
uniform bool is_sneaking, isSpectator;

/** 光线打不打得到方盒子。o、d 在盒子自己的坐标里。 */
bool hitsBox(vec3 o, vec3 d, vec3 lo, vec3 hi) {
    vec3 a = (lo - o) / d, b = (hi - o) / d, near = min(a, b), far = max(a, b);
    return min(far.x, min(far.y, far.z)) > max(max(near.x, max(near.y, near.z)), 0.0);
}
bool hitsLimb(vec3 o, vec3 d, vec3 joint, float turn, vec3 lo, vec3 hi) {
    float c = cos(turn), s = sin(turn);
    mat2 m = mat2(c, s, -s, c);
    o -= joint;
    o.yz = m * o.yz;
    d.yz = m * d.yz;
    return hitsBox(o, d, lo, hi);
}

/** p 以人为原点。light 是往光源去的方向，已经带了抖动，抹平以后边缘是虚的。返回 1 是没挡住。 */
float playerShadow(vec3 p, vec3 light) {
    // 第三人称时镜头正对着玩家，沿着视线往前就是；直接用 relativeEyePosition 的话一秒只更新 20 次，会抖
    vec3 feet = (firstPersonCamera ? vec3(0.0) : -gbufferModelViewInverse[2].xyz * length(relativeEyePosition)) - vec3(0.0, is_sneaking ? 1.54 : 1.62, 0.0), o = p - feet, middle = o - vec3(0.0, 0.95, 0.0);
    float along = -dot(middle, light);
    if (isSpectator || along < 0.0 || dot(middle + light * along, middle + light * along) > 1.6) return 1.0;
    if (abs(o.x) < 0.7 && abs(o.z) < 0.7 && o.y > 0.03 && o.y < 2.1) return 1.0;                    // 玩家身上的像素自己不挡自己
    vec2 front = normalize(playerBodyVector.xz + vec2(1e-4, 0.0));
    mat2 turn = mat2(front.y, front.x, -front.x, front.y);                                         // 转到面朝 +z
    o.xz = turn * o.xz;
    vec3 d = light;
    d.xz = turn * d.xz;
    d += vec3(lessThan(abs(d), vec3(1e-4))) * 2e-4;
    const float u = 0.0586;                                                                        // 模型上一个像素多大
    float speed = min(length((cameraPosition - previousCameraPosition).xz) / max(frameTime, 1e-3) * 0.2, 1.0), swing = cos(frameTimeCounter * 11.5) * 1.2 * speed;
    return hitsBox(o, d, vec3(-4.0, 24.0, -4.0) * u, vec3(4.0, 32.0, 4.0) * u) || hitsBox(o, d, vec3(-4.0, 12.0, -2.0) * u, vec3(4.0, 24.0, 2.0) * u)
        || hitsLimb(o, d, vec3(-6.0, 22.0, 0.0) * u, swing, vec3(-2.0, -10.0, -2.0) * u, vec3(2.0, 2.0, 2.0) * u) || hitsLimb(o, d, vec3(6.0, 22.0, 0.0) * u, -swing, vec3(-2.0, -10.0, -2.0) * u, vec3(2.0, 2.0, 2.0) * u)
        || hitsLimb(o, d, vec3(-2.0, 12.0, 0.0) * u, -swing, vec3(-2.0, -12.0, -2.0) * u, vec3(2.0, 0.0, 2.0) * u) || hitsLimb(o, d, vec3(2.0, 12.0, 0.0) * u, swing, vec3(-2.0, -12.0, -2.0) * u, vec3(2.0, 0.0, 2.0) * u) ? 0.0 : 1.0;
}
