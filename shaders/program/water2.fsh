// 画水：水底颜色、折射、反射、波纹；再加上光柱，和水下的样子
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
uniform sampler2D depthtex0, colortex0, colortex1, colortex3, colortex4, colortex6, colortex8, colortex9;
uniform int isEyeInWater;
uniform float blindness;
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat in float outside, shaftPower;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

// 水里每走一格，红、绿、蓝各被吃掉多少；看不到底的地方是什么颜色
#if WATER_COLOR == 1            // 深海蓝
const vec3 WATER_LOSE = vec3(0.42, 0.190, 0.085), WATER_TINT = vec3(0.004, 0.022, 0.070);
#elif WATER_COLOR == 2          // 热带浅蓝
const vec3 WATER_LOSE = vec3(0.26, 0.055, 0.038), WATER_TINT = vec3(0.020, 0.105, 0.145);
#elif WATER_COLOR == 3          // 翡翠绿
const vec3 WATER_LOSE = vec3(0.33, 0.070, 0.150), WATER_TINT = vec3(0.010, 0.078, 0.046);
#elif WATER_COLOR == 4          // 原版蓝
const vec3 WATER_LOSE = vec3(0.60, 0.330, 0.095), WATER_TINT = vec3(0.010, 0.046, 0.158);
#elif WATER_COLOR == 5          // 浑浊河水
const vec3 WATER_LOSE = vec3(0.42, 0.480, 0.720), WATER_TINT = vec3(0.058, 0.050, 0.026);
#else                           // 清澈青绿
const vec3 WATER_LOSE = vec3(0.34, 0.115, 0.070), WATER_TINT = vec3(0.012, 0.050, 0.082);
#endif

float waveHeight(vec2 p, bool fine) {
    p /= WAVE_SIZE;
    float t = frameTimeCounter * WAVE_SPEED, h = textureLod(noisetex, p / 23.0 + t * vec2(0.021, 0.012), 0.0).b * 0.62 + textureLod(noisetex, p.yx / 9.0 - t * vec2(0.034, 0.019), 0.0).b * 0.28;
    return fine ? h + textureLod(noisetex, p / 3.7 + t * vec2(-0.05, 0.06), 0.0).b * 0.10 : h;
}
vec3 waveNormal(vec2 p, float dist) {
    const float e = 0.09 * WAVE_SIZE;
    bool fine = dist < 48.0;                     // 最细的一层远处看不出来
    float h = waveHeight(p, fine), x = waveHeight(p + vec2(e, 0.0), fine), z = waveHeight(p + vec2(0.0, e), fine);
    float power = 0.55 * WATER_WAVES * WAVE_SIZE * (1.0 + rainStrength) / (1.0 + dist * 0.018);
    return normalize(vec3((h - x) / e * power * 0.35, 1.0, (h - z) / e * power * 0.35));
}

/** 水底的光纹：两层慢慢错开的噪声，差不多相等的地方连成亮线。 */
float ripples(vec2 p) {
    float t = frameTimeCounter;
    float a = textureLod(noisetex, p / 7.3 + t * vec2(0.021, 0.013), 0.0).b - textureLod(noisetex, p.yx / 8.1 - t * vec2(0.017, 0.024), 0.0).b;
    float b = textureLod(noisetex, p / 3.9 + t * vec2(-0.03, 0.02), 0.0).b - textureLod(noisetex, p.yx / 4.4 + t * vec2(0.02, 0.031), 0.0).b;
    return pow4(1.0 - min(abs(a) * 3.0, 1.0)) * 0.8 + pow4(1.0 - min(abs(b) * 3.0, 1.0)) * 0.4;
}

/** 光纹让这里亮多少倍。亮线之间会变暗，但再强也不会变成黑的。 */
float dapple(vec2 p, float power) { float m = 1.0 + (ripples(p) - 0.35) * power; return m < 1.0 ? 1.0 / (2.0 - m) : m; }

/** 水后面的实心东西在多深的地方。半分辨率那张图是画水以前存的；取附近四个里最远的，免得近处草叶边上被当成浅水。 */
float solidBehind(vec2 at) {
    vec4 z = textureGather(colortex4, at, 2);
    return max(max(z.x, z.y), max(z.z, z.w));
}

/** 在画面里找反射到的东西。找到返回 1。up 是朝上的方向，low 是最低多高才算：平的水面只会倒映比它高的东西，
    不比它高的是水面自己（远处几乎贴着水面看，差半个像素就会撞上），算进去的话会把水底当成倒影，还会一闪一闪。 */
