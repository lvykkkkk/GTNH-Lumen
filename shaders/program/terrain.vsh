// 不透明的地形：只记下材质，光照留到 deferred1 统一算
#include "/lib/common.glsl"
#include "/lib/wave.glsl"
#include "/lib/ore.glsl"
#include "/lib/marks.glsl"
#ifdef COLORED_LIGHT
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
#ifndef CUTOUT
out float whole;                    // 这个面是不是铺满方块的一整面：四个角都在方块的角上，处处才是 1
#endif
flat out int what;                  // block.properties 里的编号
#ifdef SEASONAL
flat out vec4 rest;                 // 这个季节草木的颜色怎么改，见 season.glsl 的 seasonShift
flat out vec3 flower;
/** 这片叶子长在哪棵树上：两格以内最近的树干。树叶不算实心方块，附近记下来的实心方块就是树干；碰巧是山坡、墙也不要紧，差不了两格。有了它，一整棵树才是一个颜色。 */
vec2 trunkOf(vec3 p) {
#ifdef COLORED_LIGHT
    if (nearEnough(p)) {
        vec2 to = vec2(0.0);
        float best = 9.0;
        for (int i = 0; i < 25; i++) {
            vec3 q = vec3(float(i % 5) - 2.0, -1.0, float(i / 5) - 2.0);
            float d = dot(q.xz, q.xz);
            if (d < best && (texelFetch(voxel_at, voxelCell(p + q), 0).r & 1u) != 0u) { best = d; to = q.xz; }
        }
        vec3 e = abs(p) / (vec3(VOX) * 0.5);
        return p.xz + to * (1.0 - smoothstep(0.75, 0.95, max(e.x, max(e.y, e.z))));                       // 快到记录范围的边上时慢慢换回按位置算，颜色不会一下子变
    }
#endif
    return p.xz;
}
#endif
#ifdef MARKED
out float ground;                   // 1 是怪物站得住的地面，四个角都是 1 才算
#ifdef COLORED_LIGHT
/** 上面是不是水：水里不刷怪。水面由 water.vsh 记在格子里。 */
bool drowned(vec3 p) {
    for (int i = 1; i < 24; i++) {
        vec3 q = p + vec3(0.0, float(i), 0.0);
        if (!nearEnough(q)) return false;
        uint v = texelFetch(voxel_at, voxelCell(q), 0).r;
        if (isWater(v)) return true;
        if ((v & 1u) != 0u) return false;
    }
    return false;
}
#endif
#endif
uniform vec3 shadowLightPosition;

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color.rgb;
    int id = int(mc_Entity.x + 0.5);
    what = id;
    vec3 n = gl_Normal;
    float shine = max(at_midBlock.w, 0.0) / 15.0;       // 方块自己有多亮，模组的灯也有
    int mat = M_BLOCK;
    float param = 0.0;
    bool corner = all(greaterThan(abs(at_midBlock.xyz), vec3(31.0)));          // 顶点在方块的角上
#ifndef CUTOUT
    whole = corner ? 1.0 : 0.0;
#endif

    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    vec3 world = (gbufferModelViewInverse * view).xyz;
#ifdef COLORED_LIGHT
    if ((gl_VertexID & 3) == 0) {                           // 每个面记一次就够
        vec3 p = world + at_midBlock.xyz / 64.0;
        int level = int(at_midBlock.w + 0.5);
#ifdef CUTOUT
        const bool solid = false;
#else
        bool solid = corner;                                                    // 是个整方块
#endif
        if (id == 10007 && nearEnough(p)) imageStore(voxel_img, voxelCell(p), uvec4(packStalk()));
        else if ((level > 0 || solid) && nearEnough(p)) imageStore(voxel_img, voxelCell(p), uvec4(packVoxel(solid, level, level > 0 ? lampColor(id, toLinear(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb)) : vec3(0.0))));
    }
