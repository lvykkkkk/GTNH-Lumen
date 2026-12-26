// 在画面里找倒影。用它之前要先声明 depthtex0

const float STRIDE = 1.0 + 6.2 / float(REFLECTION_STEPS);          // 每一步比上一步大多少倍。步数越多迈得越密，都能找到几百格外，细的东西才不会漏掉

/** 在画面里找反射到的东西。找到返回 1。up 是朝上的方向，low 是最低多高才算：平的水面只会倒映比它高的东西，
    不比它高的是水面自己（远处几乎贴着水面看，差半个像素就会撞上），算进去的话会把水底当成倒影，还会一闪一闪。 */
float traceScreen(vec3 view, vec3 dir, float noise, vec3 up, float low, out vec2 hit) {
    float len = 0.35, t = len * (0.4 + noise * 0.6);
    vec2 shake = jitter() * 0.5;                // 深度图是抖动着画的，取的时候要跟着挪
    // 每一步要算“走到屏幕的哪里、比那里的东西远还是近”。两样都是 t 的一次式除以远近，先把系数并好，一步只剩一次除法；真走到东西后面了，才算那个点到底在哪
    vec2 from = 0.5 * vec2(gbufferProjection[0].x * view.x + gbufferProjection[2].x * view.z, gbufferProjection[1].y * view.y + gbufferProjection[2].y * view.z);
    vec2 go = 0.5 * vec2(gbufferProjection[0].x * dir.x + gbufferProjection[2].x * dir.z, gbufferProjection[1].y * dir.y + gbufferProjection[2].y * dir.z);
    vec2 near_ = vec2(2.0 * gbufferProjectionInverse[2].w, gbufferProjectionInverse[3].w - gbufferProjectionInverse[2].w) / -gbufferProjectionInverse[3].z;          // 深度图里的数乘前一个、加后一个，是远近的倒数
    for (int i = 0; i < REFLECTION_STEPS; i++) {
        float away_ = -view.z - dir.z * t;
        if (away_ < near) return 0.0;
        vec2 at = (from + go * t) / away_;
        if (max(abs(at.x), abs(at.y)) > 0.5) return 0.0;
        float z = textureLod(depthtex0, at + 0.5 + shake, 0.0).r;
        if (away_ * (z * near_.x + near_.y) > 1.0) {                                    // 走到东西后面了
            vec3 q = viewFromScreen(vec3(at + 0.5, z));
            if (z > 0.56 && dot(q, up) > low) {
                if (z >= 1.0) return 0.0;
                if (q.z + away_ <= len * 1.6 + 0.6) {
                    float a = t - len, b = t;                                               // 对半找准
                    vec3 s;
                    for (int k = 0; k < 4; k++) {
                        float m = (a + b) * 0.5;
                        s = screenFromView(view + dir * m);
                        q = viewFromScreen(vec3(s.xy, textureLod(depthtex0, s.xy + shake, 0.0).r));
                        if (q.z > (view + dir * m).z && dot(q, up) > low) b = m; else a = m;
                    }
                    s = screenFromView(view + dir * b);
                    hit = s.xy + shake;
                    vec2 e = min(s.xy, 1.0 - s.xy);
                    return smoothstep(0.0, 0.06, min(e.x, e.y * 1.5));
                }
            }
        }
        len *= STRIDE;
        t += len;
    }
    return 0.0;
}