float traceScreen(vec3 view, vec3 dir, float noise, vec3 up, float low, out vec2 hit) {
    float len = 0.35, t = len * (0.4 + noise * 0.6);
    vec2 shake = jitter() * 0.5;                // 深度图是抖动着画的，取的时候要跟着挪
    for (int i = 0; i < REFLECTION_STEPS; i++) {
        vec3 p = view + dir * t;
        if (p.z > -near) return 0.0;
        vec3 s = screenFromView(p);
        if (abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) return 0.0;
        float z = textureLod(depthtex0, s.xy + shake, 0.0).r;
        vec3 q = viewFromScreen(vec3(s.xy, z));
        float gap = q.z - p.z;                                                          // 大于 0：走到东西后面了
        if (gap > 0.0 && z > 0.56 && dot(q, up) > low) {
            if (gap > len * 1.6 + 0.6 || z >= 1.0) { if (z >= 1.0) return 0.0; }
            else {
                float a = t - len, b = t;                                               // 对半找准
                for (int k = 0; k < 4; k++) {
                    float m = (a + b) * 0.5;
                    s = screenFromView(view + dir * m);
                    q = viewFromScreen(vec3(s.xy, textureLod(depthtex0, s.xy + shake, 0.0).r));
                    if (q.z > (view + dir * m).z && dot(q, up) > low) b = m; else a = m;
                }
                s = screenFromView(view + dir * b);
                hit = s.xy + shake;
                vec2 e = min(s.xy, 1.0 - s.xy);
                return smoothstep(0.0, 0.06, min(e.x, e.y * 1.5));
            }
        }
        len *= 1.62;
        t += len;
    }
    return 0.0;
}

#ifdef DISTANT_HORIZONS
/** 倒影里的远山：近处没找到，就到远景的深度里接着找。 */
float traceDistant(vec3 view, vec3 dir, float noise, vec3 up, float low, out vec2 hit) {
    float len = 24.0, t = len * (0.5 + noise);
    vec2 shake = jitter() * 0.5;
    for (int i = 0; i < 12; i++) {
        vec3 p = view + dir * t, s = screenFromView(p);
        if (p.z > -near || abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) return 0.0;
        if (-p.z > distantDepth(dhDepthTex0, s.xy + shake) && dot(p * (distantDepth(dhDepthTex0, s.xy + shake) / -p.z), up) > low) {
            float a = t - len, b = t;
            for (int k = 0; k < 4; k++) {
                float m = (a + b) * 0.5;
                s = screenFromView(view + dir * m);
                if (-(view + dir * m).z > distantDepth(dhDepthTex0, s.xy + shake)) b = m; else a = m;
            }
            hit = s.xy + shake;
            vec2 e = min(s.xy, 1.0 - s.xy);
            return smoothstep(0.0, 0.06, min(e.x, e.y * 1.5));
        }
        len *= 1.45;
        t += len;
    }
    return 0.0;
}
#endif

vec3 skyWithClouds(vec3 dir) {
    vec3 c = skyColorAt(colortex6, dir, sunDir);
#ifdef SKY_LAYER
    // 云在画面里的话，直接借画面里那块云
    vec3 s = screenFromView(mat3(gbufferModelView) * vec3(dir.x, dir.y, dir.z) * 1000.0);
    if (dot(mat3(gbufferModelView) * dir, vec3(0.0, 0.0, -1.0)) > 0.05 && abs(s.x - 0.5) < 0.5 && abs(s.y - 0.5) < 0.5) {
        vec4 cloud = textureLod(colortex3, s.xy, 0.0);
        c = c * cloud.a + cloud.rgb;
    }
#endif
    return c;
}

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    float front = texelFetch(depthtex0, px, 0).r;
    vec2 at = uv - jitter() * 0.5;
    float noise = ign(gl_FragCoord.xy, frameCounter);
    vec3 c = texelFetch(colortex0, px, 0).rgb;
    vec3 eyeOffset = gbufferModelViewInverse[3].xyz;
    vec3 view = viewFromScreen(vec3(at, front));
    bool away = false;                          // 近处没有东西，但是有 Distant Horizons 画的远景
#ifdef DISTANT_HORIZONS
    if (front >= 1.0) { float d = texelFetch(dhDepthTex0, px, 0).r; if (d < 1.0) { away = true; view = viewFromDistant(vec3(at, d)); } }
