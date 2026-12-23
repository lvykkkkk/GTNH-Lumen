// 泛光第二步：把一级级缩小的图平滑地叠起来
#include "/lib/common.glsl"
uniform sampler2D colortex5;
const bool colortex5MipmapEnabled = true;
in vec2 uv;
/* RENDERTARGETS: 5 */
layout(location = 0) out vec3 color;
vec3 smoothLod(vec2 at, float lod) {            // 双三次，缩小很多倍也看不出方块
    vec2 size = vec2(textureSize(colortex5, int(lod))), p = at * size - 0.5, f = fract(p);
    p -= f;
    vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w3 = f * f * f / 6.0, w2 = 1.0 - w0 - w1 - w3;
    vec2 g0 = w0 + w1, g1 = w2 + w3, a = (p - 0.5 + w1 / g0) / size, b = (p + 1.5 + w3 / g1) / size;
    return (textureLod(colortex5, a, lod).rgb * g0.x + textureLod(colortex5, vec2(b.x, a.y), lod).rgb * g1.x) * g0.y + (textureLod(colortex5, vec2(a.x, b.y), lod).rgb * g0.x + textureLod(colortex5, b, lod).rgb * g1.x) * g1.y;
}
void main() {
    // 越往后的图缩得越小、光晕越大。“泛光大小”就是把分量往大的或小的那几层挪
    const float A = 0.10 * pow(BLOOM_SPREAD, -2.5), B = 0.26 * pow(BLOOM_SPREAD, -1.5), C = 0.24 * pow(BLOOM_SPREAD, -0.5), D = 0.18 * pow(BLOOM_SPREAD, 0.5), E = 0.13 * pow(BLOOM_SPREAD, 1.5), F = 0.09 * pow(BLOOM_SPREAD, 2.5);
    color = (textureLod(colortex5, uv, 0.0).rgb * A + smoothLod(uv, 1.0) * B + smoothLod(uv, 2.0) * C + smoothLod(uv, 3.0) * D + smoothLod(uv, 4.0) * E + smoothLod(uv, 5.0) * F) / (A + B + C + D + E + F);
}
