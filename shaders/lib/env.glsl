// 顶点着色器里算好这一帧的光源颜色，片元里直接用
#include "/lib/weather.glsl"
Rain rain;                              // 现在的天气，frameLight 里填好
uniform vec3 sunPosition, shadowLightPosition;
uniform ivec2 eyeBrightnessSmooth;
uniform int moonPhase;
#ifdef OTHER
uniform vec3 skyColor, fogColor;
uniform bool hasSkylight;

/** 有多少大气，0 是真空。模组给的天色、雾色亮，就是有大气；有的模组夜里会给出负数。 */
float atmosphere() { return saturate(max(luma(max(skyColor, 0.0)), luma(max(fogColor, 0.0))) * 5.0); }
#endif

/** 阳光偏暖（正）还是偏冷（负）。 */
vec3 warmth(float w) { return max(w > 0.0 ? mix(vec3(1.0), vec3(1.13, 0.97, 0.72), w) : mix(vec3(1.0), vec3(0.89, 1.00, 1.17), -w), vec3(0.05)); }

/** 下雨下雪时，太阳被云挡掉多少。小雨、下雪、沙漠的云薄一些。 */
float sunLost(Rain r) { return r.gather * underRain() * mix(mix(mix(0.72, 0.92, smoothstep(0.0, 0.8, r.size)), 0.97, r.storm), 0.74, max(r.snow, r.dry)); }

/** 大雨前后天很黑，地面要比真的亮一些，不然玩的时候看不清路。只给地面和水面用，云还是那么黑。 */
float groundLift(Rain r) { return 1.0 + 0.80 * r.gather * smoothstep(0.2, 1.0, r.size) * (1.0 - max(r.snow, r.dry)); }

void frameLight(sampler2D lut, out vec3 sunDir, out vec3 lightDir, out vec3 lightColor, out vec3 skyLight, out vec3 bounce, out vec3 sunShine, out vec3 moonShine) {
    rain = rainNow();
    sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    lightDir = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
#if defined NETHER
    sunShine = moonShine = lightColor = vec3(0.0);
#elif defined END
    sunShine = vec3(0.0);
    moonShine = vec3(0.0);
    lightColor = vec3(0.86, 0.70, 1.0) * 1.15 * END_BRIGHTNESS;
#else
    float moonFull = 0.55 + 0.45 * abs(1.0 - float(moonPhase) / 4.0);
    sunShine = SUN_POWER * SUN_BRIGHTNESS * warmth(SUN_WARMTH + LOOK_SUN) * sunThrough(0.2, sunDir.y) * smoothstep(-0.05, 0.04, sunDir.y);
    moonShine = MOON_POWER * (0.8 + 0.4 * screenBrightness) * moonFull * sunThrough(0.2, -sunDir.y) * smoothstep(-0.05, 0.10, -sunDir.y);
    lightColor = dot(lightDir, sunDir) > 0.0 ? sunShine : moonShine;
    lightColor *= smoothstep(0.02, 0.10, lightDir.y) * (1.0 - sunLost(rain));
#ifdef OTHER
    float air = atmosphere();                                          // 没有大气的星球，太阳到地平线也不会变红
    float sunny = mix(1.0, mix(0.16, 1.0, pow(texelFetch(lut, ivec2(95, 0), 0).r, 0.7)), SPACE_FAR_SUN);              // 离太阳远的星球，白天也昏暗，但总比夜里亮
    vec3 bare = dot(lightDir, sunDir) > 0.0 ? SUN_POWER * 0.60 : MOON_POWER * 0.55;
    lightColor = mix(bare * smoothstep(0.0, 0.05, lightDir.y), mix(vec3(luma(lightColor)), lightColor, 0.40), air) * (hasSkylight ? 1.0 : 0.0) * SPACE_BRIGHTNESS * (dot(lightDir, sunDir) > 0.0 ? sunny : 1.0);     // 地面本来就有颜色的星球，阳光别再染一遍
#ifdef TWILIGHT
    lightColor = vec3(0.76, 0.88, 0.80) * 1.60 * TWILIGHT_BRIGHTNESS;                       // 暮色森林一直是黄昏，没有太阳，只有一层清冷的微光
#endif
#endif
#endif
    // 天光：看几个方向取平均
    vec3 up = textureLod(lut, skyUv(vec3(0.0, 1.0, 0.0), sunDir), 0.0).rgb;
    vec3 a = textureLod(lut, vec2(0.12, 0.62), 0.0).rgb, b = textureLod(lut, vec2(0.88, 0.62), 0.0).rgb;
    skyLight = (up * 1.2 + a + b * 0.9) * 0.80;
#ifdef OTHER
    skyLight = mix(skyLight, vec3(luma(skyLight)), 0.86) * 1.45;
#else
    skyLight = mix(skyLight, vec3(luma(skyLight)), 0.74);                                              // 天光只留一点点蓝，不然灰色的机器外壳会发蓝
#endif
#ifdef OTHER
    skyLight = max(skyLight * mix(0.5, 1.0, sunny), vec3(0.93, 0.98, 1.12) * mix(0.090, 0.105 * mix(0.6, 1.0, sunny), smoothstep(-0.05, 0.10, sunDir.y)) * SPACE_SHADE);              // 太空里影子和夜里也得看得见路
#endif
#ifdef TWILIGHT
    skyLight = (skyLight * 0.7 + vec3(0.390, 0.490, 0.430)) * TWILIGHT_BRIGHTNESS;
#endif
#ifdef NETHER
    skyLight = (skyLight * 0.4 + max(mix(vec3(0.212), vec3(0.250, 0.205, 0.190), NETHER_RED), 0.0)) * NETHER_BRIGHTNESS;                       // 下界没有太阳，到处是岩浆映出来的暗红光
#endif
#if !defined OTHER && !defined NETHER && !defined END
    skyLight *= 1.0 - 0.06 * smoothstep(0.05, 0.40, sunDir.y) * (1.0 - rain.gather);               // 大晴天影子沉一点，明暗才分明
#endif
#if defined OTHER && !defined TWILIGHT
    skyLight *= SPACE_BRIGHTNESS;
#elif defined END
    skyLight *= END_BRIGHTNESS;
#endif
    skyLight *= SHADE_BRIGHTNESS;
    bounce = skyLight * 0.42 + lightColor * 0.075 * saturate(lightDir.y);
}
