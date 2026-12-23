// 水、玻璃这些半透明的东西
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
layout(r32ui) uniform writeonly uimage3D voxel_img;
uniform sampler2D gtexture;
attribute vec2 mc_midTexCoord;
#endif
attribute vec4 mc_Entity;
attribute vec4 at_midBlock;
uniform sampler2D colortex6;
out vec2 uv, lm;
out vec4 tint;
out vec3 world;
flat out vec3 normal;
flat out int mat;
flat out float stained;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color;
    normal = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    mat = int(mc_Entity.x + 0.5) == 10010 ? M_WATER : max(at_midBlock.w, 0.0) > 0.5 || lm.x > 0.985 ? M_GLOW : M_BLOCK;
    stained = int(mc_Entity.x + 0.5) == 10060 ? 1.0 : 0.0;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    world = (gbufferModelViewInverse * view).xyz;
#ifdef COLORED_LIGHT
    int id = int(mc_Entity.x + 0.5), level = int(at_midBlock.w + 0.5);
    if ((gl_VertexID & 3) == 0 && id != 10010 && (level > 0 || id == 10060)) {
        vec3 p = world + at_midBlock.xyz / 64.0;
        if (nearEnough(p)) {
            vec3 c = toLinear(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb);
            imageStore(voxel_img, voxelCell(p), uvec4(level > 0 ? packVoxel(false, level, lampColor(id, c)) : packGlass(glassColor(c))));
        }
    }
#endif
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy += jitter() * gl_Position.w;
}
