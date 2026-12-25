#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/voxel.glsl"
#include "/lib/clouds.glsl"
#include "/lib/flash.glsl"
#include "/lib/tracks.glsl"
flat out ivec3 tracksAt;              // 脚印图上从哪里数起、现在是什么时候，整帧都一样。没装配套模组，最后一个数是 -1
uniform sampler2D colortex6;
flat out vec4 skyA, skyB, skyC, skyD;      // 今天是哪种天，给云用
flat out vec4 flash;                 // 闪电，见 flash.glsl
flat out float haze, big, drip, gathered;            // 雨雪让空气多浑浊；雨有多大
#if defined COLORED_LIGHT && defined GLASS_LIGHT
uniform usampler2D glass_at;
#endif
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine;
flat out vec3 spread;                // 阴天时，阳光散成的四面八方来的光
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
    glassTop = highestGlass(glass_at, lightColor);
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
    tracksAt = tracked() ? ivec3(trackBase() * 16, trackInfo(0).r << 8 | trackInfo(0).g) : ivec3(0, 0, -1);
    gl_Position = ftransform();
}
