#include "/lib/common.glsl"
uniform sampler2D gtexture;
uniform ivec4 blendFunc;
in vec2 uv;
in vec4 tint, fog;
in vec3 light;
in vec3 place;
flat in float glow;
/* RENDERTARGETS: 8,9 */
layout(location = 0) out vec4 layer;            // 已经乘好透明度的颜色
layout(location = 1) out vec4 away;             // 离眼睛多远，和水面比前后
void main() {
    vec4 c = texture(gtexture, uv) * tint;
    if (c.a < 0.004) discard;
    away = vec4(length(place));
#ifdef WEATHER
    bool rain = c.b > c.r + 0.06;               // 雨丝发蓝，雪花是白的
    float a = c.a * (rain ? 0.24 : 0.85);
    layer = vec4(mix(light * (rain ? vec3(0.84, 0.93, 1.0) : vec3(1.1)), fog.rgb, fog.a) * a, a);
#else
    float a = blendFunc.x == 0 ? 1.0 : c.a;     // 没开混合的就是实心的
    vec3 albedo = toLinear(c.rgb);
    float peak = max(albedo.r, max(albedo.g, albedo.b));
    bool adds = blendFunc.y == 1 && blendFunc.x != 0;
    vec3 shine = adds ? mix(light, vec3(luma(light)), 0.85) : light;                          // 叠加发光的，保持自己的颜色，别染上灯光的暖色
    if (glow > 0.0) shine = vec3(0.5 + (glow > 0.75 ? 6.0 : 2.8) * smoothstep(0.10, 0.85, peak) * peak * GLOW_STRENGTH);
    vec3 lit = albedo * shine;
    layer = adds ? vec4(lit * (1.0 - fog.a) * a, 0.0) : vec4(mix(lit, fog.rgb, fog.a) * a, a);       // 叠加发光的只加亮，不挡后面
#endif
}
