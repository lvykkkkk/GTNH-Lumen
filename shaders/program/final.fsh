// 最后一步：动态模糊、镜头效果、锐化、泛光、色调、暗角
#extension GL_ARB_derivative_control : enable
#include "/lib/common.glsl"
#include "/lib/past.glsl"
uniform float rain_snow, rain_dry;      // 这里下的是雪、这里不下雨
#if DOF_MODE > 0
#define SCENE colortex0         // 景深（和一起做的动态模糊）做完的结果，在 lens.fsh
#else
#define SCENE colortex2
#if MOTION_BLUR > 0
#define SMEAR                   // 没开景深时，动态模糊就在这一步里顺手做，不用为它把整张图多抄一遍
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
uniform float frameTime;
flat in float still;            // 1：镜头和上一帧比一点没动，不会有拖影
#ifndef NETHER
uniform sampler2D depthtex0;    // 下界的在 camera.glsl 里
#endif
#endif
#endif
uniform sampler2D colortex0, colortex2, colortex5;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
in vec2 uv;
flat in float expose;
#if COMPARE_VIEW == 1
flat in float plainExpose, lush, fading;
#endif
flat in vec2 wideShape, facing;
flat in vec3 rush;
flat in float hurt;
flat in vec4 sunSpot;
layout(location = 0) out vec4 color;
uniform sampler2D noisetex;
uniform float sneaking;                 // 蹲下了几成，慢慢变（shaders.properties）
uniform bool hideGUI;                   // 按 F1 把界面藏起来了
#include "/lib/grade.glsl"
#include "/lib/camera.glsl"
#include "/lib/look.glsl"
#include "/lib/bloom.glsl"
#if COMPARE_VIEW == 0
uniform sampler3D grade_at;
#endif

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

/** 换回原来的亮度。 */
vec3 loosen(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 1e-3); }
float peakOf(vec3 c) { return max(c.r, max(c.g, c.b)); }
/** 从画面里取颜色。取出来的压在 0 到 1 里（c / (1 + 最亮的那个数)），锐化就在压着的时候做，做完再换回来。 */
vec3 scene(vec2 at) {
#if RETRO_PIXELS > 0
    if (OWN(true, false)) {                     // 大像素：一大格里到处都取一点再平均。只取正中间的话，人一动就到处闪
        const int N = RETRO_PIXELS > 4 ? 3 : 2;
        vec3 sum = vec3(0.0);
        for (int i = 0; i < N * N; i++) sum += openScene(textureLod(SCENE, at + ((vec2(i % N, i / N) + 0.5) / float(N) - 0.5) * float(RETRO_PIXELS) / vec2(viewWidth, viewHeight), 0.0).rgb);
        sum /= float(N * N);
        return sum / (1.0 + max(sum.r, max(sum.g, sum.b)));
    }
#endif
    if (WIDE_FIX > 0.0) {                       // 中间放大了，用双三次插值，不会糊
        vec2 size = vec2(viewWidth, viewHeight), p = at * size, c = floor(p - 0.5) + 0.5, f = p - c;
        vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f);
        vec2 w12 = w1 + w2, t0 = (c - 1.0) / size, t12 = (c + w2 / w12) / size, t3 = (c + 2.0) / size;
        vec4 sum = vec4(textureLod(SCENE, vec2(t12.x, t0.y), 0.0).rgb, 1.0) * w12.x * w0.y + vec4(textureLod(SCENE, vec2(t0.x, t12.y), 0.0).rgb, 1.0) * w0.x * w12.y + vec4(textureLod(SCENE, t12, 0.0).rgb, 1.0) * w12.x * w12.y
            + vec4(textureLod(SCENE, vec2(t3.x, t12.y), 0.0).rgb, 1.0) * w3.x * w12.y + vec4(textureLod(SCENE, vec2(t12.x, t3.y), 0.0).rgb, 1.0) * w12.x * w3.y;
        return min(openSqueezed(max(sum.rgb / sum.a, vec3(0.0))), vec3(0.98));
    }
    return openSqueezed(textureLod(SCENE, at, 0.0).rgb);
}

