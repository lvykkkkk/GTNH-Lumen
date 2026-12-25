// 荚状云、雷雨云单独画一步：写在别的步骤里的话，天上没有它们时也会拖慢。这里没有就把要画的那张纸收到画面外面，不花时间
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#define FOR_CLOUDS
#include "/lib/env.glsl"
#include "/lib/clouds.glsl"
uniform sampler2D colortex6;
out vec2 uv;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out vec4 skyA, skyB, skyC, skyD;
flat out vec2 much;                  // 荚状云、雷雨云各有多少
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    Weather w = weatherNow();
    giveWeather(w, skyA, skyB, skyC, skyD);
    much = vec2(w.lens, w.storm);
    gl_Position = ftransform();
#ifdef CLOUDS
    if (max(much.x, much.y) <= 0.01)
#endif
        gl_Position = vec4(-2.0, -2.0, 0.0, 1.0);
}
