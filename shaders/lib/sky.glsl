// 查天空、画太阳月亮星星。需要 colortex6（天空查找表）
#include "/lib/skyhue.glsl"

const vec2 SKY_SIZE = vec2(96.0, 64.0);

/** 查找表的坐标：横向是和太阳的水平夹角，纵向是仰角，地平线附近分得细一些。 */
vec2 skyUv(vec3 dir, vec3 sunDir) {
    vec2 a = dir.xz, b = sunDir.xz;
    float c = dot(a, b) * inversesqrt(max(dot(a, a) * dot(b, b), 1e-8));
    vec2 uv = sqrt(saturate(vec2(0.5 - 0.5 * c, dir.y)));
#ifdef OTHER
    uv.x = 0.5;                         // 四面一样，最右边一列另有用处
#endif
    return uv * ((SKY_SIZE - 1.0) / SKY_SIZE) + 0.5 / SKY_SIZE;
}

vec3 skyColorAt(sampler2D lut, vec3 dir, vec3 sunDir) {
    vec3 c = textureLod(lut, skyUv(dir, sunDir), 0.0).rgb;
    if (SKY_BRIGHTNESS != 1.0 || NIGHT_SKY != 1.0) c *= skyGain(sunDir.y);
    return c;
}

/** 那个方向的天空底色，地平线以下是虚空。远处的雾也用这个颜色，视距边缘才和背景接得上，不会留一圈白边。 */
vec3 skyBase(sampler2D lut, vec3 dir, vec3 sunDir) {
#if defined NETHER
    return skyColorAt(lut, vec3(0.0, 1.0, 0.0), sunDir);
#elif defined END
    return skyColorAt(lut, vec3(dir.x, sqrt(dir.y * dir.y + 0.004), dir.z), sunDir);           // 上下对称，地平线那里磨圆，不留接缝
#else
    vec3 c = skyColorAt(lut, vec3(dir.x, max(dir.y, 0.0), dir.z), sunDir);
#ifdef OTHER
    return dir.y < 0.0 ? c * mix(0.80, 1.0, exp(dir.y * 6.0)) : c;
#else
    return dir.y < 0.0 ? c * mix(vec3(0.30, 0.37, 0.44), vec3(1.0), exp(dir.y * 5.0)) : c;                    // 从高处往下看，越往下越沉，像隔着空气看远处的大地，不是一片白
#endif
#endif
}

/** 光源颜色：太阳到地面还剩的光，加上夜里的月光。算在顶点着色器里。 */
const vec3 SUN_POWER = vec3(1.0, 0.95, 0.89) * 5.0;
#if MOON_COLOR == 1
const vec3 MOON_TINT = vec3(0.26, 0.42, 1.12);
#elif MOON_COLOR == 2
const vec3 MOON_TINT = vec3(0.70, 0.75, 0.86);
#elif MOON_COLOR == 3
const vec3 MOON_TINT = vec3(0.74, 0.44, 1.06);
#elif MOON_COLOR == 4
const vec3 MOON_TINT = vec3(1.25, 0.24, 0.17);
#else
const vec3 MOON_TINT = vec3(0.50, 0.64, 1.0);
#endif
const vec3 MOON_POWER = MOON_TINT * 0.46 * NIGHT_POWER;

/** 一层星星。把天空切成小格，少数格子里有一颗小球，天球从中间切过去就是一个圆点。scale 越大越密，size 是半径（弧度）。 */
vec3 starLayer(vec3 dir, float scale, float chance, float size) {
    vec3 p = dir * scale, cell = floor(p);
    float h = hash12(cell.xy + cell.z * 57.31), r = scale * size;
    if (h < 1.0 - chance * STAR_COUNT) return vec3(0.0);
    vec3 off = fract(p) - 0.5 - (vec3(fract(h * 5171.0), fract(h * 8819.0), fract(h * 3301.0)) - 0.5) * (1.0 - 2.0 * r);          // 整颗都在格子里面，不会被切掉一半
    float d2 = dot(off, off) / (r * r), big = fract(h * 7919.0);
#ifdef SQUARE_SKY
    vec3 box = abs(off) / r;
    d2 = max(box.x, max(box.y, box.z)) < 0.85 ? 0.12 : 2.0;                 // 方的星星
#endif
    if (d2 > 1.0) return vec3(0.0);
    float twinkle = 0.72 + 0.28 * STAR_TWINKLE * sin(frameTimeCounter * (1.5 + big * 3.5) + h * 900.0);
    vec3 tint = mix(vec3(1.0, 0.76, 0.56), vec3(0.62, 0.78, 1.0), fract(h * 3571.0));
    return mix(vec3(1.0), tint, 0.8 * STAR_COLORS) * sqr(1.0 - d2) * (0.25 + big * big * 1.4) * twinkle;
}
/** 满天的小星星，加上几十颗亮的。 */
vec3 stars(vec3 dir, float amount) {
    if (dir.y < 0.0 || STARS <= 0.0) return vec3(0.0);
    vec3 c = starLayer(dir, 170.0, 0.030, 0.0020) * 1.0 + starLayer(dir.yzx, 58.0, 0.022, 0.0036) * 2.0;
    return c * amount * STARS * smoothstep(0.0, 0.22, dir.y);
}

