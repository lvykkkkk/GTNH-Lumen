// 云。一层厚 140 格的积云，形状全部来自立体噪声：大团决定哪里鼓起来，小疙瘩雕边。
// 平面的噪声只能拿来调“这一片云多还是云少”，拿来做形状会从上到下拉出竖条纹
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif
uniform sampler3D cloud_noise;          // 红是大团，绿是小疙瘩，都是越大越实

const float CLOUD_LOW = CLOUD_HEIGHT, CLOUD_HIGH = CLOUD_HEIGHT + CLOUD_THICKNESS;

vec2 cloudDrift() { return vec2(frameTimeCounter * 1.6, frameTimeCounter * 0.4) * CLOUD_SPEED; }

/** 大团要多实才算云。这一片云少的时候要求高。 */
float cloudNeed(vec2 xz, float wet) {
    float many = textureLod(cloud_noise, vec3((xz + cloudDrift()) / (3300.0 * CLOUD_SIZE), 0.37).xzy, 0.0).r;
    return mix(mix(0.80, 0.47, many) - (CLOUD_COVER > 1.0 ? 0.23 : 0.16) * (CLOUD_COVER - 1.0), 0.10, wet);
}

/** 没修边的云有多实，小于 0 就是没有云。底平顶圆。 */
float cloudShape(vec3 p, float need, float wet) {
    float h = (p.y - CLOUD_LOW) / (CLOUD_HIGH - CLOUD_LOW);
    if (h < 0.0 || h > 1.0) return -1.0;
    vec3 q = p + vec3(cloudDrift() * 1.25, 0.0).xzy;
    return textureLod(cloud_noise, q * vec3(1.0, 1.35 * 140.0 / CLOUD_THICKNESS * CLOUD_SIZE, 1.0) / (760.0 * CLOUD_SIZE), 0.0).r - need - h * h * mix(0.34, 0.6, wet) - smoothstep(0.10, 0.0, h) * 0.30;
}

/** 这一点的云有多浓。 */
float cloudDensity(vec3 p, float need, float wet, bool fine) {
    float d = cloudShape(p, need, wet);
    if (d <= 0.0) return 0.0;
    if (fine) d -= (0.80 - textureLod(cloud_noise, (p + vec3(cloudDrift() * 1.5, 0.0).xzy) / 104.0, 0.0).g) * 0.27 * CLOUD_DETAIL * saturate(1.0 - d * 1.8);
    return saturate(d * 20.0);
}

/** 云在地上的影子，0 是完全挡住。 */
float cloudShadow(vec3 worldPos, vec3 lightDir, float wet) {
#ifdef CLOUD_SHADOWS
    if (lightDir.y < 0.06) return 1.0;
    vec3 at = worldPos + lightDir / lightDir.y * (CLOUD_LOW + 30.0 - worldPos.y);
    return 1.0 - min(0.72 * CLOUD_SHADOW_DARK, 0.95) * smoothstep(-0.02, 0.16, cloudShape(at, cloudNeed(at.xz, wet), wet)) * smoothstep(0.06, 0.2, lightDir.y);
#else
    return 1.0;
#endif
}

/** 返回云的颜色和背后还能透过来多少光。start 是相机高度。 */
vec4 cloudMarch(vec3 eye, vec3 dir, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise, float wet) {
    float t0 = (CLOUD_LOW - eye.y) / dir.y, t1 = (CLOUD_HIGH - eye.y) / dir.y;
    if (t0 > t1) { float t = t0; t0 = t1; t1 = t; }
    t0 = max(t0, 0.0);
    if (t1 <= 0.0 || t0 > 4200.0) return vec4(0.0, 0.0, 0.0, 1.0);
    t1 = min(t1, t0 + 660.0);
    float len = (t1 - t0) / float(CLOUD_STEPS);
    float mu = dot(dir, lightDir);
    // 光在云里会撞很多次。撞得越多，越不挑方向、越能钻到里面，这里算三档加起来
    vec3 phase = vec3(mix(phaseMie(mu, 0.75), phaseMie(mu, -0.2), 0.3), mix(phaseMie(mu, 0.38), phaseMie(mu, -0.1), 0.3), 0.0796) * 12.566 * vec3(0.90, 0.60, 0.20);
    vec3 sum = vec3(0.0);
    float through = 1.0;
    for (int i = 0; i < CLOUD_STEPS; i++) {
        float t = t0 + (float(i) + noise) * len;
        vec3 p = eye + dir * t;
        float need = cloudNeed(p.xz, wet);
        float d = cloudDensity(p, need, wet, t < 1800.0) * smoothstep(20.0, 150.0, t);                 // 人在云层里时，贴脸的云淡掉
        if (d <= 0.0) continue;
        // 朝太阳那边还隔着多厚的云
        float block = d * 3.0 + cloudDensity(p + lightDir * 11.0, need, wet, false) * 13.0 + cloudDensity(p + lightDir * 38.0, need, wet, false) * 34.0 + cloudDensity(p + lightDir * 95.0, need, wet, false) * 58.0;
        float h = saturate((p.y - CLOUD_LOW) / (CLOUD_HIGH - CLOUD_LOW));
        vec3 beer = exp(-block * CLOUD_SHADE * vec3(0.115, 0.045, 0.014));
        vec3 lit = light * dot(beer, phase) * (1.0 - 0.35 * exp(-d * 5.0)) + mix(ambientLow, ambientTop, sqrt(h));
        float step = exp(-d * len * 0.085 * CLOUD_DENSITY * CLOUD_DENSITY);
        sum += lit * through * (1.0 - step);
        through *= step;
        if (through < 0.03) { through = 0.0; break; }
    }
    float fade = exp(-sqr(t0 / 2900.0));                               // 远处的云融进天空
    return vec4(sum * fade * CLOUD_BRIGHTNESS, mix(1.0, through, fade));
}

/** 从这个地方朝太阳看过去，有没有云挡着，1 是没有。 */
float cloudGap(vec3 p, vec3 lightDir, float wet) {
    if (p.y > CLOUD_HIGH) return 1.0;
    vec3 at = p + lightDir * max(CLOUD_LOW + 30.0 - p.y, 0.0) / max(lightDir.y, 0.05);
    return smoothstep(0.14, -0.02, cloudShape(at, cloudNeed(at.xz, wet), wet));
}

/** 很高很薄的卷云，返回有多浓。丝大致南北走向，和太阳走的路线横着交叉：要是顺着太阳的方向，远看会朝太阳汇聚，像画上去的光束。 */
float highClouds(sampler2D feather, vec3 dir) {
    vec2 p = dir.xz / (dir.y + 0.16) * 0.34 + frameTimeCounter * vec2(0.0005, 0.0009);
    return HIGH_CLOUDS * textureLod(feather, p, 0.0).r * smoothstep(0.02, 0.28, dir.y);
}