#endif
    vec3 world = worldFromView(view);
    vec3 dir = normalize(world - eyeOffset);
    float dist = length(world);

    vec4 air = front < 0.56 ? vec4(0.0) : texelFetch(colortex8, px, 0);                         // 粒子和雨雪；手挡在它们前面
    float airDist = dot(air, vec4(1.0)) > 0.0 ? texelFetch(colortex9, px, 0).r : 0.0;
    bool airBehind = airDist > dist * 1.004 + 0.1 && front < 1.0;                                         // 隔着水面、玻璃看到的

    vec3 flatN;
    vec2 lm;
    int mat;
    float param;
    if ((front < 1.0 || away) && readSurface(texelFetch(colortex1, px, 0), flatN, lm, mat, param) && mat == M_WATER) {
        bool under = isEyeInWater == 1;
        vec3 n = flatN;
        if (abs(flatN.y) > 0.6) { n = waveNormal((world + cameraPosition).xz, dist); if (under) n = -n; }
        else if (dot(n, dir) > 0.0) n = -n;

        // 折射：水底稍微扭一扭
        vec2 bend = (mat3(gbufferModelView) * (n - vec3(0.0, sign(n.y), 0.0) * step(0.6, abs(flatN.y)))).xy * 0.22 * REFRACTION / (1.0 + dist * 0.10);
        vec2 to = clamp(uv + bend * vec2(viewHeight / viewWidth, 1.0), vec2(0.001), vec2(0.999));
        float there = textureLod(depthtex0, to, 0.0).r;
        if (away || there < 0.56 || -viewFromScreen(vec3(to, there)).z < -view.z * 0.9 - 0.3) to = uv;       // 扭到前面的东西上去了，不算
        vec3 behind = textureLod(colortex0, to, 0.0).rgb;
        if (airBehind) behind = behind * (1.0 - air.a) + air.rgb;
        float bottom = solidBehind(to);
#ifdef DISTANT_HORIZONS
        if (bottom > 5000.0) bottom = distantDepth(dhDepthTex1, to);                    // 水底是远景
#endif
        float beyond = max(bottom / max(-view.z, 0.01), 1.0), through = length(view) * (beyond - 1.0);
        float open = lm.y * lm.y;
        vec3 fill = (skyLight * 0.62 * open + lightColor * 0.30 * open * saturate(lightDir.y) + torchLight(lm.x, plainLamp()) * 0.25 + caveLight()) * WATER_TINT * 3.4;
#ifdef CAUSTICS
        float ripple = 1.5 * CAUSTICS_STRENGTH * saturate(through * 0.8) * exp(-through * 0.10) * open * saturate(luma(lightColor) * 1.5) * saturate(lightDir.y * 3.0);       // 阳光穿过水波，在水底晃动的光纹
        if (ripple > 0.03) behind *= dapple((world * beyond + cameraPosition).xz + lightDir.xz / max(lightDir.y, 0.25) * through * 0.7, ripple);
#endif
        if (!under) {
            vec3 lose = exp(-WATER_LOSE / WATER_CLARITY * min(through, 60.0) * 1.25);
            behind = behind * lose + fill * (1.0 - lose);
        }

        float cosV = saturate(-dot(dir, n));
        float f = under ? smoothstep(0.62, 0.42, cosV) : min((0.02 + 0.98 * pow(1.0 - cosV, 5.0)) * REFLECTION_STRENGTH, 1.0);
        vec3 r = reflect(dir, n);
        if (!under) r.y = abs(r.y);
        vec3 mirror = under ? fill * 2.0 : skyWithClouds(r) * mix(0.03, 1.0, open);
#ifdef WATER_REFLECTIONS
        vec2 hit;
        vec3 up = gbufferModelView[1].xyz;
        float low = under || abs(flatN.y) < 0.6 ? -1e9 : dot(view, up) + 0.02 + dist * 0.0015;
        float got = f > 0.055 ? traceScreen(view, mat3(gbufferModelView) * r, noise, up, low, hit) : 0.0;             // 低头看水时倒影淡到看不见，不找了
#ifdef DISTANT_HORIZONS
        if (got <= 0.0 && f > 0.055 && !under) got = traceDistant(view, mat3(gbufferModelView) * r, noise, up, low, hit);
#endif
        if (got > 0.0) mirror = mix(mirror, textureLod(colortex0, hit, 0.0).rgb, got * smoothstep(0.055, 0.09, f));
#endif
        float shadow = 1.0;
#ifdef SHADOWS
        if (!under && lm.y > 0.02) {                                                    // 只用来决定有没有太阳的反光，取一次就够
            vec3 p = shadowSpace(world);
            shadow = max(abs(p.x), abs(p.y)) > 0.97 ? 1.0 : textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5 - vec3(0.0, 0.0, 0.0004), 0.0);
        }
