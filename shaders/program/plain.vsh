#include "/lib/common.glsl"
out vec2 uv, lm, corner;
out vec3 way;                   // 天上的东西在哪个方向
out vec4 tint;
uniform int currentRenderedItemId;
invariant gl_Position;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color;
    way = mat3(gbufferModelViewInverse) * (gl_ModelViewMatrix * gl_Vertex).xyz;
    corner = vec2(gl_VertexID % 4 == 1 || gl_VertexID % 4 == 2, gl_VertexID % 4 >= 2) * 2.0 - 1.0;            // 四边形的四个角，画圆的星星用
#if defined SKY && !defined OTHER
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    return;
#endif
    gl_Position = ftransform();
    if (currentRenderedItemId != 20001) gl_Position.xy += jitter() * gl_Position.w;
}
