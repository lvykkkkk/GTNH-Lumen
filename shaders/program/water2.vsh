#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
uniform sampler2D colortex6;
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out float outside, shaftPower;
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
#if defined NETHER || defined END
    outside = 1.0;
#else
    outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    shaftPower = shaftStrength(lightDir.y, outside);
#ifdef OTHER
    shaftPower *= atmosphere();             // 真空里看不见光柱
#endif
    gl_Position = ftransform();
}
