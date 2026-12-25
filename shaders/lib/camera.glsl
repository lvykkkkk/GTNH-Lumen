// 镜头：矫正变形、热浪、灰尘、速度线、受伤、构图线。都是给 final.fsh 用的

/** 矫正广角变形：越靠两边越往里收，竖着的线还是直的（数学上叫 Pannini 投影）。返回这个像素该到原来画面的哪里去取。
    左右两边正好落在原来的边上，所以不会露出黑边，只是上下少看到一点。shape 是顶点着色器里按视野算好的。 */
vec2 unstretch(vec2 at, vec2 shape) {
    const float D = 0.6 * WIDE_FIX;                      // 1 是把两边完全收平，看着反而往里挤，用不到那么多
    float x = (at.x * 2.0 - 1.0) * shape.x, k = x * x / ((D + 1.0) * (D + 1.0)), c = (sqrt(1.0 + k * (1.0 - D * D)) - k * D) / (k + 1.0);
    return (at - 0.5) * (shape.x / shape.y * (D + c) / ((D + 1.0) * c)) + 0.5;
}

#ifdef NETHER
uniform sampler2D depthtex0;
/** 离得越远，隔着的热空气越多。手里的东西和近处不动。 */
float heatAt(vec2 at) {
    float d = textureLod(depthtex0, at, 0.0).r;
    return d < 0.56 ? 0.0 : smoothstep(9.0, 85.0, d >= 1.0 ? 200.0 : viewDepth(d));
}
/** 热浪：返回这里要偏到哪里去取画面。花纹跟着看的方向走，转头时不会粘在屏幕上。turn 是现在看着哪边（整圈是 1）。 */
vec2 heatWave(vec2 at, vec2 turn) {
    float far_ = heatAt(at);
    if (far_ <= 0.0) return vec2(0.0);
    vec2 p = turn * 3.0 + (at - 0.5) * vec2(viewWidth / viewHeight, 1.0) * 0.55;
    vec2 a = textureLod(noisetex, p * vec2(3.0, 2.0) - hourly(vec2(90.0, 1500.0)), 0.0).bg, b = textureLod(noisetex, p.yx * vec2(5.0, 7.0) - hourly(vec2(3200.0, -210.0)), 0.0).gb;
    vec2 go = ((a - 0.5) * 0.65 + (b - 0.5) * 0.45) * vec2(0.0115, 0.0085) * NETHER_HEAT * far_;
    return go * min(heatAt(at + go) / max(far_, 1e-3), 1.0);                    // 偏过去是近处的东西就少偏一点，近处的边才不会跟着扭
}
#endif

/** 镜头上的灰尘和指纹有多厚。图案一直在同一个地方，平时看不见，对着亮光才显出来。 */
float dirtOn(vec2 at) {
    vec2 p = at * vec2(viewWidth / viewHeight, 1.0);
    float smear = textureLod(noisetex, p * vec2(0.55, 0.31) + 0.17, 0.0).r, sum = 0.30 * smoothstep(0.35, 0.95, smear);          // 没擦干净的一层油
    for (int i = 0; i < 3; i++) {                                                // 三种大小的灰尘，大的离得近，虚一些
        float rows = i == 0 ? 6.0 : i == 1 ? 15.0 : 34.0;
        vec2 q = p * rows + float(i) * 7.3, cell = floor(q);
        float h = hash12(cell + float(i) * 17.0), size = 0.07 + 0.24 * sqr(fract(h * 37.9));
        if (h < 0.66) continue;
        vec2 o = fract(q) - 0.5 - (vec2(fract(h * 91.7), fract(h * 53.3)) - 0.5) * (1.0 - 2.0 * size);
        float d = length(o * vec2(1.0, 0.65 + 0.7 * fract(h * 29.3))) / size * (0.78 + 0.62 * textureLod(noisetex, o * 1.9 + h * 7.0, 0.0).b);                // 有扁有圆，边上坑坑洼洼，不是一个个正圆
        sum += smoothstep(1.0, i == 0 ? 0.72 : 0.40, d) * (0.45 + 0.55 * d * d) * (0.25 + 0.75 * fract(h * 71.3)) * (i == 0 ? 0.45 : 0.75);
    }
    for (int i = 0; i < 2; i++) {                                                // 两枚指纹：一圈圈的细纹，断断续续
        vec2 q = p - (i == 0 ? vec2(1.36, 0.27) : vec2(0.30, 0.70));
        float a = i == 0 ? 0.55 : -0.80;
        q = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a)) * vec2(1.0, 0.72);
        float r = length(q) / 0.082;
        if (r > 1.0) continue;
        float bend = textureLod(noisetex, q * 2.3 + float(i) * 0.41, 0.0).b, patch_ = textureLod(noisetex, q * 5.0 + float(i) * 0.23, 0.0).b;
        sum += smoothstep(0.0, 0.7, sin((length(q + vec2(0.0, 0.022)) * 150.0 + bend * 5.0) * 5.2)) * smoothstep(1.0, 0.55, r) * smoothstep(0.25, 0.60, patch_) * 0.55;
    }
    return sum;
}

