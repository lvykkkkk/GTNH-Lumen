// 荚状云、雷雨云。只算这一帧的，下一步和低处的云合在一起再叠帧
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#define WEATHER_GIVEN
#include "/lib/clouds.glsl"
#include "/lib/distant.glsl"
uniform sampler2D depthtex0, colortex3;
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
uniform float frameTime;
#define HALF_SKY                        // 这一步一直是半分辨率的
#include "/lib/skypast.glsl"
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat in vec2 much;
/* RENDERTARGETS: 12 */
layout(location = 0) out vec4 giant;

void main() {
    giant = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef FINE_EFFECTS
    vec4 four = vec4(texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).r);
#else
    vec4 four = textureGather(depthtex0, uv);
#endif
    float near = min(min(four.x, four.y), min(four.z, four.w));
#ifdef DISTANT_HORIZONS
#ifdef FINE_EFFECTS
    vec4 there = vec4(texelFetch(dhDepthTex0, ivec2(gl_FragCoord.xy), 0).r);
#else
    vec4 there = textureGather(dhDepthTex0, uv);
#endif
    four = min(four, there);
#endif
    float limit = 1e9;
    vec2 at = uv;                           // 和下一步一样，不跟着抗锯齿抖
    if (all(lessThan(four, vec4(1.0)))) {                                                  // 被地形挡住了
        if (!aboveClouds(weatherNow())) return;
        limit = length(worldFromView(viewFromScreen(vec3(at, near))));
#ifdef DISTANT_HORIZONS
        if (near >= 1.0) limit = length(worldFromView(viewFromDistant(vec3(at, min(min(there.x, there.y), min(there.z, there.w))))));                 // 远景用的是另一套深度
#endif
    }
    vec3 dir = normalize(worldFromView(viewFromScreen(vec3(at, 1.0))) - gbufferModelViewInverse[3].xyz);
    if (dir.y < 0.015 && eyeHigh(weatherNow()) < CLOUD_LOW) return;
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;
    if (!aboveClouds(weatherNow())) {                                                                  // 飞在云上面时下一步的判断更细，这里就每格都算
        bool seen;
        vec2 was = skyWas(dir, seen);
        vec4 clear = textureGather(colortex3, was, 3);
        if (seen && skyRests() && !skyRush() && min(min(clear.x, clear.y), min(clear.z, clear.w)) >= 0.0 && skySane(textureLod(colortex3, was, 0.0))) return;                  // 要和下一步的判断一样，不然会留下空格子
    }
    vec3 light, top, low;
    cloudLight(dir, sunDir, lightDir, lightColor, skyLight, bounce, light, top, low);
    giant = giants(cameraPosition, dir, limit, lightDir, light, top, low, skyDither(), much);
}
