// 影子。近处的影子图放大、远处缩小，所以 2048 也够清楚
uniform sampler2DShadow shadowtex0HW;
uniform sampler2D shadowtex0;
uniform mat4 shadowModelView, shadowProjection;

const float SHADOW_NEAR = 0.88;         // 越大近处越清楚

float shadowShrink(vec2 p) { return length(p) * SHADOW_NEAR + (1.0 - SHADOW_NEAR); }
vec3 shadowDistort(vec3 p) { return vec3(p.xy / shadowShrink(p.xy), p.z * 0.2); }

/** 以人为原点的位置 -> 影子图里的位置（-1 到 1，还没扭曲）。 */
vec3 shadowSpace(vec3 world) { vec3 v = (shadowModelView * vec4(world, 1.0)).xyz; return vec3(shadowProjection[0].x * v.x, shadowProjection[1].y * v.y, shadowProjection[2].z * v.z + shadowProjection[3].z); }

/** 光柱有多明显：早晚最明显，正午淡；在屋里看窗外照进来的光时也强一些。y 是光从多高的地方来。 */
float shaftStrength(float y, float outside) {
    float s = mix(0.60, 0.11, smoothstep(0.08, 0.62, y)) * mix(4.8 * SHAFT_INDOOR, SHAFT_OUTDOOR, outside) * SHAFT_STRENGTH * MODE_SHAFT * ART_SHAFT;
#ifdef OTHER
    s *= 0.35;                          // 模组世界的空气不知道有多厚，光柱淡一些
#endif
    return s;
}

/** 影子里漏进来几成阳光（“影子深浅”“月光的影子”）。看不见天的地方不漏，洞里照样是黑的。 */
float leaked(float open, vec3 lightDir, vec3 sunDir) { return (1.0 - SHADOW_DEPTH * (dot(lightDir, sunDir) > 0.0 ? 1.0 : MOON_SHADOW)) * smoothstep(0.45, 0.93, open); }
const bool LEAKS = SHADOW_DEPTH < 1.0 || MOON_SHADOW < 1.0;

const float SHADOW_ENDS = SHADOW_FADE == 0 ? 0.94 : SHADOW_FADE == 2 ? 0.55 : 0.86;           // 从影子图的哪里开始淡掉，1 是最边上
const float SOFT_TO = SHADOW_SAMPLES >= 12 ? 16384.0 : 2304.0;              // 多远以内算影子有多虚（距离的平方）：48 格，取样多的 128 格
float behindBy = 0.0;                   // 上一次 sunShadow 查到的：挡光的东西在前面多少格

/** 这一点有没有太阳照到，0 到 1。noise 是这一帧这个像素的噪声。thick 大的时候（树叶花草）不挑剔，也量一量前面隔着多厚。 */
float sunShadow(vec3 world, vec3 normal, float NoL, float noise, float thick) {
    float texel = 2.0 * shadowDistance / float(shadowMapResolution);
    vec3 p = shadowSpace(world);
    float shrink = shadowShrink(p.xy), dist2 = dot(world, world);
    float edge = max(abs(p.x), abs(p.y));
    shrink *= sqrt(shrink / (1.0 - SHADOW_NEAR));                      // 远处沿着半径方向压得更厉害，取两个方向的中间值
    if (edge > 0.98) return 1.0;
    p = shadowSpace(world + normal * texel * shrink * (1.6 + 2.2 * (1.0 - NoL)) + normal * 0.012);
    vec3 s = shadowDistort(p) * 0.5 + 0.5;
    s.z -= 0.00006 + thick * 0.0009;

    float turn = noise * 6.2831853;
    vec2 spin = vec2(cos(turn), sin(turn));
    float scale = 0.5 / (shadowDistance * shrink);                     // 世界里一格等于影子图里多少

    // 挡住光的东西离得越远，影子边缘越虚。太远的看不出来，不找了
    float gap = 2.0;
    if (dist2 < SOFT_TO || thick > 0.5) {
        vec2 look = spin * 0.55 * scale;
        float d1 = s.z - textureLod(shadowtex0, s.xy + look, 0.0).r, d2 = s.z - textureLod(shadowtex0, s.xy - look * 0.5, 0.0).r;
        gap = max(max(d1, d2), 0.0) * 2.0 / 0.2 / abs(shadowProjection[2].z);           // 换成格
        behindBy = gap;
        if (dist2 >= SOFT_TO) gap = 2.0;
    }
    float radius = (0.022 + min(gap * 0.022, 0.30)) * SHADOW_SOFTNESS * ART_SOFT * scale;
    radius = max(radius, 0.7 / float(shadowMapResolution));

    float sum = 0.0;
    int times = dist2 > 3600.0 ? (SHADOW_SAMPLES + 1) / 2 : SHADOW_SAMPLES;            // 六十格以外边缘虚不虚看不出来，少取一半
    for (int i = 0; i < times; i++) {
        float r = sqrt((float(i) + 0.35 + noise * 0.3) / float(times));
        sum += textureLod(shadowtex0HW, vec3(s.xy + spin * r * radius, s.z), 0.0);
        spin = vec2(spin.x * -0.7373689 - spin.y * 0.6754903, spin.x * 0.6754903 + spin.y * -0.7373689);      // 转一个黄金角
    }
    return mix(sum / float(times), 1.0, smoothstep(SHADOW_ENDS, 0.98, edge));
}
