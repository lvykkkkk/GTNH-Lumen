// 不受光照影响的东西：选中框、信标光柱、闪电、附魔光效
#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec4 tint;
#if defined RAW || defined NO_TEXTURE && !defined POWER
#define COVERS                                  // 选中框、裂纹盖住了多少，铺雪的时候要让开
#endif
#ifdef GLINT
/* RENDERTARGETS: 0 */
#elif defined RAW
/* RENDERTARGETS: 0,7 */
layout(location = 1) out vec4 cover;
#elif defined COVERS
/* RENDERTARGETS: 0,1,7 */
layout(location = 1) out vec4 data;
layout(location = 2) out vec4 cover;
#else
/* RENDERTARGETS: 0,1 */
layout(location = 1) out vec4 data;             // 光照之前画的，记成“颜色已经算好”，不然会被当成材质再照一遍
#endif
layout(location = 0) out vec4 color;
#if OUTLINE_COLOR > 0 && defined NO_TEXTURE && !defined POWER
#define PAINT_LINES                             // 选中方块的框、工具的格子线
#endif
#ifndef POWER
#define POWER 1.0
#endif
void main() {
#ifdef NO_TEXTURE
    vec4 c = tint;
#else
    vec4 c = texture(gtexture, uv) * tint;
#endif
    if (c.a < 0.004) discard;
#ifdef PAINT_LINES
    if (max(c.r, max(c.g, c.b)) < 0.03) {
#if OUTLINE_COLOR == 1
        c = vec4(1.0, 1.0, 1.0, 0.9);
#elif OUTLINE_COLOR == 2
        c = vec4(0.25, 0.95, 1.0, 0.96);
#elif OUTLINE_COLOR == 3
        c = vec4(1.0, 0.55, 0.10, 0.96);
#else
        c = vec4(saturate(abs(fract(frameTimeCounter * 0.15 + (gl_FragCoord.x + gl_FragCoord.y) / viewHeight * 0.8 + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0), 0.96);
#endif
    }
#endif
#ifdef GLINT
    color = vec4(c.rgb * 0.9, c.a);             // 附魔光效：混合方式是颜色乘颜色再叠加，按原值给
#elif defined RAW
    color = c;                                  // 挖方块的裂纹是按原值相乘的
    cover = vec4(saturate(1.0 - 2.0 * luma(c.rgb)));
#else
    color = vec4(toLinear(c.rgb) * POWER, c.a);
    data = vec4(0.5, 0.0, surfaceTag(0.5, M_LIT, 0.0), c.a > 0.95 ? 1.0 : 0.0);
#ifdef COVERS
    cover = vec4(max(c.r, max(c.g, c.b)) < 0.03 ? c.a : 0.0);            // 只记黑的细线
#endif
#endif
}
