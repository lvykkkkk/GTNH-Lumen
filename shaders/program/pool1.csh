// 画水第一步：这一帧到处都一样的数（太阳、天光、闪电、水下的颜色……）只算一次，存起来给后面几步用
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/shadow.glsl"
#include "/lib/clouds.glsl"
#include "/lib/ridge.glsl"
#include "/lib/flash.glsl"
#include "/lib/tracks.glsl"
#define POOL_WRITES_FRAME
#define POOL_WRITES_LIST
#include "/lib/pool.glsl"
layout(rgba32f) writeonly uniform image2D frame_img;
#if DOF_MODE == 1
layout(r32ui) uniform uimage2D notes_img;
uniform sampler2D depthtex0;
uniform float frameTime;
/** 景深对焦在多远：准星对着什么就慢慢对过去。自己记，不用加载器给的 centerDepthSmooth：它只在画手的时候取，按 F1 藏起界面就停在原处，截图时对着的东西反而是糊的。 */
void followFocus() {
    float depth = textureLod(depthtex0, vec2(0.5), 0.0).r, was = uintBitsToFloat(imageLoad(notes_img, ivec2(FOCUS_NOTE, 0)).r);                 // 存的是远近的倒数：对焦快慢按它算才均匀
    bool known = was > 1e-4 && was < 1.7;
    if (depth < 0.56 && known) return;                                                  // 准星被手里的东西挡着，不动
    float now = 1.0 / clamp(depth >= 1.0 ? far * 3.0 : viewDepth(depth), 0.6, far * 3.0);
    imageStore(notes_img, ivec2(FOCUS_NOTE, 0), uvec4(floatBitsToUint(known ? mix(now, was, exp2(frameTime * -8.33 * DOF_SPEED)) : now)));
}
#else
layout(r32ui) writeonly uniform uimage2D notes_img;
void followFocus() {}
#endif
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
uniform sampler2D colortex6;
uniform int isEyeInWater;
uniform float blindness;
#ifndef OTHER
uniform vec3 fogColor;
#endif
/** 潜在水里时眼前不一定有水面，群系的水色从游戏给的雾色倒推：加群系的模组（Biomes O' Plenty）把水色乘在 (0.02, 0.02, 0.2) 上，戴着水下呼吸的头盔再一起加 0.2 的倍数。推不出来就当普通的水。 */
vec3 diveTint() {
    vec3 c = max(fogColor, vec3(0.0));
    c -= 0.2 * floor(min(c.r, c.g) * 5.0 + 0.01);
    if (max(c.r, c.g) > max(0.5 * c.b, 0.03)) return vec3(1.0);
    c = max(c, vec3(0.0)) / vec3(0.02, 0.02, 0.2);
    float peak = max(c.r, max(c.g, c.b));
    return peak > 0.01 ? c / peak : vec3(1.0);
}
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform usampler3D voxel_at;
#endif
void main() {
    vec3 dive = WATER_BIOME > 0.0 ? diveTint() : vec3(1.0);                 // 潜在水里时，这里的群系水色；是负的就是泡在石油这类浓稠的液体里，取反减去 0.01 是它的颜色
#ifdef COLORED_LIGHT
    if (isEyeInWater == 1) for (int i = 0; i < 24; i++) {                  // 游戏分不出泡在水里还是石油里。往上找到液面，看记下的是什么；底下的格子没有露出来的面，没人记
        uint v = texelFetch(voxel_at, voxelCell(vec3(0.0, float(i), 0.0)), 0).r;
        if (isThick(v)) { dive = -voxelColor(v) - 0.01; break; }
        if (isWater(v) || (v & 1u) != 0u) break;
    }
#endif
    vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    skyLight *= groundLift(rain);
#if defined NETHER || defined END
    float outside = 1.0;
#else
    float outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    float shaftPower = shaftStrength(lightDir.y, outside);
#ifdef OTHER
    shaftPower *= atmosphere();             // 真空里看不见光柱
#endif
    float above = 0.0;                      // 人是不是在云上面
    vec4 sunny = vec4(1.0);                 // 云有没有挡住太阳，1 是没有。云影很大，在画面四角各查一次，中间慢慢过渡就够
#ifdef CLOUDS
    above = aboveClouds(weatherNow()) ? 1.0 : 0.0;
    for (int i = 0; i < 4; i++) {
        vec3 dir = normalize(worldFromView(viewFromScreen(vec3(float(i & 1), float(i >> 1), 1.0))) - gbufferModelViewInverse[3].xyz);
        float fall = 63.0 - cameraPosition.y, far = fall * dir.y > 0.0 ? min(fall / dir.y, 130.0) : 130.0;                  // 顺着这个角看过去，碰到海平面的地方；看不到就取 130 格远
        sunny[i] = cloudShadow(vec3(cameraPosition.x + dir.x * far, 63.0, cameraPosition.z + dir.z * far), lightDir);
    }
#endif
    imageStore(frame_img, ivec2(0, 0), vec4(sunDir, outside));
    imageStore(frame_img, ivec2(1, 0), vec4(lightDir, shaftPower));
    imageStore(frame_img, ivec2(2, 0), vec4(lightColor, above));
    imageStore(frame_img, ivec2(3, 0), vec4(skyLight, rainHaze(rain)));                          // 最后一个：雨雪让空气多浑浊
    imageStore(frame_img, ivec2(4, 0), vec4(bounce, rain.falling * mix(0.15, 0.85, rain.size)));
    imageStore(frame_img, ivec2(5, 0), flashNow(rain));                                          // 闪电，见 flash.glsl
    imageStore(frame_img, ivec2(6, 0), vec4(dive, rain.gather));
    imageStore(frame_img, ivec2(7, 0), sunny);
    imageStore(frame_img, ivec2(8, 0), vec4(isEyeInWater != 0 || blindness > 0.0 || above > 0.5 || EDGE_LINES > 0 ? 1.0 : 0.0, WAKE > 0.0 && tracked() ? float(trackInfo(0).b) : 0.0, hillsNow(), 0.0));          // 1：整张画面都要在 water2 里画，不只是水；有几处东西在水里动（lib/tracks.glsl）
    imageStore(notes_img, ivec2(0, 0), uvec4(0u));
    imageStore(notes_img, ivec2(1, 0), uvec4(0u));
    followFocus();
}
