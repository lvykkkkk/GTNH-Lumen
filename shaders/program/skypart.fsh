// 原版和模组画的天空。主世界、下界、末地自己画，不要它；其他维度原样留下
#include "/lib/common.glsl"
uniform sampler2D gtexture;
uniform vec3 fogColor, skyColor;
in vec2 uv, lm, corner;
in vec3 way;
in vec4 tint;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;
void main() {
#ifndef OTHER
    discard;
#endif
#ifdef NO_TEXTURE
    vec4 c = tint;
    // 天幕、地平线那一圈由我们按雾和天空的颜色画出渐变，这里只留星星（白的、灰的）
    float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b));
    if (hi - lo > 0.04 || hi < 0.08 || distance(c.rgb, fogColor) < 0.03 || distance(c.rgb, skyColor) < 0.03) discard;
    c.a *= smoothstep(1.0, 0.0, length(corner));                       // 方块星星磨成圆的、有光晕
#ifdef TWILIGHT
    c.a *= smoothstep(0.02, 0.45, normalize(way).y);                    // 低处的星星被雾挡住
#endif
#else
    vec4 c = texture(gtexture, uv) * tint;
#endif
    vec3 l = toLinear(c.rgb);
    color = vec4(l * (1.2 + 2.2 * smoothstep(0.6, 1.0, luma(l))), c.a);
}
