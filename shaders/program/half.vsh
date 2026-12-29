// 半分辨率的一步：角落变暗、光柱、云
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#define FOR_CLOUDS
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/voxel.glsl"
#include "/lib/clouds.glsl"
#include "/lib/ridge.glsl"
uniform sampler2D colortex6;
flat out vec4 skyA, skyB, skyC, skyD;      // 今天是哪种天，给云用
#if defined COLORED_LIGHT && defined GLASS_LIGHT
#endif
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out float shaftPower;
flat out float gapHere, hillGap, hills;     // 人这里有没有云挡着太阳；有没有远处的山挡着。近处的光柱都在几十格以内，整个画面各用一个数就够
flat out float glassTop;             // 附近最高的染色玻璃在多高，没有就省掉那一步
#ifdef LAMP_AIR
flat out float lampPower;            // 灯周围的空气有多亮
#endif
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    glassTop = NO_GLASS;
#ifdef LAMP_AIR
    lampPower = 0.021 * float(LAMP_FOG) * (1.0 + 0.9 * min(rainHaze(rain), 1.5));              // 雨天水汽多，灯的光晕更明显
#endif
    shaftPower = shaftStrength(lightDir.y, saturate(float(eyeBrightnessSmooth.y) / 240.0));
#ifdef OTHER
    shaftPower *= atmosphere();             // 真空里看不见光柱
#endif
#if defined COLORED_LIGHT && defined GLASS_LIGHT
    glassTop = highestGlass(notes_at, lightColor);
#endif
    giveWeather(weatherNow(), skyA, skyB, skyC, skyD);
    gapHere = 1.0;
#ifdef CLOUD_BEAMS
#ifdef MIXED_CLOUDS
    gapHere = sunSeen();
#else
    gapHere = cloudGap(cameraPosition, lightDir);
#endif
#endif
    hillGap = ridgeLit(vec3(0.0));
    hills = hillsNow();
    gl_Position = ftransform();
}
