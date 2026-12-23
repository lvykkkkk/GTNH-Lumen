// 云。一层厚 140 格的积云，形状全部来自立体噪声：大团决定哪里鼓起来，小疙瘩雕边。
// 平面的噪声只能拿来调“这一片云多还是云少”，拿来做形状会从上到下拉出竖条纹
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif
uniform sampler3D cloud_noise;          // 红是大团，绿是小疙瘩，都是越大越实

const float CLOUD_LOW = CLOUD_HEIGHT, CLOUD_HIGH = CLOUD_HEIGHT + CLOUD_THICKNESS * 1.6;         // 最高的云山能到平常的一倍半高
float cloudTop(float kind) { return mix(0.26, 1.5, kind * kind * 0.55 + kind * 0.45); }              // 这种云的顶有多高：平铺的薄，云山高

uniform int worldDay, worldTime;

// ---------- 风 ----------
/** 这张噪声到现在走了几圈。k 是一小时走几圈，取整数：frameTimeCounter 每小时归零一次，正好走完整圈，归零那一下才看不出来。 */
vec3 blown(vec3 k) { return fract(frameTimeCounter * (floor(k + 0.5) / 3600.0)); }
const vec3 GALE = vec3(1.0, 0.0, 1.0) * CLOUD_SPEED, GROW = vec3(0.0, 1.0, 0.0) * CLOUD_CHANGE;                // 横着吹，和竖着翻（云自己鼓起来、散开）
const vec2 CLOUD_WIND = vec2(28.0, 6.0) * 760.0 * CLOUD_SIZE * CLOUD_SPEED / 3600.0;                           // 云每秒走几格

// ---------- 今天是哪种天 ----------
struct Weather {
    float cover;            // 比平常多多少云
    float kind;             // 0 是平平的一片，0.5 是一朵一朵，1 是高高堆起来的云山
    float wisps;            // 高空一丝一丝的卷云
    float scales;           // 鱼鳞一样一小块一小块的高积云
    float veil;             // 蒙在整个天上的薄云，太阳周围会有一圈日晕
};
const int SKIES = 7;
Weather skyOf(int i) {
    if (i == 0) return Weather(-0.075, 0.28, 0.55, 0.00, 0.00);                 // 晴空小云
    if (i == 1) return Weather(0.000, 0.52, 0.30, 0.00, 0.00);                  // 棉花云
    if (i == 2) return Weather(0.020, 1.00, 0.15, 0.00, 0.00);                  // 高耸云山
    if (i == 3) return Weather(0.250, 0.05, 0.00, 0.00, 0.00);                  // 成片云海
    if (i == 4) return Weather(-0.110, 0.30, 0.10, 1.00, 0.00);                 // 鱼鳞天
    if (i == 5) return Weather(-0.150, 0.25, 1.25, 0.00, 0.10);                 // 丝状卷云
    return Weather(-0.095, 0.20, 0.35, 0.00, 1.00);                             // 薄云日晕
}
/** 第 n 段时间抽到哪一种。用整数算，各家显卡结果才一样。 */
int draw(int n) { uint h = uint(n) * 2654435769u; h ^= h >> 15; h *= 2246822519u; h ^= h >> 13; return int(h % uint(SKIES)); }
/** 每三分之一天换一种，最后那一小段慢慢过渡。按世界时间定，所以同一个服务器里大家看到的一样。 */
#ifdef WEATHER_GIVEN              // 整个画面都一样，在顶点里算一次传进来就够
flat in vec4 skyKind;
flat in float skyVeil;
Weather weatherNow() { return Weather(skyKind.x, skyKind.y, skyKind.z, skyKind.w, skyVeil); }
#else
Weather weatherNow() {
#if CLOUD_TYPE > 0
    return skyOf(CLOUD_TYPE - 1);
#else
    int n = worldDay * 3 + worldTime / 8000;
    float f = smoothstep(0.55, 1.0, float(worldTime % 8000) / 8000.0);
    Weather a = skyOf(draw(n)), b = skyOf(draw(n + 1));
    return Weather(mix(a.cover, b.cover, f), mix(a.kind, b.kind, f), mix(a.wisps, b.wisps, f), mix(a.scales, b.scales, f), mix(a.veil, b.veil, f));
#endif
}
#endif

