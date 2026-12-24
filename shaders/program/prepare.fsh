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
#if !defined NETHER && !defined END && !defined OTHER
/** 没有云的天。y 是仰角的正弦，c 是和太阳水平夹角的余弦。 */
vec3 clearSky(vec3 dir, float y, float c) {
    vec3 day = scatter(dir, sunDir, 16) * SUN_POWER * 5.4;
    float low = smoothstep(0.32, 0.02, sunDir.y) * smoothstep(-0.14, -0.02, sunDir.y) * DUSK;                // 太阳贴着地平线的时候
    day = max(mix(vec3(luma(day)), day, 1.18 - 0.13 * min(low, 1.0) + 0.10 * clamp(low - 1.0, 0.0, 2.0)), vec3(0.0));
    vec3 belt = mix(vec3(1.00, 0.80, 0.98), vec3(1.05, 0.79, 0.82), smoothstep(0.0, 1.0, c * 0.5 + 0.5)) * 0.93;                            // 贴着地平线：朝太阳那边是橙的，另一边是粉的
    day *= pow(mix(belt, vec3(0.98, 0.95, 1.13), smoothstep(0.02, 0.55, y)), vec3(low));                                    // 往上偏蓝
    day *= mix(vec3(1.0), pow(vec3(0.72, 0.74, 0.93), vec3(SKY_DEPTH * LOOK_SKY)), smoothstep(0.02, 0.55, y) * smoothstep(0.05, 0.35, sunDir.y));       // 大白天头顶的蓝深一点、不发青
    float dusk = smoothstep(0.06, -0.05, sunDir.y) * smoothstep(-0.30, -0.06, sunDir.y) * DUSK;               // 太阳刚落下去那一阵
    day = day * (1.0 + 1.3 * dusk) + vec3(0.024, 0.028, 0.062) * dusk * (0.45 + 0.55 * y);
    vec3 night = scatter(dir, -sunDir, 8) * MOON_POWER * 5.0 * smoothstep(-0.12, 0.10, -sunDir.y);
    return max(day, vec3(0.0)) + night + vec3(0.0100, 0.0140, 0.0310) * (0.7 + 0.5 * (1.0 - y)) * NIGHT_POWER;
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
    color = clearSky(dir, y, c);
#endif
    // 阴天、下雨、下雪：整片天和远处的雾一起变灰。不然远处的树淡成亮蓝色，和背后的云对不上
    Rain r = rainNow();
    float grey = luma(color), grim = r.gather * mix(0.96, 0.99, r.size), dim = mix(0.40, 0.80, smoothstep(0.0, 0.6, y));                              // 地平线也是灰的，不能亮成一条白墙
    vec3 tone = vec3(0.86, 0.95, 1.08);
#ifdef OTHER
    dim = mix(1.00, 1.25, smoothstep(0.0, 0.6, y));                                         // 别的世界，模组给的天色已经为下雨压暗过了，这里只变灰，不然黑得什么都看不见
#elif !defined NETHER && !defined END
    float ours = smoothstep(0.0, 0.7, r.gather);
    if (grim > 0.01) {                                                                     // 云厚了就看不出太阳在哪边，整圈天边差不多亮，头顶还比天边亮一点
        const float MID = 0.38;
        vec2 side = vec2(-a.y, a.x) * sqrt(1.0 - MID * MID);
        float even = luma(clearSky(vec3(side.x, MID, side.y), MID, 0.0)), up = smoothstep(0.0, 0.6, y);
        grey = mix(grey, even * mix(mix(0.92, 0.88, up), 1.0, r.snow), 0.88 * ours * (1.0 - 0.30 * r.dry));
        dim = mix(dim, mix(mix(mix(0.46, 0.32, r.size), 0.62, r.snow), 0.76, up), 0.88 * ours);
    }
    // 小雨浅灰，越大越暗，打雷时发青，下雪时上下一片白，沙漠里带一点土黄
    vec3 mine = mix(mix(mix(vec3(0.92, 0.98, 1.03), mix(vec3(0.84, 0.96, 1.12), vec3(0.89, 0.97, 1.05), smoothstep(0.0, 0.3, y)), r.size), vec3(0.86, 0.98, 1.02), r.storm), mix(vec3(0.97, 0.99, 1.03), vec3(1.05, 0.99, 0.90), r.dry), max(r.snow, r.dry));
    float power = mix(mix(mix(1.35, 0.94, smoothstep(0.0, 0.9, r.size)), 0.78, r.storm), mix(mix(1.62, 1.30, r.size), 1.40, r.dry), max(r.snow, r.dry));
    tone = mix(tone, mine, ours);
    dim = mix(dim, 0.68, 0.8 * r.snow * ours) * mix(1.0, power, ours);
    dim = mix(dim, 1.10 * mix(1.0, clamp(power * 1.5, 1.35, 1.7), ours), smoothstep(0.02, -0.12, sunDir.y));                              // 夜里只变灰，不再压暗，不然伸手不见五指
#ifdef CLOUDS
    Weather w = weatherNow();
    grim = max(grim * (1.0 - smoothstep(CLOUD_LOW, CLOUD_LOW + 0.7 * THICK, eyeHigh(w))), gloomy(w) * mix(0.86, 0.30, smoothstep(0.30, 0.05, sunDir.y) * smoothstep(-0.20, -0.05, sunDir.y)));
#endif
#endif
    color = mix(color, tone * grey * dim, grim);
}
