// 大气散射：瑞利（蓝天）、米氏（太阳周围的光晕）、臭氧（黄昏的紫蓝色）。
// 只在 prepare 里逐像素算一次，存进 colortex6 这张小图，其他地方都是查图。单位是千米。

const float GROUND = 6360.0;
const vec3 RAYLEIGH = vec3(5.8e-3, 13.56e-3, 33.1e-3);
const float MIE = 4.0e-3 * AIR_TURBID;
const vec3 OZONE = vec3(0.65e-3, 1.88e-3, 0.085e-3) * BLUE_HOUR;
const float H_RAY = 8.0, H_MIE = 1.2;

/** 从高度 h 往天顶角余弦 c 的方向看出去，一共穿过多少空气（单位：一个标高）。Schüler 的近似公式。 */
float chapman(float radius, float h, float c) {
    float X = radius + h, r = sqrt(X);
    if (c >= 0.0) return r / (r * c + 1.0) * exp(-h);
    float x0 = sqrt(max(1.0 - c * c, 0.0)) * X;
    if (radius - x0 > 60.0) return 1e9;                                       // 光线穿过地球，一点也不剩
    return 2.0 * sqrt(x0) * exp(radius - x0) - r / (1.0 - r * c) * exp(-h);
}

/** 光从太阳到高度 h 处还剩多少。 */
vec3 sunThrough(float h, float c) {
    float ray = chapman(GROUND / H_RAY, h / H_RAY, c) * H_RAY, mie = chapman(GROUND / H_MIE, h / H_MIE, c) * H_MIE;
    float ozone = 15.0 / sqrt(c * c + 0.0065);
    return exp(-min(RAYLEIGH * ray + MIE * 1.11 * mie + OZONE * ozone, vec3(40.0)));
}

float phaseMie(float c, float g) { float k = 1.0 + g * g - 2.0 * g * c; return 0.0796 * (1.0 - g * g) / (k * sqrt(k)); }
float phaseRay(float c) { return 0.0597 * (1.0 + c * c); }
/** 光柱里的灰尘主要把光往前散：朝着太阳看最亮，背着太阳几乎看不见。 */
float dustPhase(float mu) { return 0.026 + 0.045 * SHAFT_WIDE + 0.40 * phaseMie(mu, 0.55) + 0.085 * phaseMie(mu, 0.84); }

/** 沿 dir 看出去的天空亮度，光源在 light 方向，强度是 1。 */
vec3 scatter(vec3 dir, vec3 light, int steps) {
    const float h0 = 0.4;
    float r0 = GROUND + h0;
    float b = r0 * dir.y, reach = -b + sqrt(b * b - r0 * r0 + sqr(GROUND + 80.0));
    float cosTheta = dot(dir, light);
    float ray = phaseRay(cosTheta), mie = phaseMie(cosTheta, 0.76);
    vec3 sum = vec3(0.0), through = vec3(1.0);
    float before = 0.0;
    for (int i = 1; i <= steps; i++) {
        float t = reach * sqr(float(i) / float(steps)), len = t - before;
        vec3 p = vec3(0.0, r0, 0.0) + dir * (before + len * 0.5);
        before = t;
        float r = length(p), h = max(r - GROUND, 0.0);
        float dRay = exp(-h / H_RAY), dMie = exp(-h / H_MIE), dOzone = max(0.0, 1.0 - abs(h - 25.0) / 15.0);
        vec3 lose = exp(-(RAYLEIGH * dRay + MIE * 1.11 * dMie + OZONE * dOzone) * len);
        vec3 lit = sunThrough(h, dot(p, light) / r);
        vec3 one = RAYLEIGH * dRay * ray + MIE * dMie * mie;
        vec3 many = (RAYLEIGH * dRay + MIE * dMie) * 0.0796;            // 在空气里弹了好几次的光，近似成四面八方都有
        vec3 src = lit * one + many * (lit * 0.45 + 0.06 * sunThrough(h + 12.0, dot(p, light) / r + 0.06));
        sum += through * src * len;
        through *= lose;
    }
    return sum;
}
