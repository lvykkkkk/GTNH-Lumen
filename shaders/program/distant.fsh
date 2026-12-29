#include "/lib/common.glsl"
#ifdef WATER
#include "/lib/water.glsl"
#include "/lib/pool.glsl"
#endif
in vec3 place, tint;
in vec2 lm;
flat in vec2 surface;
flat in float seeThrough;
flat in int kind;
flat in float firm;
#include "/lib/season.glsl"
#ifdef WATER
uniform sampler2D depthtex1;
#endif
#ifdef WATER
/* RENDERTARGETS: 0,1,7 */
layout(location = 2) out vec4 mark;             // 哪里有水，见 water.fsh
#else
/* RENDERTARGETS: 0,1 */
#endif
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;

float cellNoise(vec3 p) { p = floor(p); return hash12(p.xz + p.y * 17.31); }

void main() {
#ifdef WATER
    if (length(place.xz) < far - 20.0) discard;                     // 近处有真的水
    if (texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).r < 1.0) discard;            // 被近处的东西挡住了。远景的深度是另外一张图，要自己比
    if (kind == DH_BLOCK_WATER) color = vec4(0.0);                  // 水只留个记号，composite 里和近处的水一起画
    else color = vec4(tint * 0.5, seeThrough);
    mark = vec4(0.0, kind == DH_BLOCK_WATER ? POOL_WATER : 0.0, 0.0, 0.0);
    data = kind == DH_BLOCK_WATER ? vec4(packWater(octDecode(unpack2(surface.x)), lm, vec3(1.0), 0.0, ign(gl_FragCoord.xy, frameCounter)), 1.0) : vec4(0.0);        // 远景的水是一整块颜色，分不出哪些是群系的，按普通的水画
#else
    // 远景一整面只有一个颜色，按方块加一点深浅，看着才像有贴图。再远就糊在一起了，不加
    vec3 p = place + cameraPosition;
    float dist = length(place);
    float grain = (cellNoise(p + 0.01) - 0.5) * 0.26 * smoothstep(900.0, 250.0, dist) + (cellNoise(p * 4.0 + 0.01) - 0.5) * 0.22 * smoothstep(420.0, 160.0, dist);
    grain *= DISTANT_GRAIN;
    color = vec4(tint * (1.0 + grain), 1.0);
    if ((SEASON > 0 || GREEN_HUE != 0.0 || GREEN_VIVID != 1.0) && (kind == DH_BLOCK_LEAVES || kind == DH_BLOCK_GRASS)) color.rgb = greenFar(color.rgb, kind == DH_BLOCK_LEAVES, firm, p.xz);              // 远处的草木和近处一起换颜色
    data = vec4(surface.x, pack2(lm), surface.y, 1.0);
#endif
}