#ifdef SMEAR
/** 这里的东西在曝光的那一会儿里挪了多远（画面的几分之几）。按 1/60 秒的曝光算，帧数高低看起来都一样。手不虚。 */
vec2 smearAt(vec2 at) {
    float depth = textureLod(depthtex0, at, 0.0).r;
    if (depth < 0.56) return vec2(0.0);
    vec3 world = worldFromView(viewFromScreen(vec3(at, min(depth, 0.99999)))) + cameraPosition - previousCameraPosition;
    vec4 p = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(world, 1.0));
    if (p.w <= 0.01) return vec2(0.0);
    const float LONG[5] = float[5](0.0, 0.25, 0.5, 1.0, 1.8);
    vec2 go = (at - (p.xy / p.w * 0.5 + 0.5)) * LONG[MOTION_BLUR] / 60.0 / clamp(frameTime, 0.001, 0.05);
    return go * min(1.0, 0.07 / max(length(go), 1e-5));
}
/** 顺着挪的方向取一串，平均起来。sharp 是正中间的颜色。 */
vec3 smeared(vec2 at, vec2 go, vec3 sharp, float noise) {
    const int TAPS = MOTION_BLUR > 2 ? 24 : 12;
    float weight = 1.0;
    vec3 sum = sharp;
    for (int i = 0; i < TAPS; i++) {
        vec2 there = at + go * ((float(i) + 0.5 + noise) / float(TAPS) - 0.5);
        if (abs(there.x - 0.5) > 0.5 || abs(there.y - 0.5) > 0.5 || textureLod(depthtex0, there, 0.0).r < 0.56) continue;
        sum += openScene(textureLod(SCENE, there, 0.0).rgb);
        weight += 1.0;
    }
    return sum / weight;
}
#endif