/** 大团要多实才算云（这一片云少的时候要求高），和这一片是哪种云。 */
vec2 cloudNeed(vec2 xz, float wet, Weather w) {
    vec2 map = textureLod(cloud_noise, vec3(xz / (3300.0 * CLOUD_SIZE), 0.37).xzy + blown(vec3(6.0, 0.0, 1.0) * GALE + 3.0 * GROW), 0.0).rg;
    float kind = mix(saturate(w.kind + (map.g - 0.55) * 0.50), 0.62, wet);
    float roll = sin(dot(xz, vec2(0.93, 0.37)) / (24.0 * CLOUD_SIZE) + map.g * 16.0) * saturate(1.0 - kind * 2.4) * 0.080;              // 平铺的云排成一道一道的滚轴
    return vec2(mix(mix(0.80, 0.47, map.r) + roll - w.cover - (CLOUD_COVER > 1.0 ? 0.23 : 0.16) * (CLOUD_COVER - 1.0), 0.10, wet), kind);
}

/** 没修边的云有多实，小于 0 就是没有云。云底是平的、比上面宽：最下面两成照着同一层往下拉直，往上才一个个鼓起来；云顶被风吹得往前倾。 */
float cloudShape(vec3 p, vec2 need, float wet) {
    float h = (p.y - CLOUD_LOW) / CLOUD_THICKNESS, top = cloudTop(need.y);
    if (h < 0.0 || h > 1.6) return -1.0;
    p.xz += vec2(0.97, 0.23) * h * 46.0 * min(CLOUD_SPEED, 1.0);
    p.y = CLOUD_LOW + CLOUD_THICKNESS * mix(max(h, 0.22 * top), h, 0.35);
    vec3 drift = blown(vec3(28.0, 0.0, 6.0) * GALE - 10.0 * GROW);
    float n = textureLod(cloud_noise, p * vec3(1.0, mix(1.8, 1.15, need.y) * 140.0 / CLOUD_THICKNESS * CLOUD_SIZE, 1.0) / (760.0 * CLOUD_SIZE) + drift, 0.0).r, sheet = saturate(1.0 - need.y * 2.6);
    if (sheet > 0.0) n = mix(n, textureLod(cloud_noise, p.zyx * vec3(1.0, 1.4, 1.0) / (330.0 * CLOUD_SIZE) + blown(vec3(14.0, 0.0, 64.0) * GALE - 24.0 * GROW), 0.0).r, 0.55 * sheet);                // 平铺的云是一块块碎的
    float x = h / top;
    return n - need.x + (1.0 - sheet) * 0.075 * (1.0 - smoothstep(0.0, 0.62, x)) - x * x * mix(0.34, 0.6, wet) - smoothstep(0.07, 0.0, x) * 0.30;
}

/** 这一点的云有多浓。照着真的云来：身上是一个个鼓包，边上被扯成一丝一丝，还不停掉下碎片。
    鼓包和大团横着走得一样快（不一样的话，花纹会在云身上滑），只是往上翻得快一点，所以边缘一直在慢慢变。 */
float cloudDensity(vec3 p, vec2 need, float wet, bool fine) {
    float d = cloudShape(p, need, wet);
    if (d <= 0.0) return 0.0;
    float up = saturate((p.y - CLOUD_LOW) / (CLOUD_THICKNESS * cloudTop(need.y)));
    if (fine) {
        vec2 swirl = textureLod(cloud_noise, p / 208.0 + blown(vec3(102.0, 0.0, 22.0) * CLOUD_SIZE * GALE - 35.0 * GROW), 0.0).rg - 0.5;                  // 先把位置搅一搅，边才是扯开的，不是一粒粒的
        p += vec3(swirl.x, 0.4 * swirl.y, swirl.y) * 44.0;
        d += swirl.y * 0.24 * smoothstep(0.05, 0.35, up);                                             // 中等大小的鼓包，云山靠它才不像柱子
        float lump = textureLod(cloud_noise, p / 84.0 + blown(vec3(253.0, 0.0, 54.0) * CLOUD_SIZE * GALE - 112.0 * GROW), 0.0).g;
#if CLOUD_STEPS >= 16
        lump = lump * 0.58 + textureLod(cloud_noise, p.zxy / 30.0 + blown(vec3(152.0, 709.0, 0.0) * CLOUD_SIZE * CLOUD_SPEED - vec3(0.0, 0.0, 380.0) * CLOUD_CHANGE), 0.0).g * 0.42;
#endif
        d -= mix(lump, 0.92 - lump, smoothstep(0.02, 0.30, up)) * 0.36 * CLOUD_DETAIL * saturate(1.05 - d * 1.35);          // 底下扯成丝，上面鼓成包
    }
    d = saturate(d * mix(9.0, 28.0, up));
    return fine ? d * d * (1.7 - 0.7 * d) : d;                                  // 边上淡淡的一层，往里才实
}

