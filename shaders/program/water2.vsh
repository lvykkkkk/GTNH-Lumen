#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/clouds.glsl"
#include "/lib/flash.glsl"
uniform sampler2D colortex6;
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out float outside, shaftPower;
flat out vec4 flash;                 // 闪电，见 flash.glsl
flat out float haze, drip, gathered;                 // 雨雪让空气多浑浊
flat out float above;                // 人是不是在云上面
out float sunny;                     // 云有没有挡住太阳，1 是没有。云影很大，在画面四角各查一次，中间慢慢过渡就够
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    skyLight *= groundLift(rain);
#if defined NETHER || defined END
    outside = 1.0;
#else
    outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    shaftPower = shaftStrength(lightDir.y, outside);
#ifdef OTHER
    shaftPower *= atmosphere();             // 真空里看不见光柱
#endif
    haze = rainHaze(rain);
    gathered = rain.gather;
    drip = rain.falling * mix(0.15, 0.85, rain.size);
    flash = flashNow(rain);
    above = 0.0;
    sunny = 1.0;
#ifdef CLOUDS
    above = aboveClouds(weatherNow()) ? 1.0 : 0.0;
    vec3 dir = normalize(worldFromView(viewFromScreen(vec3(uv, 1.0))) - gbufferModelViewInverse[3].xyz);
    float fall = 63.0 - cameraPosition.y, far = fall * dir.y > 0.0 ? min(fall / dir.y, 130.0) : 130.0;                  // 顺着这个角看过去，碰到海平面的地方；看不到就取 130 格远
    sunny = cloudShadow(vec3(cameraPosition.x + dir.x * far, 63.0, cameraPosition.z + dir.z * far), lightDir);
#endif
    gl_Position = ftransform();
}
