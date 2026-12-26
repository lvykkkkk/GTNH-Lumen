// 泛光第一步：缩到四分之一大小，只留亮的部分
#include "/lib/common.glsl"
#include "/lib/past.glsl"
uniform sampler2D colortex2;
in vec2 uv;
/* RENDERTARGETS: 5 */
layout(location = 0) out vec3 color;
void main() {
    vec2 e = 1.0 / vec2(viewWidth, viewHeight);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        vec2 at = uv + (vec2(i & 1, i >> 1) * 2.0 - 1.0) * e;
#ifdef SCENE_PACKED                                 // 压着存的要先换回原来的亮度再平均，不然小亮点会变暗
        vec4 r = textureGather(colortex2, at, 0), g = textureGather(colortex2, at, 1), b = textureGather(colortex2, at, 2);
        r *= r; g *= g; b *= b;
        vec4 k = 0.25 / max(1.0 - max(r, max(g, b)), 1e-3);
        vec3 c = vec3(dot(r, k), dot(g, k), dot(b, k));
#else
        vec3 c = textureLod(colortex2, at, 0.0).rgb;
#endif
        sum += c / (1.0 + luma(c) * 0.14);
    }
    color = min(sum * 0.25, vec3(40.0));
}
