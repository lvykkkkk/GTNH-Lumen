// 泛光第一步：缩到四分之一大小，只留亮的部分
#include "/lib/common.glsl"
uniform sampler2D colortex2;
in vec2 uv;
/* RENDERTARGETS: 5 */
layout(location = 0) out vec3 color;
void main() {
    vec2 e = 1.0 / vec2(viewWidth, viewHeight);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        vec3 c = textureLod(colortex2, uv + (vec2(i & 1, i >> 1) * 2.0 - 1.0) * e, 0.0).rgb;
        sum += c / (1.0 + luma(c) * 0.14);
    }
    color = min(sum * 0.25, vec3(40.0));
}
