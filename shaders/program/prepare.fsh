// 把整片天空烘进一张 96×64 的小图
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
in vec2 uv;
flat in vec3 sunDir;
uniform vec3 fogColor, skyColor;
#ifdef OTHER
uniform sampler2D vanilla_light;        // 原版的光照图：横着是灯光，竖着是天光

/** 这个世界的太阳有多亮，1 和主世界一样。离太阳远的星球，模组会把白天调暗，从原版的光照图里看得出来。 */
float sunLevel(float y) {
    // 原版先算出天光有多亮，再按游戏设置里的“亮度”提亮。这里一步步夹逼着倒推回去
    float seen = (texelFetch(vanilla_light, ivec2(0, 15), 0).b - 0.03) / 0.96, lo = 0.0, hi = 1.0;
    for (int i = 0; i < 12; i++) {
        float x = (lo + hi) * 0.5, r = 1.0 - x;
        if (mix(x, 1.0 - r * r * r * r, screenBrightness) < seen) lo = x;
        else hi = x;
    }
    float now = ((lo - 0.03) / 0.96 - 0.05) / 0.95, usual = saturate(y * 2.0 + 0.2) * 0.8 + 0.2;            // 这个时候主世界该有多亮
    return usual > 0.3 ? saturate((now - 0.2) / (usual - 0.2)) : 1.0;
}
#endif
/* RENDERTARGETS: 6 */
layout(location = 0) out vec3 color;
void main() {
    vec2 p = saturate((uv * SKY_SIZE - 0.5) / (SKY_SIZE - 1.0));
    float y = p.y * p.y, c = 1.0 - 2.0 * p.x * p.x;                     // 仰角的正弦、和太阳水平夹角的余弦
    vec2 a = normalize(sunDir.xz + vec2(1e-5, 0.0));
    vec2 flatDir = a * c + vec2(-a.y, a.x) * sqrt(max(1.0 - c * c, 0.0));
    vec3 dir = vec3(flatDir * sqrt(1.0 - y * y), y);
    dir = vec3(dir.x, dir.z, dir.y);
#if defined NETHER
    color = (toLinear(fogColor) * 0.85 + vec3(0.060, 0.022, 0.015)) * mix(1.0, NETHER_BRIGHTNESS, 0.45);
    color = max(mix(vec3(luma(color)), color, mix(1.0, NETHER_RED, 0.8)), 0.0);
#elif defined END
    color = mix(vec3(0.085, 0.050, 0.150), vec3(0.018, 0.012, 0.045), sqrt(y));
#elif defined OTHER
    // 照着模组给的颜色来。原版的天空是头顶 16 格高的一块大平板，越远雾越重：贴着地平线全是雾色，头顶也还剩一点。有的模组夜里会给出负数
    color = toLinear(mix(max(skyColor, 0.0), max(fogColor, 0.0), 1.0 - exp(-0.20 / max(y, 1e-3))));            // 原版是直接混屏幕上的颜色，不换算成亮度
    float seen = luma(color);
    color = max(mix(vec3(seen), color, mix(1.12, 0.90, smoothstep(0.0, 0.25, seen))), 0.0) * (1.25 + 0.9 * exp(-seen * 14.0));             // 亮的颜色在画面里会显得更艳，先收一点；暗的会压得更暗、更灰，先提一点
    if (gl_FragCoord.x > 95.0) { color = vec3(sunLevel(sunDir.y)); return; }                          // 这种世界的天空四面一样，最右边一列空着，借来放太阳有多亮
#else
    vec3 day = scatter(dir, sunDir, 16) * SUN_POWER * 5.4;
    float low = smoothstep(0.32, 0.02, sunDir.y) * smoothstep(-0.14, -0.02, sunDir.y) * DUSK;                // 太阳贴着地平线的时候
    day = max(mix(vec3(luma(day)), day, 1.18 - 0.13 * min(low, 1.0) + 0.10 * clamp(low - 1.0, 0.0, 2.0)), vec3(0.0));
    vec3 belt = mix(vec3(1.00, 0.80, 0.98), vec3(1.05, 0.79, 0.82), smoothstep(0.0, 1.0, c * 0.5 + 0.5)) * 0.93;                            // 贴着地平线：朝太阳那边是橙的，另一边是粉的
    day *= pow(mix(belt, vec3(0.98, 0.95, 1.13), smoothstep(0.02, 0.55, y)), vec3(low));                                    // 往上偏蓝
    day *= mix(vec3(1.0), pow(vec3(0.72, 0.74, 0.93), vec3(SKY_DEPTH * LOOK_SKY)), smoothstep(0.02, 0.55, y) * smoothstep(0.05, 0.35, sunDir.y));       // 大白天头顶的蓝深一点、不发青
    float dusk = smoothstep(0.06, -0.05, sunDir.y) * smoothstep(-0.30, -0.06, sunDir.y) * DUSK;               // 太阳刚落下去那一阵
    day = day * (1.0 + 1.3 * dusk) + vec3(0.024, 0.028, 0.062) * dusk * (0.45 + 0.55 * y);
    vec3 night = scatter(dir, -sunDir, 8) * MOON_POWER * 5.0 * smoothstep(-0.12, 0.10, -sunDir.y);
    color = max(day, vec3(0.0)) + night + vec3(0.0100, 0.0140, 0.0310) * (0.7 + 0.5 * (1.0 - y)) * NIGHT_POWER;
#endif
    float grey = luma(color), grim = rainStrength * 0.92;
#ifdef CLOUDS
    grim = max(grim, gloomy(weatherNow()) * mix(0.86, 0.30, smoothstep(0.30, 0.05, sunDir.y) * smoothstep(-0.20, -0.05, sunDir.y)));                              // 整个天都是厚云：远处的雾也得是灰的，不然远处的树淡成亮蓝色，和背后的云对不上
#endif
    float dim = mix(0.40, 0.80, smoothstep(0.0, 0.6, y));                                 // 阴天的地平线也是灰的，不能亮成一条
#if !defined NETHER && !defined END && !defined OTHER
    dim = mix(dim, 1.10, smoothstep(0.02, -0.12, sunDir.y));                              // 夜里只变灰，不再压暗，不然伸手不见五指
#endif
    color = mix(color, vec3(0.86, 0.95, 1.08) * grey * dim, grim);
}