/** 银河：一条斜着的亮带，中间有弯弯曲曲的暗带，里面满是看不清的小星星。用立体噪声，转到哪里都没有接缝。 */
vec3 milkyWay(sampler3D noise, vec3 dir, float amount) {
    const vec3 AXIS = vec3(0.4472, 0.5963, 0.6667);
    float off = dot(dir, AXIS);
    if (MILKY_WAY <= 0.0 || abs(off) > 0.62) return vec3(0.0);
    float big = textureLod(noise, dir * 0.40 + 0.13, 0.0).r, mid = textureLod(noise, dir * 1.05 + 0.37, 0.0).r, fine = textureLod(noise, dir * 2.7 + 0.71, 0.0).r, tiny = textureLod(noise, dir * 6.1 + 0.2, 0.0).r;
    float bent = off + (big - 0.5) * 0.20 + (mid - 0.5) * 0.07, cloud = mid * 0.48 + fine * 0.32 + tiny * 0.20;
    float glow = exp(-sqr(bent * 3.3)) * (0.16 + 0.60 * big) + exp(-sqr(bent * 7.0)) * (0.10 + 1.15 * cloud);
    glow *= 1.0 - 0.80 * exp(-sqr((bent + (fine - 0.5) * 0.12) * 12.0)) * smoothstep(0.66, 0.36, cloud);                     // 暗带
    vec3 c = mix(vec3(0.36, 0.48, 1.0), vec3(1.0, 0.80, 0.72), saturate(exp(-sqr(bent * 6.0)) * (0.15 + 0.85 * mid)));
    vec3 dust = starLayer(dir.zxy, 330.0, 0.11, 0.0011) * exp(-sqr(bent * 4.0));
    return (c * glow * sqrt(glow) * 0.062 + dust * 0.30) * MILKY_WAY * amount * smoothstep(0.02, 0.30, dir.y);
}

