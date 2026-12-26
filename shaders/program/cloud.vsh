// 搬旧画面的那一步只要知道今天是哪种天
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/clouds.glsl"
flat out vec4 skyA, skyB, skyC, skyD;
out vec2 uv;
void main() {
    uv = gl_MultiTexCoord0.xy;
    giveWeather(weatherNow(), skyA, skyB, skyC, skyD);
    gl_Position = ftransform();
}
