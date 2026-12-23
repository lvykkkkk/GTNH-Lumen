// 在画面里找倒影。用它之前要先声明 depthtex0

const float STRIDE = 1.0 + 6.2 / float(REFLECTION_STEPS);          // 每一步比上一步大多少倍。步数越多迈得越密，都能找到几百格外，细的东西才不会漏掉

/** 在画面里找反射到的东西。找到返回 1。up 是朝上的方向，low 是最低多高才算：平的水面只会倒映比它高的东西，
    不比它高的是水面自己（远处几乎贴着水面看，差半个像素就会撞上），算进去的话会把水底当成倒影，还会一闪一闪。 */
float traceScreen(vec3 view, vec3 dir, float noise, vec3 up, float low, out vec2 hit) {
    float len = 0.35, t = len * (0.4 + noise * 0.6);
    vec2 shake = jitter() * 0.5;                // 深度图是抖动着画的，取的时候要跟着挪
    for (int i = 0; i < REFLECTION_STEPS; i++) {
        vec3 p = view + dir * t;
        if (p.z > -near) return 0.0;
        vec3 s = screenFromView(p);
        if (abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) return 0.0;
        float z = textureLod(depthtex0, s.xy + shake, 0.0).r;
        vec3 q = viewFromScreen(vec3(s.xy, z));
        float gap = q.z - p.z;                                                          // 大于 0：走到东西后面了
        if (gap > 0.0 && z > 0.56 && dot(q, up) > low) {
            if (gap > len * 1.6 + 0.6 || z >= 1.0) { if (z >= 1.0) return 0.0; }
            else {
                float a = t - len, b = t;                                               // 对半找准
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
        len *= STRIDE;
        t += len;
    }
    return 0.0;
}
