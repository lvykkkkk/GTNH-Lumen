#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/voxel.glsl"
#include "/lib/clouds.glsl"
uniform sampler2D colortex6;
flat out vec4 skyA, skyB;            // 今天是哪种天，给云用
flat out vec2 skyC;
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
    skyA = vec4(w.cover, w.kind, w.wisps, w.scales);
    skyB = vec4(w.veil, w.lens, w.bags, w.waves);
    skyC = vec2(w.storm, w.dark);
    spread = vec3(0.0);
#ifdef CLOUD_SHADOWS
    spread = lightColor * (dot(lightDir, sunDir) > 0.0 ? 0.30 : 0.70) * saturate(lightDir.y * 2.0) * gloomy(w) * (1.0 - rainStrength);                        // 月光本来就弱，多散一些下来，夜里才看得清路
#endif
    gl_Position = ftransform();
}