/** 速度线：从正前方往外飞的细线，只在画面边上。from 是往哪个方向飞（画面上的位置），power 是有多快。 */
float speedLines(vec2 at, vec2 from, float power) {
    vec2 wide = vec2(viewWidth / viewHeight, 1.0), d = (at - from) * wide, m = (at - 0.5) * vec2(1.35, 1.10);
    float edge = smoothstep(0.42, 0.80, length(m) + 0.10 * power), r = length(d), sum = 0.0;
    if (edge <= 0.0) return 0.0;
    for (int i = 0; i < 2; i++) {
        float bins = i == 0 ? 74.0 : 118.0, a = atan(d.y, d.x) / 6.2831853 * bins, id = floor(a);
        float h = hash12(vec2(mod(id, bins), 3.1 + float(i) * 9.0)), s = r * (2.0 + 1.6 * h) - frameTimeCounter * 4.8 + h * 40.0, n = mod(floor(s), 64.0), f = fract(s);
        if (hash12(vec2(id, n + float(i) * 131.0)) > 0.16 + 0.20 * power) continue;                 // 大多数地方是空的
        float off = abs(fract(a) - 0.5) / bins * 6.2831853 * r, thin = (0.0016 + 0.0036 * h) * f;                           // 越往外越粗，往里收成一个尖
        sum += smoothstep(thin + 0.0012, 0.0, off) * smoothstep(0.0, 0.55, f) * smoothstep(1.0, 0.80, f);
    }
    return min(sum, 1.0) * edge * power;
}

#if GUIDE_LINES > 0
/** 构图线。at 是在画面（去掉黑边）里的位置，size 是它有多少个像素。x 是线，y 是线外面一圈暗边，亮的地方也看得清。 */
vec2 guideLines(vec2 at, vec2 size) {
#if GUIDE_LINES == 1
    vec2 d = abs(abs(at - 0.5) - 0.166667) * size;                               // 三分线
    float off = min(d.x, d.y);
#elif GUIDE_LINES == 2
    vec2 d = abs(at - 0.5) * size;                                               // 十字中线
    float off = min(d.x, d.y);
#elif GUIDE_LINES == 3
    vec2 d = (at - 0.5) * size;                                                  // 对角线
    float off = min(abs(d.x * size.y - d.y * size.x), abs(d.x * size.y + d.y * size.x)) / length(size);
#else
    vec2 d = abs(abs(at - 0.5) - 0.118034) * size;                               // 黄金比例：0.382 和 0.618
    float off = min(d.x, d.y);
#endif
    float wide = max(size.y / 1440.0, 0.75);
    return vec2(smoothstep(1.1, 0.4, off / wide), smoothstep(2.6, 1.0, off / wide));
}
#endif
