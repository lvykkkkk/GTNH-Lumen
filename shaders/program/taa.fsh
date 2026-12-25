// 时域抗锯齿：把前面许多帧叠在一起，抹平锯齿和噪点
#include "/lib/common.glsl"
#include "/lib/distant.glsl"
uniform sampler2D colortex0, colortex1, colortex2, colortex4, depthtex0;
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
in vec2 uv;
/* RENDERTARGETS: 2 */
layout(location = 0) out vec4 color;

// 抗锯齿的取舍：旧画面最多留几成（没动时、动起来），允许旧画面和周围差多少（没动时、动起来）
#if TAA_STYLE == 0                   // 更清楚：多信这一帧
const vec2 KEEP = vec2(0.90, 0.72), ROOM = vec2(1.35, 0.62);
#elif TAA_STYLE == 2                 // 更稳：多信以前的
const vec2 KEEP = vec2(0.965, 0.92), ROOM = vec2(1.75, 1.15);
#else
const vec2 KEEP = vec2(0.94, 0.86), ROOM = vec2(1.35, 0.9);
#endif

vec3 squeeze(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 unsqueeze(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 1e-3); }
vec3 toYcc(vec3 c) { return vec3(dot(c, vec3(0.25, 0.5, 0.25)), dot(c, vec3(0.5, 0.0, -0.5)), dot(c, vec3(-0.25, 0.5, -0.25))); }
vec3 fromYcc(vec3 c) { float t = c.x - c.z; return vec3(t + c.y, c.x + c.z, t - c.y); }

/** 双三次采样上一帧，只要 5 次，比直接取清楚。 */
vec3 sharpHistory(vec2 at) {
    vec2 size = vec2(viewWidth, viewHeight), p = at * size, c = floor(p - 0.5) + 0.5, f = p - c;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f);
    vec2 w12 = w1 + w2, t0 = (c - 1.0) / size, t12 = (c + w2 / w12) / size, t3 = (c + 2.0) / size;
    vec4 sum = vec4(textureLod(colortex2, vec2(t12.x, t0.y), 0.0).rgb, 1.0) * w12.x * w0.y;
    sum += vec4(textureLod(colortex2, vec2(t0.x, t12.y), 0.0).rgb, 1.0) * w0.x * w12.y;
    sum += vec4(textureLod(colortex2, t12, 0.0).rgb, 1.0) * w12.x * w12.y;
    sum += vec4(textureLod(colortex2, vec2(t3.x, t12.y), 0.0).rgb, 1.0) * w3.x * w12.y;
    sum += vec4(textureLod(colortex2, vec2(t12.x, t3.y), 0.0).rgb, 1.0) * w12.x * w3.y;
    return max(sum.rgb / sum.a, vec3(0.0));
}

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    vec3 now = min(texelFetch(colortex0, px, 0).rgb, vec3(4000.0));
#ifndef TAA
    color = vec4(now, 1.0);
    return;
#endif
    // 周围几个像素的颜色范围，上一帧超出这个范围的不可信
    vec3 c0 = toYcc(squeeze(now)), sum = c0, sq = c0 * c0, lo = c0, hi = c0;
    ivec2 best = px;
    float closest = texelFetch(depthtex0, px, 0).r;
    ivec2 last = ivec2(viewWidth, viewHeight) - 1;
    const ivec2 AROUND[4] = ivec2[4](ivec2(-1, 0), ivec2(1, 0), ivec2(0, -1), ivec2(0, 1));
    const ivec2 CORNER[4] = ivec2[4](ivec2(-1, -1), ivec2(1, -1), ivec2(-1, 1), ivec2(1, 1));
    for (int i = 0; i < 4; i++) {
        vec3 c = toYcc(squeeze(texelFetch(colortex0, clamp(px + AROUND[i], ivec2(0), last), 0).rgb));
        sum += c; sq += c * c; lo = min(lo, c); hi = max(hi, c);
        ivec2 at_ = clamp(px + CORNER[i], ivec2(0), last);
        c = toYcc(squeeze(texelFetch(colortex0, at_, 0).rgb));
        sum += c; sq += c * c;
        float d = texelFetch(depthtex0, at_, 0).r;
        if (d < closest) { closest = d; best = at_; }
    }
    vec3 mean = sum / 9.0, dev = sqrt(max(sq / 9.0 - mean * mean, vec3(0.0)));

    vec2 before = uv;
    if (closest > 0.56) {                       // 手一直在同一个地方，不用算
        vec2 at = (vec2(best) + 0.5) / vec2(viewWidth, viewHeight) - jitter() * 0.5;
        bool sky = closest >= 1.0;
        vec3 view = viewFromScreen(vec3(at, closest));
        float down = -dot(normalize(view), gbufferModelView[1].xyz);                     // 低头看水，看到的是水底：上一帧要到水底那一点原来的地方去找，不然人一动，水底就糊成一片、跟着拖
        if (down > 0.25 && cameraPosition != previousCameraPosition && (int(texelFetch(colortex1, best, 0).z * 65535.0 + 0.5) & 15) == M_WATER) {
            float ground = textureLod(colortex4, at, 0.0).z;
            if (ground > -view.z) view *= mix(1.0, min(ground / -view.z, 4.0), smoothstep(0.25, 0.55, down));
        }
#ifdef DISTANT_HORIZONS
        if (sky) { float d = texelFetch(dhDepthTex0, best, 0).r; if (d < 1.0) { sky = false; view = viewFromDistant(vec3(at, d)); } }
#endif
        vec3 world = sky ? mat3(gbufferModelViewInverse) * view : worldFromView(view) + (cameraPosition - previousCameraPosition);
        vec4 p = gbufferPreviousProjection * vec4(sky ? mat3(gbufferPreviousModelView) * world : (gbufferPreviousModelView * vec4(world, 1.0)).xyz, 1.0);
        before = p.w > 1e-3 ? uv - (at - (p.xy / p.w * 0.5 + 0.5)) : vec2(-1.0);        // 转到背后去的，上一帧没有
    }
    if (before.x <= 0.0 || before.x >= 1.0 || before.y <= 0.0 || before.y >= 1.0) { color = vec4(now, 1.0); return; }
    float speed = length((before - uv) * vec2(viewWidth, viewHeight));
    vec3 past = speed < 0.01 ? texelFetch(colortex2, px, 0).rgb : sharpHistory(before);     // 没动就直接取，省几次采样
    if (!(dot(past, past) < 1e9)) past = now;                                              // 万一混进坏数，别让它一直留着
    vec3 old = toYcc(squeeze(past));
    float room = mix(ROOM.x, ROOM.y, saturate(speed * 0.1));
    vec3 a = max(mean - dev * room, min(lo, mean)), b = min(mean + dev * room, max(hi, mean));
    vec3 mid = (a + b) * 0.5, wide = (b - a) * 0.5 + 1e-4, off = old - mid, u = abs(off / wide);
    float k = max(u.x, max(u.y, u.z));
    if (k > 1.0) old = mid + off / k;
    float keep = mix(KEEP.x, KEEP.y, saturate(speed * 0.05));
#if TAA_STYLE == 0
    vec2 off_ = JITTER[frameCounter & 7] * 0.5;
    keep = 1.0 - (1.0 - keep) * exp(-2.2 * dot(off_, off_)) * 1.35;                          // 这一帧看的地方离像素正中间越近，越算数，画面就越锐
#endif
    color = vec4(unsqueeze(max(fromYcc(mix(c0, old, keep)), vec3(0.0))), 1.0);
}
