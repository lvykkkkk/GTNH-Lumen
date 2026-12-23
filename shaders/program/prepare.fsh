// 把整片天空烘进一张 96×64 的小图
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
in vec2 uv;
flat in vec3 sunDir;
uniform vec3 fogColor, skyColor;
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
#elif defined END
    color = mix(vec3(0.085, 0.050, 0.150), vec3(0.018, 0.012, 0.045), sqrt(y));
#elif defined OTHER
    color = mix(toLinear(fogColor), toLinear(skyColor), smoothstep(0.0, 0.30, y)) * 1.25;                // 照着模组给的颜色来，画面压亮部时会显得更艳，先收一点
    color = mix(vec3(luma(color)), color, 0.80);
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
    color = max(day, vec3(0.0)) + night + vec3(0.0100, 0.0140, 0.0310) * (0.7 + 0.5 * (1.0 - y)) * NIGHT_BRIGHTNESS;
#endif
    float grey = luma(color);
    color = mix(color, vec3(0.86, 0.95, 1.08) * grey * mix(0.40, 0.80, smoothstep(0.0, 0.6, y)), rainStrength * 0.92);                       // 阴天的地平线也是灰的，不能亮成一条
}
