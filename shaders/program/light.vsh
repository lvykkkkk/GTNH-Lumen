#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/voxel.glsl"
#include "/lib/clouds.glsl"
#include "/lib/flash.glsl"
#include "/lib/fog.glsl"
#include "/lib/ridge.glsl"
#include "/lib/season.glsl"
flat out vec2 foggy;                 // 空气有多浑、薄雾有多浓，见 fog.glsl
flat out float cloudHere;            // 头顶的云影有多重，给手里的东西用
uniform sampler2D colortex6;
flat out vec4 skyA, skyB, skyC, skyD;      // 今天是哪种天，给云用
flat out vec4 flash;                 // 闪电，见 flash.glsl
flat out float haze, big, drip, gathered;            // 雨雪让空气多浑浊；雨有多大
#ifdef COLORED_LIGHT
#endif
flat out float snowNear, soaked, wintry;             // 附近有没有原版的薄雪；地上湿了、白了多少；冬天那层薄雪有多白
flat out vec3 mapHere;               // 见 weather.glsl 的 mapFrom
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine;
flat out vec3 spread;                // 阴天时，阳光散成的四面八方来的光
flat out float hills;                 // 眼前有没有山影，见 ridge.glsl
flat out float outside, glassTop;
void main() {
    uv = gl_MultiTexCoord0.xy;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    skyLight *= groundLift(rain);
#if defined NETHER || defined END
    outside = 1.0;
#else
    outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    glassTop = NO_GLASS;
#if defined COLORED_LIGHT && defined GLASS_LIGHT
    glassTop = highestGlass(notes_at, lightColor);
#endif
    Weather w = weatherNow();
    giveWeather(w, skyA, skyB, skyC, skyD);
    haze = rainHaze(rain);
    big = rain.size;
    gathered = rain.gather;
    drip = rain.falling * mix(0.15, 0.85, rain.size);
    flash = flashNow(rain);
    spread = vec3(0.0);
#ifdef CLOUD_SHADOWS
    spread = lightColor * (dot(lightDir, sunDir) > 0.0 ? 0.30 : 0.70) * saturate(lightDir.y * 2.0) * gloomy(w) * (1.0 - rain.gather);                        // 月光本来就弱，多散一些下来，夜里才看得清路
#endif
    foggy = vec2(airThick(), mistNow());
#ifdef CLOUDS
    turnSpot = spotOf(lightDir);
#endif
    hills = hillsNow();
    cloudHere = cloudShadow(cameraPosition, lightDir) * ridgeLit(vec3(0.0));
    mapHere = mapFrom();
    wintry = winterSnow();
    soaked = max(max(rain_wet, rain_white * SNOW_COVER), wintry);
    snowNear = 0.0;
#if SNOW_LAYER == 1 && defined COLORED_LIGHT
    snowNear = max(texelFetch(notes_at, ivec2((frameCounter & 3) + SNOW_NOTES, 0), 0).r, texelFetch(notes_at, ivec2(((frameCounter + 3) & 3) + SNOW_NOTES, 0), 0).r) > 0u ? 1.0 : 0.0;
#endif
    gl_Position = ftransform();
}
