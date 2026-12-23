#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/voxel.glsl"
#include "/lib/clouds.glsl"
uniform sampler2D colortex6;
flat out vec4 skyKind;               // 今天是哪种天，给云用
flat out float skyVeil;
#if defined COLORED_LIGHT && defined GLASS_LIGHT
uniform usampler2D glass_at;
#endif
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine;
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
    skyKind = vec4(w.cover, w.kind, w.wisps, w.scales);
    skyVeil = w.veil;
    gl_Position = ftransform();
}