#endif
        c = mix(behind, mirror, f);
        if (!under) c += min(lightColor * specular(n, dir, lightDir, 0.085) * shadow * open * 0.55 * SUN_GLITTER, vec3(24.0));
        float rim = saturate(1.0 - through * 2.6) * step(0.6, abs(flatN.y)) * (under || away ? 0.0 : 1.0);          // 岸边一圈浅浅的水沫
        c = mix(c, (skyLight + lightColor * shadow * 0.5) * open * 0.30, min(rim * rim * 0.45 * FOAM, 1.0));
        if (!under) { vec4 fog = fogAt(skyBase(colortex6, dir, sunDir), dist, dir, outside, lm.y, rainStrength, lightDir, lightColor, skyLight); if (!away) fog.a = max(fog.a, bareRim(world, px)); c = veil(c, fog); }
    } else if (airBehind) c = c * (1.0 - air.a * 0.5) + air.rgb * 0.5;                           // 玻璃、冰：不知道有多透，取一半

#ifdef CLOUD_BEAMS
    if (isEyeInWater == 0 && (front < 1.0 || away)) {                       // 天空的光柱已经和云一起画了
#elif defined LIGHT_SHAFTS
    if (isEyeInWater == 0) {
#endif
#ifdef LIGHT_SHAFTS
        float mu = dot(dir, lightDir);
        float lit = textureLod(colortex4, uv, 0.0).y;
        c += lightColor * lit * dustPhase(mu) * shaftPower;
    }
#endif
    if (isEyeInWater == 1) {                    // 在水下
        air.rgb *= exp(-WATER_LOSE / UNDERWATER_CLARITY * airDist * 0.55);
        float d = front >= 1.0 ? 60.0 : dist;
#ifdef CAUSTICS
        if (front < 1.0 && front > 0.56 && mat != M_WATER)                              // 光纹照在水底和水里的东西上
            c *= dapple((world + cameraPosition).xz + lightDir.xz / max(lightDir.y, 0.25) * 2.0, 1.5 * CAUSTICS_STRENGTH * exp(-dist * 0.07) * lm.y * saturate(luma(lightColor) * 1.5) * saturate(lightDir.y * 3.0));
#endif
        vec3 lose = exp(-WATER_LOSE / UNDERWATER_CLARITY * (d * 0.55 + 1.5));                 // 近处也带一点水的颜色
        vec3 fill = (skyLight * 0.8 + lightColor * (0.35 + 1.2 * phaseMie(dot(dir, lightDir), 0.6))) * WATER_TINT * 3.4 * (0.08 + 0.92 * outside);
        c = c * lose + fill * (1.0 - lose);
#ifdef LIGHT_SHAFTS
        c += lightColor * WATER_TINT * textureLod(colortex4, uv, 0.0).y * 2.2 * outside;
#endif
    } else if (isEyeInWater == 2) c = mix(c, vec3(2.4, 0.55, 0.08), 1.0 - exp(-dist * 1.6));
    if (!airBehind) c = c * (1.0 - air.a) + air.rgb;
#if EDGE_LINES > 0
    if (front > 0.56) {                         // 描边：和左右、上下比远近，断开的地方画线。在抗锯齿之前画，线才不会抖
        float z = -view.z, wide = 1.0 + viewHeight / 1600.0;
        vec2 e = wide / vec2(viewWidth, viewHeight);
        vec4 around = vec4(textureLod(depthtex0, uv + vec2(e.x, 0.0), 0.0).r, textureLod(depthtex0, uv - vec2(e.x, 0.0), 0.0).r, textureLod(depthtex0, uv + vec2(0.0, e.y), 0.0).r, textureLod(depthtex0, uv - vec2(0.0, e.y), 0.0).r);
        vec4 far4 = vec4(viewDepth(around.x), viewDepth(around.y), viewDepth(around.z), viewDepth(around.w));
        float bump = max(far4.x + far4.y - 2.0 * viewDepth(front), far4.z + far4.w - 2.0 * viewDepth(front));
        float line = front >= 1.0 ? 0.0 : smoothstep(0.02, 0.05, bump / z) * smoothstep(120.0, 60.0, z);
        if (mat == M_PLANT || mat == M_LEAF) line *= 0.12;                                       // 花草树叶处处是缝，全描就糊成一团黑
#if EDGE_LINES == 1
        c *= 1.0 - 0.88 * line;
#else
        c += (c * 1.2 + luma(skyLight) * 0.25 + 0.02) * line;
#endif
    }
#endif
    if (blindness > 0.0) c *= 1.0 - blindness * smoothstep(1.0, 5.0, dist);
    color = vec4(max(c, vec3(0.0)), 1.0);
}
