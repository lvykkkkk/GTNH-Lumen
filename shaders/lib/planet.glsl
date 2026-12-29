// 天上多的一颗行星。当成真的球来画：哪边亮看太阳在哪，所以一天里会有圆缺；星星和太阳会被它挡住，白天隔着空气发蓝、发淡。
// 光照那一步和水面倒影都用它。画倒影时没有立体噪声可查，就画简单一些的，水波一晃也看不出来
#include "/lib/term.glsl"
#ifdef CLOUD_NOISE_READY
#define speck(p) textureLod(cloud_noise, p, 0.0).rg
#else
#define PLANET_PLAIN
#define speck(p) vec2(0.5)
#endif
/** 一层环形山。把空间切成小格，一格里最多一个小球，球面从中间切过去就是一个圆坑。返回坑让这里的朝向歪多少。 */
vec3 craters(vec3 p, float scale, float chance_) {
    p *= scale;
    vec3 cell = floor(p);
    float h = hash12(cell.xy + cell.z * 37.17);
    if (h > chance_) return vec3(0.0);
    float r = 0.18 + 0.26 * fract(h * 531.7);
    vec3 off = fract(p) - 0.5 - (vec3(fract(h * 917.3), fract(h * 377.9), fract(h * 713.1)) - 0.5) * (1.0 - 2.2 * r);
    float d = length(off) / r;
    return off / r * (smoothstep(0.0, 0.62, d) * smoothstep(0.86, 0.70, d) * 1.10 - smoothstep(0.76, 0.90, d) * smoothstep(1.10, 0.96, d) * 0.70);          // 坑壁朝里，外沿一圈往外翻
}

// ---------- 月亮的脸 ----------
// 原来的月亮和“第二颗月亮”是一套：月面样式、颜色、亮度、光晕、圆缺都一样，缺也缺在同一边，只是坑的位置不同、第二颗小一圈
#if MOON_FACE == 1 && !defined SQUARE_SKY
const float MOON_GAIN = 5.5, MOON_DARK = 0.008;                                                     // 晒到的地方有多亮；背光的那半边是它的几成
vec3 moonHue(vec3 light) { return mix(vec3(luma(light)), light, 0.55); }
#else
const float MOON_GAIN = 26.0, MOON_DARK = 0.012;                                                    // 和 sky.glsl 里画的圆盘、方块一样
vec3 moonHue(vec3 light) { return light; }
#endif
/** 月面上 p 这一点晒得有多亮，p 离圆心 1 是边。light 是光从哪边来，z 朝着我们；which 是第几颗，0 是原来的。 */
float moonSkin(vec2 p, vec3 light, int which) {
#ifdef SQUARE_SKY
    p = (floor(p * 4.0) + 0.5) / 4.0;
    return step(0.12, dot(vec3(p, sqrt(max(1.0 - p.x * p.x, 0.0))), light)) * (0.70 + 0.30 * step(0.35, hash12(p * 7.0 + 3.0 + float(which) * 11.0)));
#else
    vec3 n = vec3(p, sqrt(max(1.0 - dot(p, p), 0.0)));
#if MOON_FACE == 1
    vec3 q = n * 0.94 + (which == 0 ? vec3(3.31, 1.27, 2.09) : vec3(7.42, 5.18, 0.63));
    float sea = smoothstep(0.50, 0.22, speck(q * 0.40 + 0.63).r + 0.22 * (speck(q * 1.10).g - 0.5)), tiny = speck(q * 2.40 + 0.11).g;
    vec3 bump = craters(q, 2.9, 0.55) * 0.60 + craters(q.zxy, 5.3, 0.55) * 0.55 + craters(q.yzx, 10.1, 0.50) * 0.45;
    vec2 star = p - (which == 0 ? vec2(-0.16, -0.62) : vec2(0.38, 0.30));                             // 一个年轻的大坑，往四周溅出亮亮的条纹
    float far_ = length(star), streak = smoothstep(0.35, 0.95, sin(atan(star.y, star.x) * 11.0 + 2.0 * sin(atan(star.y, star.x) * 4.0))) * smoothstep(0.75, 0.10, far_) * smoothstep(0.05, 0.09, far_) + smoothstep(0.075, 0.045, far_);
    float tone_ = mix(1.0, 0.36, sea) * (0.76 + 0.48 * tiny) + 0.26 * streak;
    return smoothstep(-0.02, 0.22, dot(n, light)) * saturate(0.35 + 0.65 * dot(normalize(n + bump * (0.25 + 0.75 * sqr(1.0 - saturate(dot(n, light))))), light)) * tone_;        // 满月没有影子，只看得见深浅；弯月的分界线上坑最显眼
#else
    return saturate(dot(n, light) * 3.0) * (0.72 + 0.28 * smoothstep(0.25, 0.75, hash12(floor(p * 3.5) + 3.0 + float(which) * 11.0)));
#endif
#endif
}

