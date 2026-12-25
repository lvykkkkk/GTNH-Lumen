// 原版和模组画的天空。主世界、下界、末地自己画，不要它；其他维度原样留下
#include "/lib/common.glsl"
uniform sampler2D gtexture;
uniform vec3 fogColor, skyColor;
uniform int fogMode;                    // 9729 是直线变浓的雾，0 是没开
uniform float fogStart, fogEnd;
uniform float alphaTestRef;             // 原版的透明度测试：开着是门槛，关着是负数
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
    vec3 n = cross(dFdx(way), dFdy(way));
    float size = length(n);
    vec2 grow = fwidth(corner);
    float hi = max(c.r, max(c.g, c.b));
    if (abs(n.y) > 0.999 * size && (way.y < 0.0 || abs(dot(n, way)) < 24.0 * size)) {          // 头顶、脚下的大平板就是天幕，颜色由我们按雾和天空的颜色画出渐变
        if (distance(c.rgb, fogColor) < 0.02 && distance(skyColor, fogColor) > 0.04) discard;       // 雾色的那块是 Angelica 自己画的地平线，不算
        color = vec4(vec3(SKY_DRAWN), 1.0);                                        // 留个记号：这个世界画了天空。脚下那块还要挡住落到地平线以下的星球
        return;
    }
    if (hi < 0.08) {                                                               // 黑的也是用来挡东西的
        color = vec4(vec3(SKY_DRAWN), c.a);
        return;
    }
    if (distance(c.rgb, fogColor) < 0.03 || distance(c.rgb, skyColor) < 0.03) discard;
    float shine = 1.0;
    if (grow.x + grow.y > 0.05) {                                                  // 只占几个像素的小方块是星星，磨成圆的、有光晕
        c.a *= smoothstep(1.0, 0.0, length(corner));
        shine = 2.0 * SPACE_STARS;
    }
#ifdef TWILIGHT
    bool star = grow.x + grow.y > 0.05;
    c.a *= smoothstep(0.02, 0.45 / max(star ? TWILIGHT_STARS : 1.0, 1.0), normalize(way).y);         // 低处的星星被雾挡住，调亮了才透得过来
    shine = star ? 0.55 * pow(TWILIGHT_STARS, 1.7) : 1.0;
#endif
#else
    vec4 c = texture(gtexture, uv) * tint;
    if (alphaTestRef >= 0.0 && c.a <= alphaTestRef) discard;                       // 原版的透明度测试。土星环中间是透明的，不丢掉就会盖住后面的土星
    const float shine = 1.0;
#endif
    if (fogMode == 9729) c.a *= 1.0 - 0.65 * saturate((length(way) - fogStart) / max(fogEnd - fogStart, 1.0));           // 有的星球大气厚，模组开着雾画太阳和行星，让它们隐进天空里
    vec3 l = toLinear(c.rgb);
    color = vec4(l * (1.2 + 2.2 * smoothstep(0.6, 1.0, luma(l))) * shine, c.a);
}
