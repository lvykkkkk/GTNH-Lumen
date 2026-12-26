// 泛光第二步：把一级级缩小的图平滑地叠起来
#include "/lib/common.glsl"
#include "/lib/bloom.glsl"
uniform sampler2D colortex5;
const bool colortex5MipmapEnabled = true;
in vec2 uv;
/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 color;            // 见 bloomOver：最后一步拿画面乘 a 再加 rgb
vec3 smoothLod(vec2 at, float lod) {            // 双三次，缩小很多倍也看不出方块
    vec2 size = max(floor(floor(vec2(viewWidth, viewHeight) * 0.25) * exp2(-lod)), vec2(1.0)), p = at * size - 0.5, f = fract(p);            // 和 textureSize 一样，少问显卡五次
    p -= f;
    vec2 g = 1.0 - f, w0 = g * g * g / 6.0, w3 = f * f * f / 6.0, g1 = (1.0 + 3.0 * (f + f * f)) / 6.0 - 2.0 * w3;
    vec2 g0 = 1.0 - g1, a = (p + 0.5 - w0 / g0) / size, b = (p + 1.5 + w3 / g1) / size;
    return (textureLod(colortex5, a, lod).rgb * g0.x + textureLod(colortex5, vec2(b.x, a.y), lod).rgb * g1.x) * g0.y + (textureLod(colortex5, vec2(a.x, b.y), lod).rgb * g0.x + textureLod(colortex5, b, lod).rgb * g1.x) * g1.y;
}
void main() {
    // 越往后的图缩得越小、光晕越大。“泛光大小”就是把分量往大的或小的那几层挪
    const float A = 0.10 * pow(BLOOM_SPREAD, -2.5), B = 0.26 * pow(BLOOM_SPREAD, -1.5), C = 0.24 * pow(BLOOM_SPREAD, -0.5), D = 0.18 * pow(BLOOM_SPREAD, 0.5), E = 0.13 * pow(BLOOM_SPREAD, 1.5), F = 0.09 * pow(BLOOM_SPREAD, 2.5);
    vec3 glow = (textureLod(colortex5, uv, 0.0).rgb * A + smoothLod(uv, 1.0) * B + smoothLod(uv, 2.0) * C + smoothLod(uv, 3.0) * D + smoothLod(uv, 4.0) * E + smoothLod(uv, 5.0) * F) / (A + B + C + D + E + F);
    color = LENS_DIRT > 0.0 ? vec4(glow, 1.0) : bloomOver(glow);
}
