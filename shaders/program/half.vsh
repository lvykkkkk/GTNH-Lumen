// 半分辨率的一步：角落变暗、光柱、云
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/voxel.glsl"
uniform sampler2D colortex6;
#if defined COLORED_LIGHT && defined GLASS_LIGHT
uniform usampler2D glass_at;
#endif
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out float shaftPower;
flat out float glassTop;             // 附近最高的染色玻璃在多高，没有就省掉那一步
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    glassTop = NO_GLASS;
    shaftPower = shaftStrength(lightDir.y, saturate(float(eyeBrightnessSmooth.y) / 240.0));
#ifdef OTHER
    shaftPower *= atmosphere();             // 真空里看不见光柱
#endif
#if defined COLORED_LIGHT && defined GLASS_LIGHT
    glassTop = highestGlass(glass_at, lightColor);
#endif
    gl_Position = ftransform();
}