/** 月亮周围的光晕。c 是和月亮夹角的余弦。调大的话外面再加宽宽的一圈，像隔着薄雾。 */
vec3 moonGlow(float c, float power, float narrow, vec3 moonLight) {
    const float M = MOON_SIZE * MOON_SIZE;
    float glow = MOON_GLOW * power * exp((c - 1.0) * narrow / M);
    if (MOON_GLOW > 1.0) glow += (MOON_GLOW - 1.0) * 0.130 * exp((c - 1.0) * 110.0 / M);
    return moonLight * glow;
}
/** 这个方向没被月亮挡住是 1，挡住了是 0。月亮没亮的那半边也挡着后面的东西。 */
float besideMoon(vec3 dir, vec3 sunDir) {
#ifdef SQUARE_SKY
    vec3 side = normalize(cross(sunDir, SKY_AXIS));
    return dot(dir, sunDir) < 0.0 && max(abs(dot(dir, side)), abs(dot(dir, cross(side, sunDir)))) < 0.052 * MOON_SIZE ? 0.0 : 1.0;
#else
    return step(dot(dir, -sunDir), 1.0 - 0.00045 * MOON_SIZE * MOON_SIZE);
#endif
}
/** 太阳的圆盘和月亮。月亮有圆缺。 */
vec3 sunAndMoon(vec3 dir, vec3 sunDir, vec3 sunLight, vec3 moonLight, int phase) {
    float c = dot(dir, sunDir);
    const float S = SUN_SIZE * SUN_SIZE, M = MOON_SIZE * MOON_SIZE;
    float away = (1.0 - c) / (0.00035 * S);                             // 离太阳中心多远的平方，1 是圆盘的边
    vec3 face = sunLight / max(sunLight.r, 1e-3) * 17.0 * saturate(sunLight.r * 2.0);                       // 圆盘的颜色：高的时候发白，快落山时金黄、橙红。不能再亮了：比旁边亮上几百倍的话，锐化那一步会在它外面勒出一圈黑边
#ifdef SQUARE_SKY
    // 方太阳、方月亮：各是八乘八个大像素，顺着它们在天上走的方向摆正
    vec3 side_ = normalize(cross(sunDir, SKY_AXIS)), up_ = cross(side_, sunDir);
    vec2 at = vec2(dot(dir, side_), dot(dir, up_));
    vec3 around_ = sunLight * 0.0010 / (1.0064 - min(c, 1.0)) * SUN_HALO * ART_HALO;
    if (c > 0.0) {
        vec2 q = abs(at) / (0.062 * SUN_SIZE);
        float far_ = max(q.x, q.y);
        return around_ + face * (far_ < 1.0 ? (far_ < 0.75 ? 1.0 : 0.72) : 0.0) + sunLight * 0.10 * exp(-(1.0 - c) * 200.0) * SUN_HALO * ART_HALO;
    }
    vec2 q = at / (0.052 * MOON_SIZE);
    if (max(abs(q.x), abs(q.y)) < 1.0) {
        q = (floor(q * 4.0) + 0.5) / 4.0;
        float turn = float(phase) * 0.785398, lit = step(0.12, dot(vec2(q.x, sqrt(max(1.0 - q.x * q.x, 0.0))), vec2(-sin(turn), cos(turn))));
        return around_ + moonLight * 26.0 * (lit * (0.70 + 0.30 * step(0.35, hash12(q * 7.0 + 3.0))) + 0.012);
    }
    return around_ + moonGlow(-c, 0.25, 700.0, moonLight);
#endif
    vec3 color = face * smoothstep(1.10, 0.92, away) * (0.55 + 0.45 * sqrt(saturate(1.0 - away))) + sunLight * (0.00080 / (1.0064 - min(c, 1.0)) + 0.16 * exp(-(1.0 - c) * 2300.0 / S) + 0.05 * exp(-(1.0 - c) * 260.0)) * SUN_HALO * ART_HALO;          // 边上比中间暗一些。光晕要比圆盘暗得多，不然全是白的，看不出圆盘在哪；圆盘外面那圈柔和的亮光，泛光还会再补一层
    if (c < 0.0085 * M * (MOON_GLOW > 1.0 ? 9.0 : 1.0) - 1.0) {         // 画到光晕淡得看不见为止，不然会有一道圆边
        vec3 side = normalize(cross(sunDir, SKY_AXIS)), up = cross(side, sunDir);
        vec2 p = vec2(dot(dir, side), dot(dir, up)) / (0.030 * MOON_SIZE);
        float r = dot(p, p);
        if (r < 1.0) {
            float turn = float(phase) * 0.785398;                       // 0 满月，4 新月
            vec3 n = vec3(p, sqrt(1.0 - r));
            float lit = saturate(dot(n, vec3(-sin(turn), 0.0, cos(turn))) * 3.0);
            float spots = 0.72 + 0.28 * smoothstep(0.25, 0.75, hash12(floor(p * 3.5) + 3.0));
#if MOON_FACE == 0
            color += moonLight * 26.0 * (lit * spots + 0.012);          // 选了“看得清坑”的，圆盘在 planet.glsl 里画
#endif
        }
        color += moonGlow(-c, 0.35, 900.0, moonLight);
    }
    return color;
}

