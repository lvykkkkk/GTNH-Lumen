// 不透明的地形：只记下材质，光照留到 deferred1 统一算
#include "/lib/common.glsl"
#include "/lib/wave.glsl"
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
layout(r32ui) uniform writeonly uimage3D voxel_img;
#endif
uniform sampler2D gtexture;

attribute vec4 mc_Entity;
attribute vec2 mc_midTexCoord;
attribute vec4 at_midBlock;

out vec2 uv, lm;
out vec3 tint;
flat out vec2 surface;              // 打包好的法线、材质
flat out vec4 sprite;               // 贴图在图集里的中心、半宽
out vec3 place;
flat out vec4 light;                // 太阳或月亮的方向，立体贴图算凹处的影子用；最后一个数是贴图缩小了几级
uniform vec3 shadowLightPosition;

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color.rgb;
    int id = int(mc_Entity.x + 0.5);
    vec3 n = gl_Normal;
    float shine = max(at_midBlock.w, 0.0) / 15.0;       // 方块自己有多亮，模组的灯也有
    int mat = M_BLOCK;
    float param = 0.0;

    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    vec3 world = (gbufferModelViewInverse * view).xyz;
#ifdef COLORED_LIGHT
    if ((gl_VertexID & 3) == 0) {                           // 每个面记一次就够
        vec3 p = world + at_midBlock.xyz / 64.0;
        int level = int(at_midBlock.w + 0.5);
#ifdef CUTOUT
        const bool solid = false;
#else
        bool solid = all(greaterThan(abs(at_midBlock.xyz), vec3(31.0)));        // 顶点在方块的角上，是个整方块
#endif
        if ((level > 0 || solid) && nearEnough(p)) imageStore(voxel_img, voxelCell(p), uvec4(packVoxel(solid, level, level > 0 ? lampColor(id, toLinear(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb)) : vec3(0.0))));
    }
#endif
    vec3 move = sway(id, world + cameraPosition, at_midBlock.xyz / 64.0, uv.y < mc_midTexCoord.y, lm.y);

    if (id >= 10001 && id <= 10003) {
        mat = M_PLANT;
        n = vec3(0.0, 1.0, 0.0);
        bool top = uv.y < mc_midTexCoord.y;
        tint *= mix(1.0, id == 10003 ? (top ? 1.12 : 0.92) : id == 10002 ? (top ? 0.92 : 0.55) : (top ? 1.10 : 0.55), ROOT_SHADE);        // 根部暗，梢头亮，一片花田才有层次
    } else if (id == 10006) { mat = M_PLANT; n = vec3(0.0, 1.0, 0.0); }
    else if (id == 10004 || id == 10005) mat = M_LEAF;
    else if (id == 10011 || id == 10012) mat = M_LAVA;
    else if (id == 10040) { mat = M_METAL; param = 0.55; }
    else if (id == 10041) { mat = M_METAL; param = 0.30; }
    if (id >= 10020 && id < 10030) { mat = M_GLOW; param = id == 10021 ? 0.8 : id == 10023 ? 0.45 : 1.0; }
#if defined GLOWING_ORES || MODE == 1
    else if (id == 10030) { mat = M_GLOW; param = 0.12 * ORE_GLOW; }
#endif
    else if (shine > 0.05 && mat != M_LAVA && mat != M_PLANT && mat != M_LEAF) { mat = M_GLOW; param = 0.15 + 0.6 * shine; }
    if (lm.x > 0.985 && mat != M_LAVA) { mat = M_GLOW; param = 0.9; }                 // 机器上本来就按最亮画的那一层

    sprite = vec4(mc_midTexCoord, abs(uv - mc_midTexCoord));
    if (mat != M_BLOCK && mat != M_METAL) sprite.z = 0.0;                         // 只有普通方块和金属做凹凸
    place = world;
    light = vec4(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition), float(textureQueryLevels(gtexture) - 1));
    surface.x = pack2(octEncode(n));
    surface.y = surfaceTag(surface.x, mat, param);
    gl_Position = gl_ProjectionMatrix * (view + vec4(mat3(gbufferModelView) * move, 0.0));
    gl_Position.xy += jitter() * gl_Position.w;
}