/** 云在地上的影子，0 是完全挡住。 */
float cloudShadow(vec3 worldPos, vec3 lightDir, float wet) {
#ifdef CLOUD_SHADOWS
    if (lightDir.y < 0.06 || worldPos.y > CLOUD_LOW + 0.14 * CLOUD_THICKNESS) return 1.0;
    vec3 at = worldPos + lightDir / lightDir.y * (CLOUD_LOW + 0.14 * CLOUD_THICKNESS - worldPos.y);
    return 1.0 - min(0.72 * CLOUD_SHADOW_DARK, 0.95) * smoothstep(-0.02, 0.16, cloudShape(at, cloudNeed(at.xz, wet, weatherNow()), wet)) * smoothstep(0.06, 0.2, lightDir.y);
#else
    return 1.0;
#endif
}

/** 返回云的颜色和背后还能透过来多少光。start 是相机高度。 */
vec4 cloudMarch(vec3 eye, vec3 dir, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise, float wet) {
    Weather sky = weatherNow();
    float high = CLOUD_LOW + CLOUD_THICKNESS * min(cloudTop(mix(min(sky.kind + 0.24, 1.0), 0.62, wet)) * 1.04, 1.6);          // 只在有云的高度里走，步子才密
    float t0 = (CLOUD_LOW - eye.y) / dir.y, t1 = (high - eye.y) / dir.y;
    if (t0 > t1) { float t = t0; t0 = t1; t1 = t; }
    t0 = max(t0, 0.0);
    if (t1 <= 0.0 || t0 > 4200.0) return vec4(0.0, 0.0, 0.0, 1.0);
    t1 = min(t1, t0 + 660.0);
    float len = (t1 - t0) / float(CLOUD_STEPS);
    float mu = dot(dir, lightDir);
    // 光在云里会撞很多次。撞得越多，越不挑方向、越能钻到里面，这里算三档加起来
    vec3 phase = vec3(mix(phaseMie(mu, 0.75), phaseMie(mu, -0.2), 0.3) + 0.10 * phaseMie(mu, 0.92), mix(phaseMie(mu, 0.38), phaseMie(mu, -0.1), 0.3), 0.0796) * 12.566 * vec3(0.98, 0.62, 0.145);
    vec3 sum = vec3(0.0);
    float through = 1.0;
    for (int i = 0; i < CLOUD_STEPS; i++) {
        float t = t0 + (float(i) + noise) * len;
        vec3 p = eye + dir * t;
        vec2 need = cloudNeed(p.xz, wet, sky);
        float d = cloudDensity(p, need, wet, t < 3200.0) * smoothstep(20.0, 150.0, t);                 // 人在云层里时，贴脸的云淡掉
        if (d <= 0.0) continue;
        // 朝太阳那边还隔着多厚的云
        float block = d * 3.0 + cloudDensity(p + lightDir * 10.0, need, wet, CLOUD_STEPS >= 16 && t < 1100.0) * 13.0 + cloudDensity(p + lightDir * 38.0, need, wet, false) * 34.0 + cloudDensity(p + lightDir * 95.0, need, wet, false) * 58.0;
        float h = saturate((p.y - CLOUD_LOW) / CLOUD_THICKNESS);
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
    vec3 at = p + lightDir * max(CLOUD_LOW + 0.14 * CLOUD_THICKNESS - p.y, 0.0) / max(lightDir.y, 0.05);
    return smoothstep(0.14, -0.02, cloudShape(at, cloudNeed(at.xz, wet, weatherNow()), wet));
}

/** 高空的三种薄云，都不用一步步走，直接查图。返回 x 有多浓，y 朝着光的那面亮多少（1 是平均）。 */
vec2 highClouds(sampler2D feather, vec3 dir, vec3 lightDir, Weather w) {
    float low = smoothstep(0.02, 0.28, dir.y), thin = 0.0, shine = 1.0;
    vec2 p = dir.xz / (dir.y + 0.16) * 0.34;
    // 这一片有没有，跟着时间慢慢换地方
    vec2 where = textureLod(cloud_noise, vec3(p * 0.23, 0.0).xzy + blown(vec3(5.0, 0.0, 3.0) * GALE + 11.0 * GROW), 0.0).rg;
    if (w.wisps > 0.01) {                                                  // 卷云：一大一小两层叠着、方向错开，看不出重复
        vec2 a = p * vec2(1.75, 0.27), b = mat2(0.94, 0.34, -0.34, 0.94) * p * vec2(0.95, 0.62) + 0.37 + blown(vec3(13.0, 0.0, 9.0) * GALE).xz;
        float fibre = textureLod(feather, a + blown(vec3(9.0, 0.0, 4.0) * GALE).xz, 0.0).r * 0.52 + textureLod(feather, a * vec2(2.7, 2.1) + 0.13 + blown(vec3(24.0, 0.0, 8.0) * GALE + vec3(0.0, 0.0, 9.0) * CLOUD_CHANGE).xz, 0.0).r * 0.48;                                // 一根根拉得很长的细丝
        thin = max(fibre * 1.25, 0.55 * textureLod(feather, b, 0.0).r) * smoothstep(0.30, 0.72, where.r + 0.18 * w.wisps) * min(w.wisps, 1.3);
    }
    if (w.scales > 0.01) {                                                 // 高积云：一小块一小块排成片，有明暗
        vec3 q = vec3(dir.xz / (dir.y + 0.10) * vec2(1.80, 2.60), 0.0).xzy + blown(vec3(38.0, 0.0, 14.0) * GALE + 62.0 * GROW);
        float band = sin(dot(p, vec2(9.0, 21.0)) + where.r * 11.0), gate = mix(0.70, 0.26, smoothstep(0.18, 0.72, where.g)) - 0.07 * band - 0.05 * w.scales, d = textureLod(cloud_noise, q, 0.0).g, lit = textureLod(cloud_noise, q + vec3(lightDir.x, 0.0, lightDir.z) * 0.030, 0.0).g;
        float flock = smoothstep(gate, gate + 0.30, d) * min(w.scales, 1.0) * smoothstep(0.05, 0.25, dir.y);
        shine = mix(1.0, clamp(1.0 + (d - lit) * 3.4, 0.55, 1.7), flock);
        thin = max(thin, flock * 1.25);
    }
    if (w.veil > 0.01) thin = max(thin, w.veil * (0.20 + 0.42 * where.r + 0.26 * textureLod(feather, p * 0.5 + 0.21 + blown(vec3(6.0, 0.0, 5.0) * GALE).xz, 0.0).r));              // 薄幕：有浓有淡，带一点丝
    return vec2(thin * HIGH_CLOUDS * low, shine * (1.0 + 0.55 * w.veil));
}

/** 太阳贴着地平线的那一阵，高处的云还晒得到太阳，从下面被染成橙红。 */
vec3 duskGlow(vec3 dir, vec3 sunDir) { return vec3(1.00, 0.40, 0.23) * 0.62 * smoothstep(-0.16, -0.01, sunDir.y) * smoothstep(0.17, 0.02, sunDir.y) * (0.22 + 0.78 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * DUSK; }

/** 日晕：薄云里的冰晶把光折成一圈，离太阳 22 度，里圈锐利偏红，外圈柔和发白。 */
vec3 iceHalo(vec3 dir, vec3 lightDir, Weather w) {
    float a = degrees(acos(clamp(dot(dir, lightDir), -1.0, 1.0)));
    vec3 ring = smoothstep(vec3(21.2, 21.5, 21.8), vec3(22.2, 22.5, 22.8), vec3(a)) * exp(-max(vec3(a) - vec3(22.2, 22.5, 22.8), 0.0) * 0.30);
    return ring * w.veil * smoothstep(0.02, 0.2, dir.y);
}
