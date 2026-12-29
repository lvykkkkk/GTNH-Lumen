// 景深第二步和动态模糊。两样都关着时整步都不跑（见 shaders.properties）。
// 从抗锯齿之后的画面取，写到 colortex0，不碰 colortex2，那是下一帧抗锯齿要用的。
#include "/lib/common.glsl"
#include "/lib/focus.glsl"
uniform sampler2D colortex2, colortex4, depthtex0;
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
uniform float frameTime;
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec3 color;

/** 这一点的颜色，该虚的已经虚好了。 */
vec3 picture(vec2 at) {
    vec3 sharp = textureLod(colortex2, at, 0.0).rgb;
#if DOF_MODE > 0
    float size = blurSize(textureLod(depthtex0, at, 0.0).r);
    if (size < 0.6) return sharp;
    // 半分辨率的那份，只用和这里虚得差不多的那几个，清楚的东西边上才不会有一圈
    vec2 full = vec2(textureSize(colortex4, 0)), p = at * full - 0.5, f = fract(p);
    ivec2 base = ivec2(floor(p));
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 4; i++) {
        ivec2 o = ivec2(i & 1, i >> 1);
        vec4 s = texelFetch(colortex4, clamp(base + o, ivec2(0), ivec2(full) - 1), 0);
        float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y) / (0.15 + abs(-1.0 - s.a - size)) + 1e-4;
        sum += vec4(s.rgb, 1.0) * w;
    }
    return mix(sharp, sum.rgb / sum.a, smoothstep(0.6, 2.4, size));
#else
    return sharp;
#endif
}

void main() {
    findFocus();
    color = picture(uv);
#if MOTION_BLUR > 0
    float depth = textureLod(depthtex0, uv, 0.0).r;
    if (depth < 0.56) return;                                                                     // 手不虚
    // 这一点上一帧在哪里。按 1/60 秒的曝光算，帧数高低看起来都一样
    vec3 world = worldFromView(viewFromScreen(vec3(uv, min(depth, 0.99999)))) + cameraPosition - previousCameraPosition;
    vec4 p = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(world, 1.0));
    if (p.w <= 0.01) return;
    const float LONG[5] = float[5](0.0, 0.25, 0.5, 1.0, 1.8);
    vec2 go = (uv - (p.xy / p.w * 0.5 + 0.5)) * LONG[MOTION_BLUR] / 60.0 / clamp(frameTime, 0.001, 0.05), px = go * vec2(viewWidth, viewHeight);
    go *= min(1.0, 0.07 / max(length(go), 1e-5));
    if (dot(px, px) < 1.0) return;
    const int TAPS = MOTION_BLUR > 2 ? 24 : 12;
    float noise = ign(gl_FragCoord.xy, frameCounter) - 0.5, weight = 1.0;
    vec3 sum = color;
    for (int i = 0; i < TAPS; i++) {
        vec2 at = uv + go * ((float(i) + 0.5 + noise) / float(TAPS) - 0.5);
        if (abs(at.x - 0.5) > 0.5 || abs(at.y - 0.5) > 0.5 || textureLod(depthtex0, at, 0.0).r < 0.56) continue;
        sum += textureLod(colortex2, at, 0.0).rgb;
        weight += 1.0;
    }
    color = sum / weight;
#endif
}