#if EXTRA_PLANET > 0 && !defined NETHER && !defined END && !defined OTHER
#define PLANET_READY
const float PLANET_WIDE = (EXTRA_PLANET == 1 ? 0.062 : EXTRA_PLANET == 2 ? 0.104 : 0.056) * PLANET_SIZE;            // 半径，按弧度算
const float PLANET_REACH = EXTRA_PLANET == 1 ? 2.32 : 1.20, SQUASH = EXTRA_PLANET == 1 ? 1.09 : EXTRA_PLANET == 2 ? 1.03 : 1.0;                   // 连环、连边上的光晕有几个半径大；转得快的行星是扁的

/** 在天上哪里。和星星一样挂着不动；“慢慢绕”的三天绕一圈，路线往南偏，和太阳、月亮错开。 */
vec3 planetAt() {
#if PLANET_PLACE == 1            // 北边。正午太阳就在它上面，所以白天是一弯，半夜最圆
    return vec3(0.302, 0.469, -0.830);
#elif PLANET_PLACE == 2          // 东边低处
    return vec3(0.835, 0.326, 0.444);
#elif PLANET_PLACE == 3          // 西边低处
    return vec3(-0.835, 0.326, 0.444);
#elif PLANET_PLACE == 4
    float a = 6.2831853 * (mod(day_now, 3.0) + float(worldTime) / 24000.0) / 3.0;
    return vec3(cos(a), sin(a) * vec2(0.780, 0.626));
#else                            // 南边
    return vec3(-0.180, 0.500, 0.847);
#endif
}

/** 环：离中心 x 个半径的地方有多密（x）、多亮（y）。里圈薄得透光，中间最厚，再往外有一道宽缝，外圈里还有一道细缝。 */
vec2 ringAt(float x) {
    float grain = speck(vec3(x * 0.95, 0.31, 0.77)).g - 0.5, wide = speck(vec3(x * 0.42, 0.62, 0.15)).r - 0.5;
    float inner = smoothstep(1.23, 1.32, x) * smoothstep(1.54, 1.49, x) * 0.32, middle = smoothstep(1.50, 1.58, x) * smoothstep(1.955, 1.935, x), outer = smoothstep(2.015, 2.040, x) * smoothstep(2.270, 2.245, x) * 0.72 * (1.0 - 0.85 * smoothstep(0.016, 0.004, abs(x - 2.205)));
    return vec2(saturate((inner + middle * 0.96 + outer) * (1.0 + 0.55 * grain)), 0.80 + 0.12 * middle + 0.55 * grain + 0.40 * wide);
}

