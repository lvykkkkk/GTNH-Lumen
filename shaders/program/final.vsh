#include "/lib/common.glsl"
uniform ivec2 eyeBrightnessSmooth;
uniform float nightVision, rain_gather;
uniform vec3 sunPosition;
uniform sampler2D depthtex0, colortex3;
#include "/lib/distant.glsl"
out vec2 uv;
flat out float expose;
flat out vec4 sunSpot;          // 太阳在画面里的位置、露出来多少、有多低（低的时候偏金）
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec2 e = saturate(vec2(eyeBrightnessSmooth) / 240.0);
    float bright = max(e.y * e.y, e.x * 0.35);
    expose = EXPOSURE * LOOK_EXPOSURE * mix(mix(1.0, 1.55, EYE_ADAPT), 0.98, sqrt(bright)) * (1.0 + nightVision * 2.5);      // 进屋、下矿时眼睛慢慢适应
    sunSpot = vec4(0.0);
#if !defined NETHER && !defined END && !defined TWILIGHT
    float up = dot(normalize(sunPosition), gbufferModelView[1].xyz);
    expose *= 1.0 - 0.13 * EYE_ADAPT * e.y * smoothstep(0.05, 0.40, up) * (1.0 - rain_gather);       // 大太阳底下眯起眼睛，亮处不刺眼，影子也更沉
#ifndef OTHER
    if ((SUN_STAR > 0.0 || LENS_FLARE > 0.0) && sunPosition.z < 0.0 && rain_gather < 0.95) {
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
            open *= textureLod(colortex3, clamp(at, 0.001, 0.999), 0.0).a;
#endif
            vec2 edge = 0.56 - abs(at - 0.5);
            sunSpot = vec4(at, open * (1.0 - rain_gather) * smoothstep(-0.03, 0.02, up) * smoothstep(0.0, 0.06, min(edge.x, edge.y)), 1.0 - smoothstep(0.05, 0.35, up));
        }
    }
#endif
#endif
    gl_Position = ftransform();
}
