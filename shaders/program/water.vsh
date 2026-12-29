// 水、玻璃这些半透明的东西
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
#include "/lib/clouds.glsl"
#include "/lib/ridge.glsl"
#include "/lib/water.glsl"
#include "/lib/ore.glsl"
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
layout(r32ui) uniform writeonly uimage3D voxel_img;
uniform sampler2D gtexture;
attribute vec2 mc_midTexCoord;
#endif
attribute vec4 mc_Entity;
attribute vec4 at_midBlock;
uniform sampler2D colortex6;
uniform float rain_wind;
out vec2 uv, lm;
out vec4 tint;
out vec3 world;
flat out vec3 normal;
flat out int mat;
flat out float stained;
flat out float power;                           // 自己发多少光
out float sunny;                                // 云有没有挡住太阳，1 是没有
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color;
    normal = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    mat = int(mc_Entity.x + 0.5) == 10010 ? M_WATER : max(at_midBlock.w, 0.0) > 0.5 || lm.x > 0.985 ? M_GLOW : M_BLOCK;
    stained = int(mc_Entity.x + 0.5) == 10060 ? 1.0 : int(mc_Entity.x + 0.5) == 10034 ? 0.25 : int(mc_Entity.x + 0.5) == 10014 ? -1.0 : 0.0;               // 0.25 是冰，-1 是石油这类浓稠的液体
    power = int(mc_Entity.x + 0.5) == 10025 ? 0.6 * PORTAL_GLOW : 0.6;
#if defined GLOWING_ORES || MODE == 1
    if (int(mc_Entity.x + 0.5) == 10031) { mat = M_GLOW; power = oreGlow(lm, (gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz + cameraPosition + at_midBlock.xyz / 64.0); }                    // 石头和矿点分两层画的矿石，只有矿点发光
#endif
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    world = (gbufferModelViewInverse * view).xyz;
    if (WATER_SWELL > 0.0 && mat == M_WATER) {
        // 每个顶点只看自己在世界的哪里，挨着的几块水算出来一样，不会裂开。正好在格子边上的不动，瀑布上下两格才接得上；不满一格的水按高低少动一些
        float high = fract(world.y + cameraPosition.y), rise = min(swell(floor((world + cameraPosition).xz * 8.0 + 0.5) / 8.0, length(world), rain_wind).x, SWELL_MOST) * saturate(min(high * 2.0, (1.0 - high) * 9.0));
        world.y += rise;
        view.xyz += gbufferModelView[1].xyz * rise;
    }
#ifdef COLORED_LIGHT
    int id = int(mc_Entity.x + 0.5), level = int(at_midBlock.w + 0.5);
    if ((gl_VertexID & 3) == 0 && id != 10010 && id != 10014 && (level > 0 || id == 10060)) {
        vec3 p = world + at_midBlock.xyz / 64.0;
        if (nearEnough(p)) {
            vec3 c = toLinear(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb);
            imageStore(voxel_img, voxelCell(p), uvec4(level > 0 ? packVoxel(false, level, lampColor(id, c)) : packGlass(glassColor(c))));
        }
    }
#endif
#ifdef COLORED_LIGHT
    if ((gl_VertexID & 3) == 0 && id == 10014 && nearEnough(world + at_midBlock.xyz / 64.0)) imageStore(voxel_img, voxelCell(world + at_midBlock.xyz / 64.0), uvec4(packThick(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb)));               // 人泡在里面时用（water2.vsh）
#endif
#if SPAWN_MARKS > 0 && defined COLORED_LIGHT
    if ((gl_VertexID & 3) == 0 && id == 10010 && nearEnough(world + at_midBlock.xyz / 64.0)) imageStore(voxel_img, voxelCell(world + at_midBlock.xyz / 64.0), uvec4(packWater()));               // 水底不刷怪，marks.glsl 要知道哪里有水
#endif
    vec3 sunShine, moonShine;
    frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
    sunny = mat == M_WATER ? 1.0 : ridgeLit(world);
#ifdef CLOUDS
    if (mat != M_WATER && lm.y > 0.02) sunny *= cloudShadow(world + cameraPosition, lightDir);             // 云影很大，每个顶点查一次就够
#endif
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy += jitter() * gl_Position.w;
}
