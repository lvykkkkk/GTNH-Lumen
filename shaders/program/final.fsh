// 最后一步：镜头效果、锐化、泛光、色调、暗角
#include "/lib/common.glsl"
uniform float rain_snow, rain_dry;      // 这里下的是雪、这里不下雨
#if DOF_MODE > 0 || MOTION_BLUR > 0
#define SCENE colortex0         // 景深、动态模糊做完的结果
#else
#define SCENE colortex2
#endif
uniform sampler2D colortex0, colortex2, colortex5;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
in vec2 uv;
flat in float expose;
flat in vec4 sunSpot;
layout(location = 0) out vec4 color;

// ---------- 明暗曲线：很亮的光怎么压进屏幕能显示的范围 ----------

vec3 aces(vec3 x) { return saturate(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)); }
float aces(float x) { return saturate(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)); }

/** 胶片：先按“亮了几档”换算，再过一条 S 形曲线。高光慢慢发白，不会一片死白。 */
vec3 film(vec3 c) {
    c = max(mat3(0.856, 0.112, 0.112, 0.094, 0.788, 0.094, 0.050, 0.100, 0.794) * c, vec3(1e-6));       // 颜色先互相掺一点，太艳的光才会变白
    vec3 v = saturate((log2(c / 0.18) + 7.2) / 12.2);
    v = v * v * (3.0 - 2.0 * v) * 0.62 + v * v * v * (v * (v * 6.0 - 15.0) + 10.0) * 0.38;
    v = pow(v, vec3(2.05));
    return saturate(mat3(1.196, -0.152, -0.152, -0.128, 1.286, -0.128, -0.068, -0.134, 1.280) * v);
}
vec3 tone(vec3 c) {
#if TONE_CURVE == 1
    return film(c * 0.32);
#elif TONE_CURVE == 2               // 柔和
    c *= 0.62;
    return saturate(c * (1.0 + c / 20.0) / (1.0 + c) * 1.30);
#elif TONE_CURVE == 3               // 原色：0.7 以下原样，再亮的才压
    c *= 0.62;
    float peak = max(c.r, max(c.g, c.b));
    if (peak <= 0.70) return c;
    float to = 1.0 - 0.09 / (peak - 0.70 + 0.30);
    return mix(c * to / peak, vec3(to), 1.0 - 1.0 / (0.15 * (peak - to) + 1.0));
#else
    // 电影：大半按通道压（高光会自然变白，像胶片），小半保住原来的色相，紫色的花不会发蓝
    c *= 0.50;
    float peak = max(c.r, max(c.g, c.b)) + 1e-5;
    return mix(aces(c), c / peak * aces(peak), 0.28);
#endif
}

// ---------- 镜头 ----------

/** 太阳四周的星芒和一串光斑。 */
vec3 sunLens(vec2 at) {
    vec3 sum = vec3(0.0);
    vec2 wide = vec2(viewWidth / viewHeight, 1.0), d = (at - sunSpot.xy) * wide;
    float r = length(d), power = sunSpot.z;
    vec3 warm = mix(vec3(1.0, 0.95, 0.86), vec3(1.0, 0.70, 0.36), sunSpot.w);
    if (SUN_STAR > 0.0 && r < 0.6) {
        float a = atan(d.y, d.x) * 2.2281692 + 0.6, id = floor(a), side = abs(fract(a) - 0.5) * r / 2.2281692;      // 十四道芒。side 是离这道芒的中线多远
        float len = mix(0.10, 0.30, sqr(hash12(vec2(mod(id, 14.0), 3.7)))), left = saturate(1.0 - r / len), wide_ = 0.0030 * left + 0.0002;       // 有长有短，越往外越细越淡，收成一个尖
        float ray = exp(-sqr(side / wide_)) * left * left;
        sum += warm * (ray * 0.42 + (0.040 * exp(-r * 8.0) + 0.0009 / (r * r + 0.003)) * smoothstep(0.6, 0.15, r)) * SUN_STAR;
    }
    if (LENS_FLARE > 0.0) {
        vec2 axis = 0.5 - sunSpot.xy;
        const float PLACE[7] = float[7](0.45, 0.72, 1.18, 1.42, 1.75, 2.10, -0.30), WIDE[7] = float[7](0.035, 0.018, 0.060, 0.028, 0.095, 0.045, 0.055);
        const vec3 HUES[7] = vec3[7](vec3(1.0, 0.55, 0.25), vec3(0.4, 0.9, 1.0), vec3(0.45, 1.0, 0.55), vec3(1.0, 0.8, 0.35), vec3(0.45, 0.5, 1.0), vec3(1.0, 0.4, 0.55), vec3(0.6, 0.9, 1.0));
        for (int i = 0; i < 7; i++) {
            float q = length((at - sunSpot.xy - axis * PLACE[i]) * wide) / WIDE[i];
            sum += HUES[i] * (smoothstep(1.0, 0.86, q) * (0.35 + 0.65 * q * q) * 0.085 + exp(-q * q * 2.0) * 0.030) * LENS_FLARE;
        }
        float ring = length((at - 0.5 + axis * 0.55) * wide);                                    // 对面一道彩色的弧
        sum += saturate(1.0 - abs((ring - 0.52) * 26.0 - vec3(-0.7, 0.0, 0.7))) * 0.014 * LENS_FLARE * smoothstep(0.1, 0.9, dot(normalize((at - 0.5) * wide + 1e-4), normalize(axis * wide + 1e-4)));
        sum += warm * exp(-abs(d.y) * 190.0) * exp(-abs(d.x) * 2.6) * 0.16 * LENS_FLARE;         // 横着的一条光
    }
    return sum * power;
}

