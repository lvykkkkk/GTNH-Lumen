#include "/lib/common.glsl"
uniform vec3 sunPosition;
out vec2 uv;
flat out vec3 sunDir;
void main() {
    uv = gl_MultiTexCoord0.xy;
    sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    gl_Position = ftransform();
}