#if EXTRA_PLANET == 4
/** 第二颗月亮。夜里的圆缺照游戏的月相，和原来的月亮一样；白天原来的月亮在地平线以下，没有可比的，就照太阳真正的方向算。最后一个数是挡住了多少后面的东西。 */
vec4 extraPlanet(vec3 dir, vec3 sunDir, vec3 moonLight, int phase) {
    const float SMALL = 0.80 * PLANET_SIZE;                                                         // 是原来的月亮的几成大
#ifdef SQUARE_SKY
    const float R = 0.052 * MOON_SIZE * SMALL;
#else
    const float R = 0.030 * MOON_SIZE * SMALL;
#endif
    vec3 at = planetAt();
    float c = dot(dir, at);
    if (dir.y < -0.01 || at.y < -0.5 || c < 1.0 - max(0.0085 * SMALL * SMALL * MOON_SIZE * MOON_SIZE * (MOON_GLOW > 1.0 ? 9.0 : 1.0), R * R)) return vec4(0.0);
    vec3 side = normalize(cross(sunDir, SKY_AXIS));                                                 // 和原来的月亮摆得一样正，缺的那边才朝着同一个方向
    side -= at * dot(side, at);
    side = dot(side, side) > 0.01 ? normalize(side) : normalize(cross(at, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(at, side), shine = vec3(0.0);
    vec2 p = vec2(dot(dir, side), dot(dir, up)) / R;
#ifdef SQUARE_SKY
    float ball = step(max(abs(p.x), abs(p.y)), 1.0);
#else
    float soft = 1.3 / max(gbufferProjection[1].y * viewHeight * R, 1.0), ball = smoothstep(1.0 + soft, 1.0 - soft, length(p));
#endif
    if (ball > 0.0) {
        float turn = float(phase) * 0.785398, day = smoothstep(-0.12, 0.0, sunDir.y), lit = moonSkin(p, normalize(mix(vec3(-sin(turn), 0.0, cos(turn)), vec3(dot(sunDir, side), dot(sunDir, up), 0.0 - dot(sunDir, at)), day) + vec3(0.0, 0.0, 1e-3)), 1);
        shine = (moonHue(moonLight) * (0.85 * MOON_GAIN * (lit + MOON_DARK)) + vec3(1.0, 0.97, 0.93) * exp(-vec3(0.030, 0.062, 0.130) / (max(dir.y, 0.0) + 0.09)) * (0.90 * day * lit)) * ball;        // 白天隔着空气发蓝、发淡
    }
    vec3 glow = moonGlow(c, 0.25, 900.0 / (SMALL * SMALL), moonLight);
#ifdef SQUARE_SKY
    glow *= 1.0 - ball;                                                                             // 原来的方月亮，光晕也只画在外面
#endif
    return vec4((shine + glow) * smoothstep(-0.01, 0.09, dir.y), ball);
}
#else
/** 球面上这一点什么颜色。p 是跟着行星自转的位置，y 朝着北极；bump 是地面往哪边歪。 */
vec3 planetSkin(vec3 p, out vec3 bump) {
    bump = vec3(0.0);
#if EXTRA_PLANET == 1            // 奶油色，一圈一圈很淡的条纹
    float y = p.y + (speck(p * vec3(0.45, 0.80, 0.45) + 0.17).r - 0.5) * 0.045;
    float band = speck(vec3(0.21, y * 1.35 + 0.33, 0.66)).r, thin = speck(vec3(0.83, y * 3.70, 0.12)).g;
#ifdef PLANET_PLAIN
    band = 0.5 + 0.3 * sin(y * 17.0);
#endif
    vec3 c = mix(vec3(0.58, 0.42, 0.25), vec3(0.98, 0.86, 0.62), smoothstep(0.20, 0.80, band * 0.68 + thin * 0.32));
    c = mix(c, vec3(1.00, 0.92, 0.74), 0.55 * exp(-sqr(y * 5.5)));
    return mix(c, vec3(0.52, 0.54, 0.50), 0.70 * smoothstep(0.72, 0.98, abs(p.y)));
#elif EXTRA_PLANET == 2          // 深浅不同的蓝，条纹被风吹得弯弯扭扭，飘着几缕白云，还有一个大风暴
    float wave = speck(p * vec3(0.50, 0.95, 0.50) + 0.17).r - 0.5, fold = speck(p * vec3(1.25, 2.70, 1.25) + 0.60).g - 0.5;
    vec2 spot = vec2(atan(p.x, p.z), p.y + 0.36) / vec2(0.46, 0.17);
    float eye = dot(spot, spot), y = p.y + wave * 0.17 + fold * 0.055 - 0.060 * spot.y * exp(-eye * 0.6);          // 条纹绕着风暴走
    float band = speck(vec3(0.21, y * 1.10 + 0.42, 0.66)).r, thin = speck(vec3(0.83, y * 3.90, 0.12)).g;
#ifdef PLANET_PLAIN
    band = 0.5 + 0.35 * sin(y * 13.0);
#endif
    vec3 c = mix(vec3(0.045, 0.145, 0.50), vec3(0.26, 0.56, 0.98), smoothstep(0.18, 0.82, band * 0.66 + thin * 0.34));
    float wisp = smoothstep(0.62, 0.90, speck(vec3(p.x * 0.42, y * 3.10 + 0.27, p.z * 0.42)).g + 0.16 * fold) * smoothstep(0.95, 0.70, abs(p.y));
    c = mix(c, vec3(0.86, 0.94, 1.00), 0.62 * wisp);
    c = mix(c, vec3(0.030, 0.085, 0.36), 0.80 * smoothstep(1.05, 0.45, eye));
    return mix(c, vec3(0.80, 0.91, 1.00), 0.60 * smoothstep(0.30, 0.0, abs(eye - 1.25)) * smoothstep(0.35, -0.9, spot.y));                          // 风暴的边上翻起一道白云
#else                            // 锈红色的沙漠，大片的深色岩石，两头是白的
    float big = speck(p * 0.46 + 0.23).r, mid = speck(p * 1.15 + 0.53).g, tiny = speck(p * 2.90 + 0.11).g;
    vec3 c = mix(vec3(0.80, 0.40, 0.19), vec3(0.29, 0.145, 0.10), 0.88 * smoothstep(0.53, 0.36, big * 0.72 + mid * 0.28)) * (0.74 + 0.52 * tiny);
    c = mix(c, vec3(0.96, 0.66, 0.42), 0.55 * smoothstep(0.58, 0.78, big));
#ifndef PLANET_PLAIN
    bump = craters(p, 3.7, 0.34) * 0.45 + craters(p.zxy, 8.3, 0.30) * 0.40;
#endif
    return mix(c, vec3(0.94, 0.93, 0.92), smoothstep(0.86, 0.91, p.y * (p.y > 0.0 ? 1.03 : -0.96) + (mid - 0.5) * 0.10));
#endif
}

vec3 planetTall(vec3 v, vec3 axis) { return v + axis * (dot(v, axis) * (SQUASH - 1.0)); }              // 把扁的星球拉回正圆，再当球算
/** 顺着 dir 看过去，这颗行星有多亮；最后一个数是挡住了多少后面的东西。 */
vec4 extraPlanet(vec3 dir, vec3 sunDir, vec3 moonLight, int phase) {
    const float R = PLANET_WIDE;
    vec3 at = planetAt();
    if (dir.y < -0.01 || at.y < -0.5 || dot(dir, at) < sqrt(max(1.0 - sqr(R * PLANET_REACH), 0.0))) return vec4(0.0);
    vec3 side = normalize(cross(at, vec3(0.0, 1.0, 0.0))), up = cross(side, at);
    // 星球前面还隔着空气：越低越淡、越发黄
    vec3 veil_ = exp(-vec3(0.030, 0.062, 0.130) / (dir.y + 0.09)) * smoothstep(-0.01, 0.09, dir.y);
    float soft = 1.3 / max(gbufferProjection[1].y * viewHeight * R, 1.0);                             // 一个像素是半径的几分之几，边上磨掉锯齿
#ifdef SQUARE_SKY
    const float BIT = EXTRA_PLANET == 1 ? 0.0086 : 0.0104;                                            // 像素风格：和方月亮一样，一个个大像素。环很细，格子要小一些才看得出缝
    vec2 dot_ = (floor(vec2(dot(dir, side), dot(dir, up)) / BIT) + 0.5) * BIT;
    dir = side * dot_.x + up * dot_.y + at * sqrt(max(1.0 - dot(dot_, dot_), 0.0));
    soft = 1e-4;
#endif
    // 转轴在画面里歪一点，再往后仰一点，看得见环是一个椭圆
#if EXTRA_PLANET == 1
    vec3 axis = up * 0.8325 + side * 0.3707 + at * 0.4115;
#else
    vec3 axis = up * 0.9130 - side * 0.3600 - at * 0.1920;
#endif
    vec3 o = planetTall(-at, axis), d = planetTall(dir, axis);
    float a = dot(d, d), b = dot(o, d) / a, apart = max(dot(o, o) - b * b * a, 0.0), m = sqrt(apart) / R;                 // m 是视线离球心多远，1 是球的边
    float ball = smoothstep(1.0 + soft, 1.0 - soft, m), t = -b - sqrt(max(R * R - apart, 0.0) / a);
    vec3 c = vec3(0.0);
    if (ball > 0.0) {
        vec3 h = normalize(o + d * t), n = normalize(planetTall(h, axis)), e = normalize(cross(axis, at)), f = cross(e, axis), bump;
        float turn = 6.2831853 * fract(frameTimeCounter * 5.0 / 3600.0);           // 自己转，一小时整圈
        vec2 spin = vec2(cos(turn), sin(turn)), flat_ = vec2(dot(h, e), dot(h, f));
        vec3 p = vec3(flat_.x * spin.x - flat_.y * spin.y, dot(h, axis), flat_.x * spin.y + flat_.y * spin.x);
        c = planetSkin(p, bump);
#if EXTRA_PLANET > 2
        bump = vec3(bump.x * spin.x + bump.z * spin.y, bump.y, bump.z * spin.x - bump.x * spin.y);
        float sunny_ = dot(n, sunDir), lit = smoothstep(-0.02, 0.16, sunny_) * saturate(dot(normalize(n + e * bump.x + axis * bump.y + f * bump.z), sunDir) + 0.03);            // 岩石的星球：明暗分界很利落，坑在分界线附近最显眼
        c *= pow(lit, 0.75);
#else
        float lit = pow(saturate((dot(n, sunDir) + 0.07) / 1.07), 0.85), edge = saturate(-dot(n, dir));                  // 气态的：分界线柔和，边上暗下去
        c *= lit * mix(0.40, 1.0, sqrt(edge));
#endif
#if EXTRA_PLANET == 2
        c += vec3(0.16, 0.38, 0.92) * pow(1.0 - edge, 3.0) * lit * 0.75;                             // 边上一圈亮的是大气
#elif EXTRA_PLANET == 1
        float up_ = dot(sunDir, axis), s = -dot(h, axis) / (abs(up_) < 1e-3 ? 1e-3 : up_);
        if (s > 0.0) c *= 1.0 - 0.72 * ringAt(length(h + sunDir * s)).x * smoothstep(0.03, 0.16, abs(up_));                    // 环的影子落在球上。太阳正对着环的边时影子细得只剩一条线，会断成虚线，就不画了
#endif
    }
    float cover = ball;
#if EXTRA_PLANET == 1
    float slope = dot(dir, axis), far_ = dot(at, axis) / (abs(slope) < 1e-3 ? 1e-3 : slope);
    vec3 q = (dir * far_ - at) / R;
    float x = length(q);
    if (far_ > 0.0 && x > 1.2 && x < 2.3) {
        vec2 ring = ringAt(x);
        float s = dot(q, sunDir), high = dot(sunDir, axis);
        float shade = s < 0.0 ? smoothstep(0.94, 1.03, length(planetTall(q - sunDir * s, axis))) : 1.0;                   // 球的影子落在环上
        vec3 r = vec3(0.94, 0.85, 0.70) * ring.y * shade * (high * slope < 0.0 ? 0.62 + 0.38 * smoothstep(0.0, 0.3, abs(high)) : 0.52);          // 太阳照着的那一面更亮；另一面是透过来的光
        bool before = far_ < t || ball <= 0.0;
        c = before ? c * ball * (1.0 - ring.x) + r * ring.x : c * ball + r * ring.x * (1.0 - ball);
        cover = 1.0 - (1.0 - ball) * (1.0 - ring.x);
    } else c *= ball;
#else
    c *= ball;
    if (m > 1.0 - soft && m < PLANET_REACH) c += (EXTRA_PLANET == 2 ? vec3(0.22, 0.46, 1.00) * 0.42 : vec3(0.95, 0.58, 0.40) * 0.12) * (1.0 - ball) * exp((1.0 - m) * 24.0) * smoothstep(PLANET_REACH, 1.05, m) * smoothstep(-0.15, 0.60, dot(normalize(dir - at * dot(dir, at)), normalize(sunDir - at * dot(sunDir, at) + 1e-4)) + 0.35 * dot(-at, sunDir));            // 球外面透出来的一圈大气
#endif
    return vec4(c * vec3(1.0, 0.97, 0.93) * 1.25 * veil_, cover);
}
#endif
#endif
/** 看得清坑和暗斑的月亮。朝着我们的永远是同一面；圆缺照游戏的月相来。 */
vec3 moonFace(vec3 dir, vec3 sunDir, vec3 moonLight, int phase) {
    if (dot(dir, sunDir) > 0.00052 * MOON_SIZE * MOON_SIZE - 1.0) return vec3(0.0);
    vec3 side = normalize(cross(sunDir, SKY_AXIS)), up = cross(side, sunDir);
    vec2 p = vec2(dot(dir, side), dot(dir, up)) / (0.030 * MOON_SIZE);
    float r = length(p), soft = 1.3 / max(gbufferProjection[1].y * viewHeight * 0.030 * MOON_SIZE, 1.0), turn = float(phase) * 0.785398;
    if (r > 1.0 + soft) return vec3(0.0);
    return moonHue(moonLight) * (MOON_GAIN * (moonSkin(p, vec3(-sin(turn), 0.0, cos(turn)), 0) + MOON_DARK)) * smoothstep(1.0 + soft, 1.0 - soft, r);
}
/** 水面映出来的行星。没有选行星时是黑的，等于不加。第二颗月亮的倒影要亮得多：原来的月亮在水上是一片晃眼的亮光，老老实实照着映，它淡得看不见。 */
vec3 planetMirror(vec3 dir, vec3 sunDir, vec3 moonLight, int phase) {
#ifdef PLANET_READY
    return extraPlanet(dir, sunDir, moonLight * (EXTRA_PLANET == 4 ? 16.0 * SUN_GLITTER : 1.0), phase).rgb;
#else
    return vec3(0.0);
#endif
}