/** 镜头上的水珠：返回这里要偏到哪里去取画面。 */
vec2 rainDrops(vec2 at, float amount) {
    vec2 sum = vec2(0.0);
    for (int i = 0; i < 2; i++) {
        float rows = i == 0 ? 9.0 : 17.0, t = frameTimeCounter;
        vec2 p = at * vec2(viewWidth / viewHeight, 1.0) * rows, cell = floor(p);
        float h = hash12(cell + float(i) * 37.0), life = fract(t * (0.10 + 0.14 * h) + h * 7.0);
        if (h < 1.0 - 0.55 * amount) continue;
        vec2 middle = vec2(0.3 + 0.4 * fract(h * 91.7), 0.75 - 0.5 * life * life), off = (fract(p) - middle) * vec2(1.0, 0.75);
        float size = (0.10 + 0.16 * fract(h * 53.1)) * smoothstep(0.0, 0.08, life) * smoothstep(1.0, 0.75, life), d = length(off) / max(size, 1e-3);
        if (d < 1.0) sum += off / max(size, 1e-3) * (0.35 + 0.65 * d) * smoothstep(1.0, 0.90, d) * (i == 0 ? 0.105 : 0.055);           // 水珠是个小透镜，里面是上下颠倒、缩小了的画面
    }
    return sum;
}