#endif
    vec3 move = sway(id, world + cameraPosition, at_midBlock.xyz / 64.0, uv.y < mc_midTexCoord.y, lm.y, gl_Color.rgb);
    if (GUSTS > 1.0 && id >= 10001 && id <= 10003) tint *= 1.0 + 0.22 * (GUSTS - 1.0) * (gust(world.xz + cameraPosition.xz + at_midBlock.xz / 64.0) - 0.55) * smoothstep(0.3, 0.8, lm.y);             // 风把草压弯的地方亮一点，波才看得清

    if (id >= 10001 && id <= 10003) {
        mat = M_PLANT;
        n = vec3(0.0, 1.0, 0.0);
        bool top = uv.y < mc_midTexCoord.y;
        tint *= mix(1.0, id == 10003 ? (top ? 1.12 : 0.92) : id == 10002 ? (top ? 0.92 : 0.55) : (top ? 1.10 : 0.55), ROOT_SHADE);        // 根部暗，梢头亮，一片花田才有层次
    } else if (id == 10007) {                                                 // 甘蔗、竹子：整根从下往上慢慢变亮，不是每节各来一遍
        mat = M_PLANT;
        n = vec3(0.0, 1.0, 0.0);
        float sure, h = stalkHeight(world + at_midBlock.xyz / 64.0, at_midBlock.xyz / 64.0, sure);
        tint *= mix(1.0, mix(0.88, 0.50 + 0.62 * (1.0 - exp(-0.75 * max(h, 0.0))), sure), ROOT_SHADE);
        param = 1.0;                                                          // 记下来：上面还压着一节的不积雪，不然每一节顶上都有一道白
#ifdef COLORED_LIGHT
        vec3 over = world + at_midBlock.xyz / 64.0 + vec3(0.0, 1.0, 0.0);
        if (nearEnough(over) && !isStalk(texelFetch(voxel_at, voxelCell(over), 0).r)) param = 0.0;
#endif
    } else if (id == 10006) { mat = M_PLANT; n = vec3(0.0, 1.0, 0.0); }
    else if (id == 10004 || id == 10005) mat = M_LEAF;
    else if (id == 10011 || id == 10012) mat = M_LAVA;
    else if (id == 10040) { mat = M_METAL; param = 0.55; }
    else if (id == 10041) { mat = M_METAL; param = 0.30; }
    if (id >= 10020 && id < 10030) { mat = M_GLOW; param = id == 10021 ? 0.8 : id == 10023 ? min(0.45 * REDSTONE_GLOW, 1.0) : id == 10025 ? min(PORTAL_GLOW, 1.0) : 1.0; }
#if defined GLOWING_ORES || MODE == 1
    else if (id == 10030) { mat = M_GLOW; param = oreGlow(lm, world + cameraPosition + at_midBlock.xyz / 64.0); }
#endif
    else if (shine > 0.05 && mat != M_LAVA && mat != M_PLANT && mat != M_LEAF) { mat = M_GLOW; param = 0.15 + 0.6 * shine; }
    if (REDSTONE_GLOW > 1.0 && (id == 10032 || id == 10033)) {                         // 红石线的颜色就是信号有多强：没通电是 0.3，满格是 1
        float on = id == 10033 ? 0.6 : smoothstep(0.36, 1.0, gl_Color.r);
        if (on > 0.03) { mat = M_GLOW; param = min(0.35 * (REDSTONE_GLOW - 1.0) * on, 1.0); }
    }
    if (lm.x > 0.985 && mat != M_LAVA) { mat = M_GLOW; param = 0.9; }                 // 机器上本来就按最亮画的那一层

    sprite = vec4(mc_midTexCoord, abs(uv - mc_midTexCoord));
    if (mat != M_BLOCK && mat != M_METAL) sprite.z = 0.0;                         // 只有普通方块和金属做凹凸
#ifdef ORE_PULSE
    if (id == 10030) sprite.w = param;                                            // 材质里只记得下 31 档亮度，慢慢变亮会一跳一跳的，另外带一个准的
#endif
#ifdef SEASONAL
    rest = vec4(0.0, 0.0, 0.0, 1.0);
    flower = vec3(0.0);
    if (mat == M_LEAF || mat == M_PLANT || id == 10008) {
        vec4 turn = vec4(0.0), season = seasonMix();                              // 这棵树秋天变成什么颜色、变得多晚；春天开不开花
        float bloom = 0.0;
        vec3 mid = world + at_midBlock.xyz / 64.0;
        // 夏天冬天用不上。一个面分成两个三角形，只认第 0 和第 2 个顶点的，找树干要查 25 处，另外两个顶点按位置给一个差不多的就行
        if (season.x + season.z > 0.0) treeAt(mat != M_LEAF ? (mid.xz + cameraPosition.xz) / 2.5 : ((gl_VertexID & 1) == 0 ? trunkOf(mid) : mid.xz) + cameraPosition.xz, turn, bloom);                 // 草地是更大的一片一片
        seasonShift(mat == M_LEAF, mat == M_LEAF ? evergreen(gl_Color.rgb) : 0.0, turn, bloom, rest, flower);
    }
#endif
#ifdef MARKED
    ground = marking() && length(world) < SPAWN_RANGE + 2.0 && gl_Normal.y > 0.9 && mat != M_LEAF && id != 10035 && id != 10040 && id != 10041 && min(abs(at_midBlock.x), abs(at_midBlock.z)) > 31.0
        && (at_midBlock.y < -31.0 || id == 10034 && at_midBlock.y > 15.0) ? 1.0 : 0.0;                    // 顶面要铺满一格、和方块一样高；薄薄一层雪上也站得住。机器外壳、金属块、凿子的方块上不刷怪
#ifdef COLORED_LIGHT
    if (ground > 0.5 && drowned(world + at_midBlock.xyz / 64.0)) ground = 0.0;
#endif
#endif
    place = world;
    light = vec4(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition), float(textureQueryLevels(gtexture) - 1));
    surface.x = pack2(octEncode(n));
    surface.y = surfaceTag(surface.x, mat, param);
    gl_Position = gl_ProjectionMatrix * (view + vec4(mat3(gbufferModelView) * move, 0.0));
    gl_Position.xy += jitter() * gl_Position.w;
}