// 顺序：先定好每个像素到画面的哪里去取（大像素、矫正变形、水下、水珠、热浪），再加光晕，再调色，最后画边框和线
void main() {
#if COMPARE_VIEW == 1
    mine = uv.x >= 0.5;
#endif
    vec2 here = uv;                             // 在屏幕的哪里；大像素里的每个点都算在正中间
    ivec2 cell = ivec2(gl_FragCoord.xy);
#if RETRO_PIXELS > 0
    if (OWN(true, false)) {
        vec2 middle = vec2(ivec2(viewWidth, viewHeight) / 2), q = floor((gl_FragCoord.xy - middle) / float(RETRO_PIXELS));
        here = (middle + (q + 0.5) * float(RETRO_PIXELS)) / vec2(viewWidth, viewHeight);
        cell = ivec2(q) + 4096;
    }
#endif
    vec2 base = here;                           // 对应画面的哪里
    if (WIDE_FIX > 0.0) base = unstretch(here, wideShape);
    vec2 at = base;
    if (UNDERWATER_WOBBLE > 0.0 && isEyeInWater == 1) {
        float t = frameTimeCounter;
        at += vec2(sin(here.y * 13.0 + t * 1.7) + 0.5 * sin(here.y * 29.0 - t * 2.3), cos(here.x * 11.0 + t * 1.4)) * 0.0022 * UNDERWATER_WOBBLE;
        at = (at - 0.5) * (1.0 - 0.007 * UNDERWATER_WOBBLE) + 0.5;                               // 稍微放大，边上才不会露馅
    }
#if !defined NETHER && !defined END && !defined OTHER
    if (RAIN_LENS > 0.0 && rainStrength > 0.01 && isEyeInWater == 0) at -= rainDrops(here, min(RAIN_LENS, 1.5) * rainStrength * (1.0 - rain_snow) * (1.0 - rain_dry) * smoothstep(0.6, 1.0, float(eyeBrightnessSmooth.y) / 240.0) * smoothstep(-0.45, 0.10, -gbufferModelViewInverse[2].y));
#endif
#ifdef NETHER
    if (NETHER_HEAT > 0.0) at += heatWave(at, facing);
#endif
    vec3 c = scene(at), plain = c;
#if defined TAA && RETRO_PIXELS == 0
    if (OWN(SHARPEN, 0.5) > 0.0) {              // 只在细节多的地方锐化，边缘不会出白边
        // 上下左右四个邻居，自己只取朝外的两个，朝里的两个跟同组的像素要（见 taa.fsh）
        vec2 way = vec2(ivec2(gl_FragCoord.xy) & 1) * 2.0 - 1.0, e = way / vec2(viewWidth, viewHeight);
        vec3 a = openSqueezed(textureLod(SCENE, at + vec2(0.0, e.y), 0.0).rgb), b = openSqueezed(textureLod(SCENE, at + vec2(e.x, 0.0), 0.0).rgb), d = c - way.y * dFdyFine(c), f = c - way.x * dFdxFine(c);
        float lc = luma(c), la = luma(a), lb = luma(b), ld = luma(d), le = luma(f);
        float lo = min(lc, min(min(la, lb), min(ld, le))), hi = max(lc, max(max(la, lb), max(ld, le)));
        float w = -sqrt(saturate(min(lo, 1.5 * hi - lo) / (hi + 1e-4))) * min(0.20 * OWN(SHARPEN, 0.5), 0.235);
        float top = max(peakOf(c), max(max(peakOf(a), peakOf(b)), max(peakOf(d), peakOf(f))));
        c = max((c + (a + b + d + f) * w) / (1.0 + 4.0 * w), vec3(0.0));
        c *= min((0.30 + 0.70 * top) / max(peakOf(c), 1e-4), 1.0);                             // 画面是压着的，再亮也到不了 1。锐化冲过了头，换回来就是一圈死白，灯和岩浆的边上最明显
    }
#endif
    c = loosen(c);
    vec2 spread_ = (here - 0.5) * dot(here - 0.5, here - 0.5) * 0.020 * CHROMA;
    if (CHROMA > 0.0) {                         // 边缘色散：红的往外、蓝的往里
        c.r = loosen(scene(at - spread_)).r;
        c.b = loosen(scene(at + spread_)).b;
    }
#ifdef SMEAR
    if (still < 0.5) {
        vec2 go = smearAt(at), long_ = go * vec2(viewWidth, viewHeight);
        float len2 = dot(long_, long_);
        if (len2 >= 1.0) {                      // 动态模糊。锐化多出来的那一点还加回去，拖得越长越淡，免得刚好拖一个像素的地方一边清楚一边糊
            float noise = ign(vec2(cell), frameCounter) - 0.5;
            plain = loosen(plain);
            vec3 soft = smeared(at, go, plain, noise);
            if (CHROMA > 0.0) { soft.r = smeared(at - spread_, go, vec3(c.r), noise).r; soft.b = smeared(at + spread_, go, vec3(c.b), noise).b; plain.rb = c.rb; }          // 红和蓝没锐化过，没有多出来的
            c = max(soft + (c - plain) * smoothstep(9.0, 1.0, len2), vec3(0.0));
        }
    }
#endif
#ifdef BLOOM
    vec4 soft_ = textureLod(colortex5, base, 0.0);
    vec3 glow = soft_.rgb;                      // 只有镜头上的灰尘还要用原来的光晕
    if (LENS_DIRT > 0.0) soft_ = bloomOver(glow);                                               // 平时在 bloom2.fsh 里就算好了，那边只有十六分之一的像素
    c = c * soft_.a + soft_.rgb;
#else
    const vec3 glow = vec3(0.0);
#endif
    if (LENS_DIRT > 0.0) {                      // 灰尘：旁边有很亮的光，或者对着太阳，才照得出来
        vec2 off = (base - sunSpot.xy) * vec2(viewWidth / viewHeight, 1.0);
        vec3 lit = glow * smoothstep(0.5, 4.0, luma(glow)) * 0.30 + mix(vec3(1.0, 0.95, 0.86), vec3(1.0, 0.70, 0.36), sunSpot.w) * sunSpot.z * (0.75 * exp(-length(off) * 2.4) + 1.30 * exp(-length(off) * 8.0));
        if (luma(lit) > 0.002) c += lit * dirtOn(here) * LENS_DIRT;
    }
    if ((SUN_STAR > 0.0 || LENS_FLARE > 0.0) && sunSpot.z > 0.002) c += sunLens(base) * 5.0;
    float corner = 1.0;
    if (VIGNETTE + SNEAK_VIGNETTE > 0.0) {                          // 暗角。edge 在画面四个角上是 1
        vec2 v = here - 0.5;
        if (VIGNETTE_ROUND > 0.0) { float w = mix(1.0, viewWidth / viewHeight, VIGNETTE_ROUND); v.x *= w; v *= sqrt(2.0 / (w * w + 1.0)); }
        float edge = dot(v, v) * 2.0;
        if (VIGNETTE_SIZE != 1.0) edge = pow(max(edge, 1e-6), 1.0 / VIGNETTE_SIZE);
        corner = max(1.0 - edge * 0.275 * (VIGNETTE * MODE_CORNER + SNEAK_VIGNETTE * 1.6 * sneaking), 0.0);
    }
#if COMPARE_VIEW == 1
    c = graded(c * corner, OWN(expose, plainExpose), lush, fading);
#else
    c = textureLod(grade_at, log2(c * (corner * expose / TABLE_LOW) + 1.0) * (TABLE_WIDE * (TABLE - 1.0) / TABLE) + 0.5 / TABLE, 0.0).rgb;             // 调色全在一张表里，final.csh 每帧算好
#endif
    if (HURT_EDGE > 0.0 && hurt > 0.001) {                         // 受伤：四周发红，边上不齐，像血涌上来
        float ring = smoothstep(0.40, 0.96, length((here - 0.5) * vec2(1.60, 1.45)) + (textureLod(noisetex, here * vec2(1.6, 0.9), 0.0).b - 0.5) * 0.22);
        c = mix(c, vec3(0.52, 0.020, 0.025) * (0.55 + 0.45 * luma(c)), min(ring * hurt, 0.94));
    }
    if (SPEED_LINES > 0.0 && rush.z > 0.001) { float line = speedLines(here, rush.xy, min(rush.z, 1.0)) * max(rush.z, 1.0); c += (0.10 + 0.55 * luma(c)) * (1.0 - c) * line; }
    if (GRAIN > 0.0) c += (hash12(vec2(cell) * 0.71 + 0.355 + float(frameCounter & 255) * 3.7) - 0.5) * 0.085 * GRAIN * (1.0 - 0.6 * luma(c));
#if RETRO_COLORS > 0
    if (OWN(true, false)) c = fewColors(saturate(c), cell);
#endif

    // 边框和线
    float tall = viewHeight, broad = viewWidth;                    // 黑边中间还有多高、多宽
#if BLACK_BARS > 0
    const float SHAPES[9] = float[9](1.7778, 1.85, 2.0, 2.35, 1.3333, 1.66, 2.2, 2.39, 2.76), SHAPE = SHAPES[BLACK_BARS];
    tall = min(viewWidth / SHAPE, viewHeight);
    broad = min(viewHeight * SHAPE, viewWidth);
    if (abs(uv.y - 0.5) * viewHeight > viewWidth / SHAPE * 0.5 || abs(uv.x - 0.5) * viewWidth > viewHeight * SHAPE * 0.5) c = vec3(0.0);
#endif
#if GUIDE_LINES > 0
    if (!hideGUI && abs(uv.y - 0.5) * viewHeight < tall * 0.5 && abs(uv.x - 0.5) * viewWidth < broad * 0.5) {
        vec2 line = guideLines((uv - 0.5) * vec2(viewWidth, viewHeight) / vec2(broad, tall) + 0.5, vec2(broad, tall));
        c = mix(c * (1.0 - 0.62 * line.y), vec3(1.0), line.x * 0.85);
    }
#endif
#if COMPARE_VIEW == 1
    float middle_ = abs(gl_FragCoord.x - viewWidth * 0.5);
    c = middle_ < 1.0 ? vec3(1.0) : middle_ < 2.0 ? vec3(0.0) : c;
#endif
#if RETRO_COLORS == 0
    c += (fract(dot(gl_FragCoord.xy, vec2(0.75487767, 0.56984029)) + float(frameCounter & 1023) * 0.61803399) - 0.5) / 255.0;                 // 天空渐变不出色带
#endif
    color = vec4(c, 1.0);
}
