#include "/lib/common.glsl"
#include "/lib/pool.glsl"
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
    gl_Position = ftransform();
}
