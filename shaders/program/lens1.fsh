// 景深第一步：在一半的分辨率上把画面虚化，写到 colortex4（这一帧用完了，空着）。关着景深时不跑。
// 反正是虚的，一半分辨率看不出差别。虚得越厉害就从缩得越小的图里取，几十次就够，也不会散成一颗颗的点
#include "/lib/common.glsl"
#include "/lib/focus.glsl"
uniform sampler2D colortex2, colortex4, depthtex0;
const bool colortex2MipmapEnabled = true;
in vec2 uv;
/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 soft;             // 颜色；有多虚（存成负的，左下角那个像素别被当成帧号）
void main() {
    findFocus();
    float size = blurSize(textureLod(depthtex0, uv, 0.0).r);
    vec3 sum = textureLod(colortex2, uv, 0.0).rgb;
    float weight = 1.0;
    if (size > 0.6) {
        const int TAPS = DOF_STRENGTH > 2.0 ? 48 : DOF_STRENGTH > 1.2 ? 36 : 26;
        vec2 pixel = 1.0 / vec2(viewWidth, viewHeight);
        float lod = clamp(log2(size * 1.7725 / sqrt(float(TAPS))) - 0.35, 0.0, 5.0);
        sum = textureLod(colortex2, uv, lod).rgb;                    // 中间这一下也从缩小的图里取，不然光斑中心会有个亮点
        for (int i = 0; i < TAPS; i++) {
            float a = float(i) * 2.39996, r = sqrt((float(i) + 0.5) / float(TAPS)) * size;
            vec2 at = uv + vec2(cos(a), sin(a)) * r * pixel;
            if (abs(at.x - 0.5) > 0.5 || abs(at.y - 0.5) > 0.5) continue;
            float own = blurFrom(textureLod(colortex4, at, 0.0).z), w = saturate(own - r * 0.7 + 1.0);         // 清楚的东西不能渗到虚的地方去。colortex4 里有现成的远近
            vec3 c = textureLod(colortex2, at, lod).rgb;
            w *= 1.0 + min(luma(c), 6.0) * 0.12;                                                   // 亮点散成光斑
            sum += c * w;
            weight += w;
        }
    }
    soft = vec4(sum / weight, -1.0 - size);
}