/** 流星：隔一阵从天上划过去一颗，拖着越来越淡的尾巴。 */
vec3 shootingStars(vec3 dir) {
    vec3 sum = vec3(0.0);
    const float EVERY = SHOOTING_STARS >= 4 ? 2.6 : SHOOTING_STARS >= 2 ? 11.0 : 30.0;                 // 平均隔几秒一颗
    for (int i = 0; i < SHOOTING_STARS; i++) {
        float t = frameTimeCounter / EVERY + float(i) * 0.37, n = floor(t), f = (t - n) * EVERY / 0.9;
        if (f > 1.0) continue;
        float h = hash12(vec2(n, float(i) * 7.7 + 3.1)), k = hash12(vec2(n * 1.7 + 5.0, float(i) + 9.4)), a = h * 6.2831853, up = 0.40 + 0.45 * k;
        vec3 from = vec3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up)), way = normalize(cross(from, vec3(cos(k * 40.0), 0.3, sin(k * 40.0))));
        if (way.y > 0.0) way = -way;                                                                     // 总是往下掉
        vec3 axis = cross(from, way), head = normalize(from + way * f * 0.60);                           // 沿着一个大圆飞。axis 垂直于这个圆，偏离多少就是和它的点积
        if (dot(dir, head) < 0.8) continue;
        float along = -dot(dir, cross(axis, head)), side = abs(dot(dir, axis)), len = 0.02 + 0.26 * smoothstep(0.0, 0.35, f);
        if (along < -0.004 || along > len || side > 0.004) continue;
        float tail = 1.0 - max(along, 0.0) / len;
        sum += vec3(0.80, 0.92, 1.0) * (tail * tail * smoothstep(0.0024 * (0.35 + 0.65 * tail), 0.0, side) * 2.6 + 6.0 * smoothstep(0.004, 0.0, length(vec2(along, side)))) * sin(f * PI);
    }
    return sum;
}

/** 彗星：挂在西南边，两条尾巴都背着太阳。直的、细的、发蓝的是气体，宽的、弯的、发黄的是灰尘。 */
vec3 comet(vec3 dir, vec3 sunDir) {
    const vec3 HEAD = vec3(-0.6070, 0.4270, 0.6703);
    if (dot(dir, HEAD) < 0.86) return vec3(0.0);
#if COMET == 1
    if (hash12(vec2(day_now * 2.31 + 0.5, 19.7)) < 0.74) return vec3(0.0);                      // 大约四晚有一晚
#endif
    vec3 tail = normalize(-sunDir + HEAD * dot(sunDir, HEAD)), side = cross(HEAD, tail);
    float a = dot(dir, tail) / 1.7, s = dot(dir, side) / 1.7, d2 = a * a + s * s, on = smoothstep(-0.006, 0.012, a);            // 除以几就是放大几倍
    float bent = s - a * 0.27 - a * a * 1.7, wide = 0.005 + 0.17 * a, thin = 0.0022 + 0.030 * a, ray = 0.72 + 0.28 * sin(s / (0.004 + 0.05 * max(a, 0.0)) * 5.0 + 1.3);
    vec3 c = vec3(0.30, 0.58, 1.00) * exp(-max(a, 0.0) * 10.5) * exp(-sqr(s / max(thin, 1e-4))) * ray * 0.95 * on;
    c += vec3(1.00, 0.86, 0.62) * exp(-max(a, 0.0) * 9.0) * exp(-sqr(bent / max(wide, 1e-4))) * 0.0045 / max(wide, 0.005) * 1.70 * on;
    return c + vec3(0.72, 0.95, 0.90) * (1.6 * exp(-d2 * 160000.0) + 0.30 * exp(-d2 * 14000.0) + 0.05 * exp(-d2 * 1800.0));           // 头：一个亮点，外面一团淡淡的光
}

vec3 spectrum(float x) {                                                // 0 是紫，1 是红
    vec3 c = saturate(1.25 - abs(x * 4.2 - vec3(3.35, 2.10, 0.85)));
    return c * c * smoothstep(0.0, 0.12, x) * smoothstep(1.0, 0.88, x);
}
/** 彩虹在太阳的正对面，半径四十来度；外面还有一道淡的、颜色倒过来的。返回天空要乘上多少：天再亮颜色也不会被冲白。 */
vec3 rainbow(vec3 dir, vec3 sunDir) {
    float a = degrees(acos(clamp(dot(dir, -sunDir), -1.0, 1.0)));
    if (a < 34.0 || a > 55.0) return vec3(1.0);
    float x = (a - 39.6) / 3.4, y = (54.6 - a) / 4.6, low = smoothstep(-0.03, 0.14, dir.y);
    vec3 one = (spectrum(x) * 1.15 - 0.34) * smoothstep(0.0, 0.25, x) * smoothstep(1.0, 0.75, x), two = (spectrum(y) * 1.15 - 0.34) * smoothstep(0.0, 0.25, y) * smoothstep(1.0, 0.75, y);
    return 1.0 + (one * 0.85 + two * 0.26 + 0.07 * smoothstep(34.0, 39.6, a) * step(a, 40.4)) * low;          // 主虹里面的天空会亮一点
}
