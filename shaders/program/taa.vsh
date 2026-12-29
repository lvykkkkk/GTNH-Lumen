#include "/lib/common.glsl"
#include "/lib/pool.glsl"
#ifdef FRESH_CLOUDS
#include "/lib/cloudrun.glsl"
uniform float frameTime, rain_gather;
flat out vec2 drift;                 // 方块云这一帧飘了多远
flat out float height;               // 人比云底高多少
flat out float crowded;              // 1：这一帧要细算的小格太多，edges.csh 的组数装不下，近处的云也粗一些算
#endif
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
out vec2 uv;
out vec3 ray;                        // 前两个数是视线往右、往上偏多少，第三个是它和光的方向的点积（还没除以长度）。都是直的，在四个角算好就行
flat out vec3 beam;                  // 光柱多亮、什么颜色。是负的就是整张画面都由 water2 画好了
flat out float still;                // 1：镜头和上一帧比一点没动
void main() {
    uv = gl_MultiTexCoord0.xy;
    vec2 ndc = (uv - jitter() * 0.5) * 2.0 - 1.0;
    ray.xy = vec2(gbufferProjectionInverse[0].x * ndc.x + gbufferProjectionInverse[3].x, gbufferProjectionInverse[1].y * ndc.y + gbufferProjectionInverse[3].y) / -gbufferProjectionInverse[3].z;
    ray.z = dot(mat3(gbufferModelViewInverse) * vec3(ray.xy, -1.0), poolFrame(1).xyz);
    beam = poolFrame(8).x > 0.5 ? vec3(-1.0) : poolFrame(2).rgb * poolFrame(1).w;
    still = cameraPosition == previousCameraPosition && gbufferPreviousModelView == gbufferModelView && gbufferPreviousProjection == gbufferProjection ? 1.0 : 0.0;
#ifdef FRESH_CLOUDS
    drift = cloudRun() * frameTime;
#ifdef BLOCKS_HALF
    vec2 share = vec2(0.29, 0.28);
#else
    vec2 share = vec2(0.57, 0.55);
#endif
    ivec2 crew = ivec2(ceil(vec2(viewWidth, viewHeight) * share / 8.0)), jobs = ivec2(texelFetch(notes_at, ivec2(BLOCK_NOTES, 0), 0).r, texelFetch(notes_at, ivec2(BLOCK_NOTES + 1, 0), 0).r);
    crowded = (jobs.x + 7) / 8 + (jobs.y + 15) / 16 > crew.x * crew.y ? 1.0 : 0.0;              // 和 edges.csh 里一样
    height = cameraPosition.y - CLOUD_HEIGHT - DAY_LOW + (rain_gather > 0.0 ? 60.0 : 0.0);
#endif
    gl_Position = ftransform();
}
