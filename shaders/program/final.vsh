#include "/lib/common.glsl"
#include "/lib/expose.glsl"
uniform sampler2D depthtex0, colortex3;
#include "/lib/blocks.glsl"
#include "/lib/distant.glsl"
out vec2 uv;
flat out float expose;
#if COMPARE_VIEW == 1            // 左右对比时不查调色表，自己算。plainExpose 是左半边用的
flat out float plainExpose, lush, fading;
#endif
flat out vec2 wideShape;        // 矫正广角变形要用的两个数
flat out vec2 facing;           // 现在看着哪边，整圈是 1
flat out vec3 rush;             // 速度线：往画面上哪一点飞、有多快
flat out float hurt;            // 受伤发红有多重，跟着心跳变
uniform float low_health, run_x, run_y, run_z;        // 在 shaders.properties 里算好的
flat out vec4 sunSpot;          // 太阳在画面里的位置、露出来多少、有多低（低的时候偏金）
#if DOF_MODE == 0 && MOTION_BLUR > 0
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
flat out float still;           // 1：镜头和上一帧比一点没动
#endif
void main() {
    uv = gl_MultiTexCoord0.xy;
    expose = exposure(EXPOSURE, EYE_ADAPT, EYE_LIMIT, NIGHT_VISION);
#if COMPARE_VIEW == 1
    plainExpose = exposure(1.0, 1.0, 1.0, 1.0);
    lush = lushNow();
    fading = fadingNow();
#endif
    vec3 front = -gbufferModelViewInverse[2].xyz;
    facing = vec2(atan(front.x, -front.z), asin(clamp(front.y, -1.0, 1.0))) / 6.2831853;
    wideShape = vec2(1.0);
    if (WIDE_FIX > 0.0) {
        float side = 1.0 / gbufferProjection[0].x, c = 1.0 / sqrt(1.0 + side * side);                  // 画面边上那条视线偏开多少
        wideShape = vec2((WIDE_FIX + 1.0) * side * c / (WIDE_FIX + c), side);
    }
    rush = vec3(0.5, 0.5, 0.0);
    if (SPEED_LINES > 0.0) {
        vec3 go = vec3(run_x, run_y, run_z), v = mat3(gbufferModelView) * go;
        float speed = length(go);
        if (speed > 8.0) {                                                                            // 往侧面、往下走时，那一点在画面外面，拉回到边上不远的地方
            vec2 to = v.xy / max(-v.z, 0.15 * speed) * vec2(gbufferProjection[0].x * viewWidth / viewHeight, gbufferProjection[1].y);
            to *= min(1.0, 2.2 / max(length(to), 1e-3));
            rush = vec3(to * vec2(viewHeight / viewWidth, 1.0) * 0.5 + 0.5, smoothstep(8.0, 26.0, speed) * smoothstep(0.70, 0.30, v.z / speed) * SPEED_LINES);             // 倒着飞没有
        }
    }
    hurt = 0.0;
    if (HURT_EDGE > 0.0 && low_health > 0.001) {
        float t = hourly(vec2(4800.0, 0.0)).x, one = smoothstep(0.0, 0.06, t) * exp(-7.0 * max(t - 0.06, 0.0)), two = smoothstep(0.27, 0.33, t) * exp(-6.0 * max(t - 0.33, 0.0));            // 一分钟八十下，每下两声：一重一轻
        hurt = low_health * (0.32 + 0.68 * max(one, 0.65 * two)) * HURT_EDGE;
    }
    sunSpot = vec4(0.0);
#if !defined NETHER && !defined END && !defined TWILIGHT
    float up = dot(normalize(sunPosition), gbufferModelView[1].xyz);
#ifndef OTHER
    if ((SUN_STAR > 0.0 || LENS_FLARE > 0.0 || LENS_DIRT > 0.0) && sunPosition.z < 0.0 && rain_gather < 0.95) {
        vec2 at = screenFromView(sunPosition).xy;
        if (abs(at.x - 0.5) < 0.56 && abs(at.y - 0.5) < 0.56) {
            // 太阳那一小片里有多少没被挡住：看深度，也看云
            float open = 0.0;
            for (int i = 0; i < 20; i++) {
                float a = float(i) * 2.39996, r = 0.013 * SUN_SIZE * sqrt((float(i) + 0.5) / 20.0);
                vec2 p = at + vec2(cos(a) * viewHeight / viewWidth, sin(a)) * r;
                if (abs(p.x - 0.5) < 0.5 && abs(p.y - 0.5) < 0.5) {
                    float d = textureLod(depthtex0, p, 0.0).r;
#ifdef DISTANT_HORIZONS
                    d = min(d, textureLod(dhDepthTex0, p, 0.0).r);
#endif
                    open += step(1.0, d);
                }
            }
            open *= 0.05;
#ifdef CLOUDS
#ifdef FRESH_CLOUDS
            float clear = blocksBehind(clamp(at, 0.001, 0.999)).a;
#else
            float clear = textureLod(colortex3, clamp(at, 0.001, 0.999), 0.0).a;
#endif
            if (clear >= 0.0) open *= clear;                      // 负的是还没画过的
#endif
            vec2 edge = 0.56 - abs(at - 0.5);
            sunSpot = vec4(at, open * (1.0 - rain_gather) * smoothstep(-0.03, 0.02, up) * smoothstep(0.0, 0.06, min(edge.x, edge.y)), 1.0 - smoothstep(0.05, 0.35, up));
        }
    }
#endif
#endif
#if DOF_MODE == 0 && MOTION_BLUR > 0
    still = cameraPosition == previousCameraPosition && gbufferPreviousModelView == gbufferModelView && gbufferPreviousProjection == gbufferProjection ? 1.0 : 0.0;
#endif
    gl_Position = ftransform();
}