void main() {
    vec2 at = uv;
    if (UNDERWATER_WOBBLE > 0.0 && isEyeInWater == 1) {
        float t = frameTimeCounter;
        at += vec2(sin(uv.y * 13.0 + t * 1.7) + 0.5 * sin(uv.y * 29.0 - t * 2.3), cos(uv.x * 11.0 + t * 1.4)) * 0.0022 * UNDERWATER_WOBBLE;
        at = (at - 0.5) * (1.0 - 0.007 * UNDERWATER_WOBBLE) + 0.5;                               // 稍微放大，边上才不会露馅
    }
#if !defined NETHER && !defined END && !defined OTHER
    if (RAIN_LENS > 0.0 && rainStrength > 0.01 && isEyeInWater == 0) at -= rainDrops(uv, min(RAIN_LENS, 1.5) * rainStrength * (1.0 - rain_snow) * (1.0 - rain_dry) * smoothstep(0.6, 1.0, float(eyeBrightnessSmooth.y) / 240.0) * smoothstep(-0.45, 0.10, -gbufferModelViewInverse[2].y));
#endif
    vec3 c = textureLod(SCENE, at, 0.0).rgb;
#if defined TAA
    if (SHARPEN > 0.0) {                        // 只在细节多的地方锐化，边缘不会出白边
        vec2 e = 1.0 / vec2(viewWidth, viewHeight);
        vec3 a = textureLod(SCENE, at + vec2(0.0, e.y), 0.0).rgb, b = textureLod(SCENE, at + vec2(e.x, 0.0), 0.0).rgb, d = textureLod(SCENE, at - vec2(0.0, e.y), 0.0).rgb, f = textureLod(SCENE, at - vec2(e.x, 0.0), 0.0).rgb;
        float lc = luma(c), la = luma(a), lb = luma(b), ld = luma(d), le = luma(f);
        float lo = min(lc, min(min(la, lb), min(ld, le))), hi = max(lc, max(max(la, lb), max(ld, le)));
        float w = -sqrt(saturate(min(lo, 1.5 * hi - lo) / (hi + 1e-4))) * min(0.20 * SHARPEN, 0.235);
        c = max((c + (a + b + d + f) * w) / (1.0 + 4.0 * w), vec3(0.0));
    }
#endif
    if (CHROMA > 0.0) {                         // 边缘色散：红的往外、蓝的往里
        vec2 o = (uv - 0.5) * dot(uv - 0.5, uv - 0.5) * 0.020 * CHROMA;
        c.r = textureLod(SCENE, at - o, 0.0).r;
        c.b = textureLod(SCENE, at + o, 0.0).b;
    }
#ifdef BLOOM
    vec3 glow = textureLod(colortex5, uv, 0.0).rgb;
    const float SOFT = BLOOM_STRENGTH * LOOK_BLOOM * MODE_BLOOM;
    c = mix(c, glow, min(0.05 * SOFT * smoothstep(0.35, 2.2, luma(glow)), 0.6)) + glow * glow / (glow + 0.9) * 0.16 * SOFT;      // 四周不够亮就不混，暗的颜色才不会蒙上一层灰
#endif
    if ((SUN_STAR > 0.0 || LENS_FLARE > 0.0) && sunSpot.z > 0.002) c += sunLens(uv) * 5.0;
    c *= expose;
    if (TEMPERATURE != 0.0 || TINT != 0.0) c *= vec3(1.0 + 0.17 * TEMPERATURE + 0.07 * TINT, 1.0 + 0.02 * TEMPERATURE - 0.09 * TINT, 1.0 - 0.22 * TEMPERATURE + 0.07 * TINT);
    vec2 v = uv - 0.5;
    c *= max(1.0 - dot(v, v) * 0.55 * VIGNETTE * MODE_CORNER, 0.0);
    c = tone(c);

    // 到这里已经是屏幕上的颜色了，下面都是调味
    float l = luma(c);
    float vivid = LOOK_SATURATION;
    if (vivid < 1.0 && vivid > 0.0) vivid = mix(vivid, 1.0, 0.75 * smoothstep(0.40, 0.90, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))));         // 偏灰的风格里，火、岩浆这些很艳的颜色少洗一点，不然会发粉
    c = mix(vec3(l), c, 1.02 * SATURATION * vivid);
    if (VIBRANCE != 0.0) c = mix(vec3(l), c, 1.0 + VIBRANCE * sqr(1.0 - saturate(max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)))));
    c = saturate(c);
    c = mix(c, c * c * (3.0 - 2.0 * c), 0.26);                                                 // 稍微拉开明暗
    c = pow(saturate(c), vec3(1.0 / 2.2));
    const float K = CONTRAST * LOOK_CONTRAST, LIFT = SHADOW_LIFT + LOOK_LIFT + MODE_LIFT;
    if (K != 1.0) c = saturate((c - 0.43) * K + 0.43);
    if (MIDTONE != 1.0) c = pow(c, vec3(1.0 / MIDTONE));
    if (LIFT != 0.0) { vec3 d = 1.0 - c; c = saturate(c + LIFT * 1.15 * c * d * d * d * d + max(LIFT, 0.0) * 0.012); }
    if (HIGHLIGHT_SOFT > 0.0) c -= HIGHLIGHT_SOFT * 0.24 * smoothstep(0.55, 1.0, l) * c;
#if STYLE > 0
    c = saturate(c * mix(LOOK_DARK, LOOK_LIGHT, smoothstep(0.0, 0.85, luma(c))));
#endif
    if (GRAIN > 0.0) c += (hash12(gl_FragCoord.xy * 0.71 + float(frameCounter & 255) * 3.7) - 0.5) * 0.085 * GRAIN * (1.0 - 0.6 * luma(c));
#if BLACK_BARS > 0
    const float SHAPE = BLACK_BARS == 1 ? 1.85 : BLACK_BARS == 2 ? 2.0 : 2.35;
    if (abs(uv.y - 0.5) * viewHeight > viewWidth / SHAPE * 0.5) c = vec3(0.0);
#endif
    c += (hash12(gl_FragCoord.xy + float(frameCounter & 63)) - 0.5) / 255.0;                 // 天空渐变不出色带
    color = vec4(c, 1.0);
}
