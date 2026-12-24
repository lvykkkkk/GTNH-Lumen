#include "/lib/common.glsl"
uniform sampler2D gtexture;
uniform ivec4 blendFunc;
in vec2 uv;
in vec4 tint, fog;
in vec3 light;
in vec3 place;
flat in float glow;
#ifdef WEATHER
flat in vec4 look;
flat in float thin;
const vec2 DRIFT = vec2(0.978, 0.210);          // 风从哪边来，和云走的方向相反
#endif
/* RENDERTARGETS: 8,9 */
layout(location = 0) out vec4 layer;            // 已经乘好透明度的颜色
layout(location = 1) out vec4 away;             // 离眼睛多远，和水面比前后
void main() {
#ifdef WEATHER
    // 风把雨吹斜。雨帘本身不能挪，不然高厂房的墙边会有雨飘进来；只把上面的花纹拉斜：先求出雨帘横着朝哪边，再看风顺着它有多少
    vec3 px = dFdx(place), py = dFdy(place);
    vec2 du = vec2(dFdx(uv.x), dFdy(uv.x)), along = (px.xz * du.x + py.xz * du.y) / max(dot(du, du), 1e-12), at = uv;
    at.x = (at.x - clamp(dot(DRIFT, along), -1.0, 1.0) * look.w * place.y) * thin;
    vec4 c = textureLod(gtexture, at, 0.0) * tint;
#else
    vec4 c = texture(gtexture, uv) * tint;
#endif
#ifdef WEATHER
    // 小雨抽掉一部分雨丝；大雨、大雪再错开叠一层，更密
    vec4 more = look.z > 0.45 ? textureLod(gtexture, at * vec2(1.0, 1.21) + vec2(0.43, 0.37), 0.0) * tint * smoothstep(0.45, 1.0, look.z) : vec4(0.0);
    bool rain = max(c.b - c.r, more.b - more.r) > 0.04;                                   // 雨丝发蓝，雪花是白的
    if (rain) c.a *= step(hash12(vec2(floor(fract(at.x) * 64.0), 7.0)), look.x);
    c = more.a > c.a ? more : c;
#endif
    if (c.a < 0.004) discard;
    away = vec4(length(place));
#ifdef WEATHER
    float a = min(c.a * look.y * (rain ? mix(0.17, 0.26, look.z) : mix(0.70, 0.95, look.z)) * smoothstep(0.5, 2.6, away.x) * mix(rain ? 0.38 : 0.70, 1.0, smoothstep(2.0, 8.0, away.x)), 1.0);               // 近处的淡一些，不然是一根根粗白条，像贴在屏幕上
    if (a < 0.002) discard;                       // 看不见的雨丝不能改写粒子离多远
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
