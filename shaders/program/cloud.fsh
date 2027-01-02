// 天空那一层（云、极光、天空里的光柱）的第一步：把上一帧画好的搬到这一帧的位置。新算的在下一步，见 skynew.csh
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#define WEATHER_GIVEN
#include "/lib/clouds.glsl"
#include "/lib/distant.glsl"
uniform sampler2D depthtex0, colortex3, colortex10;
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
#include "/lib/skypast.glsl"
#include "/lib/skyopen.glsl"
in vec2 uv;
#if defined SKY_LAYER && !defined IS_ANGELICA_SDLGPU        // DX12 那条路画画面时不能顺手写图，由 skynew.csh 自己去看
layout(r32ui) writeonly uniform uimage2D cells_img;                  // 最后一段：哪些小块里有马上要算的像素，记的是第几帧
#endif
/* RENDERTARGETS: 3 */
layout(location = 0) out vec4 cloud;
/** 从上一帧取云。搬一次就混一次的话，几十帧下来就糊了，所以用双三次：只取 5 次，比直接取清楚。附近有没画过的，就取最近的一格。 */
vec4 keenly(vec2 at) {
    vec2 size = vec2(textureSize(colortex3, 0)), p = at * size, c = floor(p - 0.5) + 0.5, f = p - c;
    if (all(lessThan(abs(p - gl_FragCoord.xy), vec2(0.004)))) return texelFetch(colortex3, ivec2(gl_FragCoord.xy), 0);
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f), w12 = w1 + w2;
    vec2 t0 = (c - 1.0) / size, t12 = (c + w2 / w12) / size, t3 = (c + 2.0) / size;
    vec4 a = textureLod(colortex3, vec2(t12.x, t0.y), 0.0), b = textureLod(colortex3, vec2(t0.x, t12.y), 0.0), m = textureLod(colortex3, t12, 0.0), d = textureLod(colortex3, vec2(t3.x, t12.y), 0.0), e = textureLod(colortex3, vec2(t12.x, t3.y), 0.0);
    if (min(min(min(a.a, b.a), min(d.a, e.a)), m.a) < 0.0) return texelFetch(colortex3, ivec2(p), 0);
    float wa = w12.x * w0.y, wb = w0.x * w12.y, wm = w12.x * w12.y, wd = w3.x * w12.y, we = w12.x * w3.y;
    return clamp((a * wa + b * wb + m * wm + d * wd + e * we) / (wa + wb + wm + wd + we), min(min(min(a, b), min(d, e)), m), max(max(max(a, b), max(d, e)), m));               // 不许超出这几格的范围，不然亮边外面会多出一圈暗的
}

void main() {
    cloud = vec4(0.0, 0.0, 0.0, 1.0);
#if defined SKY_LAYER && !(defined FRESH_CLOUDS && !defined CLOUD_BEAMS && AURORA == 0)
    Weather w = weatherNow();
    vec3 dir = towards(uv);
    if (dir.y < SKY_FROM && !aboveClouds(w)) return;
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;                                                  // 站得比云底高，平着看、往下看也有云。正平着看会除以零
    float limit, kind;
    bool open = skyOpen(uv, ivec2(gl_FragCoord.xy), limit, kind), seen;
    vec2 was = skyWas(dir, uv, seen);
    vec4 old = seen ? open ? keenly(was) : textureLod(colortex3, was, 0.0) : LOST;
    if (!skySane(old)) seen = false;
#ifdef MIXED_CLOUDS
    if (seen && aboveClouds(w) && any(greaterThan(abs(textureGather(colortex10, was, 3) - kind), vec4(0.06)))) {                 // 上一帧这里只算到一面墙为止，墙移开了，那份不能接着用
        ivec2 q = ivec2(was * vec2(textureSize(colortex10, 0)));
        if (abs(texelFetch(colortex10, q, 0).a - kind) > 0.06) seen = false;
        else { old = texelFetch(colortex3, ivec2(was * vec2(textureSize(colortex3, 0))), 0); seen = skySane(old); }                                                        // 在边上：只取对得上的那一格，不和旁边的混
    }
#endif
    // 被地形挡住的地方留着以前的：一露出来就有，水面反射也用得上。以前也没画过的记下来，露出来的那一帧马上算，不然地形边上会慢半拍才长出云
#ifndef IS_ANGELICA_SDLGPU
    if (!seen && open) {
#if defined CLOUDS_FULL && !defined FINE_EFFECTS
        imageStore(cells_img, skyCell(ivec2(gl_FragCoord.xy) >> 4), uvec4(uint(frameCounter) + 1u));
#else
        imageStore(cells_img, skyCell(ivec2(gl_FragCoord.xy) >> 3), uvec4(uint(frameCounter) + 1u));
#endif
    }
#endif
    cloud = seen ? old : open ? WANTED : LOST;
#endif
}
