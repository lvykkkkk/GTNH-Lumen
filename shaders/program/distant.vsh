// 远景地形和远处的水。和近处一样只记下材质，光照留到后面统一算
#extension GL_ARB_cull_distance : enable
#include "/lib/common.glsl"
out float gl_CullDistance[1];
out vec3 place, tint;
out vec2 lm;
flat out vec2 surface;
flat out float seeThrough;
flat out int kind;
flat out float firm;                // 是不是云杉这样一年到头都绿的树
#include "/lib/season.glsl"
void main() {
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    place = (gbufferModelViewInverse * view).xyz;
    lm = saturate((gl_MultiTexCoord1.xy - 0.03125) * 1.0667);
    tint = toLinear(gl_Color.rgb);
    seeThrough = gl_Color.a;
    int mat = M_BLOCK;
    float param = 0.0;
    kind = dhMaterialId;
    firm = 0.0;
#ifdef WATER
    if (kind == DH_BLOCK_WATER) mat = M_WATER;
#else
    if (kind == DH_BLOCK_LEAVES) { mat = M_LEAF; firm = evergreen(gl_Color.rgb); }
    else if (kind == DH_BLOCK_LAVA) mat = M_LAVA;
    else if (kind == DH_BLOCK_ILLUMINATED) { mat = M_GLOW; param = 0.8; }
#endif
    surface.x = pack2(octEncode(gl_Normal));
    surface.y = surfaceTag(surface.x, mat, param);
    gl_CullDistance[0] = length(place.xz) - (far - 20.0);           // 近处有真的地形，整块都在里面的就不画。留二十格重叠，接缝处才不会漏
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy += jitter() * gl_Position.w;
}
