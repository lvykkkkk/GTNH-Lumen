// 不透明的地形：只记下材质，光照留到 deferred1 统一算
#include "/lib/common.glsl"
#include "/lib/wave.glsl"
#include "/lib/ore.glsl"
#include "/lib/marks.glsl"
#include "/lib/card.glsl"
#ifdef COLORED_LIGHT
layout(r32ui) uniform writeonly uimage3D voxel_img;
#if !defined NETHER && !defined END
layout(rgba8) uniform image3D top_img;
#include "/lib/toplight.glsl"
#endif
#endif
uniform sampler2D gtexture;

attribute vec4 mc_Entity;
attribute vec2 mc_midTexCoord;
attribute vec4 at_midBlock;
attribute vec4 at_tangent;

out vec2 uv, lm;
out vec3 tint, place;
flat out uint face, wall;           // 这个面的法线、材质、各种记号，见 card.glsl
flat out int tag;                   // 低 16 位是 block.properties 里的编号，再往上是这个面旁边哪里有薄雪，见 snowHint
#ifndef CUTOUT
out float whole;                    // 这个面是不是铺满方块的一整面：四个角都在方块的角上，处处才是 1
flat out uvec3 cut;                 // 贴图在图集里从哪一格开始、有多大，图集有多大。都是横竖两个数并在一起
flat out uvec2 axes;                // 贴图的横着朝哪边（最后一个数是竖着的要不要反过来）；这个面朝哪边
flat out vec2 sunRay;               // 阳光每往外走一格，在贴图上横着、竖着走几格。照不到这个面的是 1e9
flat out vec2 usual;                // 整张贴图平常多亮、多鲜艳，认哪里是缝用，见 terrain.fsh 的 lowness。材质包里有的不用
#endif
#if defined ORE_PULSE && (defined GLOWING_ORES || MODE == 1)
flat out float pulse;               // 材质里只记得下 31 档亮度，慢慢变亮会一跳一跳的，另外带一个准的
#endif
#ifdef PBR_PACK
uniform sampler2D specular;
#endif
#ifdef SEASONAL
flat out uvec4 hues;                // 这个季节草木的颜色怎么改，见 season.glsl 的 seasonShift。八个数，两个两个并在一起
/** 没装模组时，这片叶子长在哪棵树上只能猜：两格以内最近的树干。树叶不算实心方块，附近记下来的、底下还接着一格的实心方块就是树干；碰巧是山坡、墙也不要紧，差不了两格。小树猜得准，枝杈多的大树会分成几块。 */
vec2 trunkOf(vec3 p) {
#ifdef COLORED_LIGHT
    if (nearEnough(p)) {
        vec2 to = vec2(0.0);
        float best = 9.0;
        for (int i = 0; i < 25; i++) {
            vec3 q = vec3(float(i % 5) - 2.0, -1.0, float(i / 5) - 2.0);
            float d = dot(q.xz, q.xz);
            if (d < best && (texelFetch(voxel_at, voxelCell(p + q), 0).r & texelFetch(voxel_at, voxelCell(p + q - vec3(0.0, 1.0, 0.0)), 0).r & 1u) != 0u) { best = d; to = q.xz; }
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
#ifdef COLORED_LIGHT
uint cellAt(vec3 p) { return texelFetch(voxel_at, voxelCell(p), 0).r; }
#ifndef CUTOUT
/** 这个面往四边走，外面是什么：同一面墙接着往外长（GOES），或者墙到头了，外面是空的（RIMS）；都不是，就是有别的方块挡在前面。
    四边依次是贴图的左、右、上、下。p 是方块中心，n 是面朝哪边，t、b 是贴图的横、竖各朝哪边。 */
uint wallEnds(vec3 p, vec3 n, vec3 t, vec3 b) {
    if (!nearEnough(p * 1.02)) return 15u * GOES;                                               // 没有记下那里有什么方块，当成接着长：远处看不出来
    uint ends = 0u;
    for (int i = 0; i < 4; i++) {
        vec3 q = p + (i < 2 ? t : b) * (float(i & 1) * 2.0 - 1.0);
        if ((cellAt(q + n) & 1u) == 0u) ends |= ((cellAt(q) & 1u) != 0u ? GOES : RIMS) << i;
    }
    return ends;
}
#endif
#endif
#ifndef CUTOUT
/** 整张贴图的平均颜色。top 是贴图缩小了几级，wide 是贴图在图集里的半宽。 */
vec3 averageOf(vec2 wide, int top) {
    if (top >= 4) return textureLod(gtexture, mc_midTexCoord, 4.0).rgb;
    vec2 q = wide * 0.5;                                                                        // 没开多级贴图，取几处凑合
    float l = float(top);
    return (textureLod(gtexture, mc_midTexCoord + q, l).rgb + textureLod(gtexture, mc_midTexCoord - q, l).rgb + textureLod(gtexture, mc_midTexCoord + vec2(q.x, -q.y), l).rgb + textureLod(gtexture, mc_midTexCoord + vec2(-q.x, q.y), l).rgb) * 0.25;
}
#endif
#ifdef SNOW_EDGES
#if !defined NETHER && !defined END
#include "/lib/weather.glsl"
/** 现在有没有光影画的雪：刚下过，或者是冬天。 */
bool snowTime() { return max(rain_white * SNOW_COVER, winterSnow()) > 0.01; }
/** 这里露天的地方积了多少光影画的雪，0 到 63，灯光、天光另外算（keeps）。 */
int freshSnow(vec3 p) {
    if (!snowTime()) return 0;
    vec2 falls = fallsAt(p);
    return int(min(max(rain_white * SNOW_COVER * falls.y, winterSnow() * holdsSnow(falls)), 1.0) * 63.0 + 0.5);
}
#else
bool snowTime() { return false; }
int freshSnow(vec3 p) { return 0; }
#endif
/** 附近有没有原版的薄雪，voxels.csh 每帧查一半的格子，看前两帧的。 */
bool snowAround() {
#if SNOW_LAYER == 1 && defined COLORED_LIGHT
    return (texelFetch(notes_at, ivec2((frameCounter + 3 & 3) + SNOW_NOTES, 0), 0).r | texelFetch(notes_at, ivec2((frameCounter + 2 & 3) + SNOW_NOTES, 0), 0).r) > 0u;
#else
    return false;                            // 没开彩色灯光就没人去数
#endif
}
#if defined COLORED_LIGHT && !defined NETHER && !defined END
/** 记下朝上的面这个角上的灯光。一个方块里朝上的面可能不止一个：匠魂的桌子，桌面底下还有四条桌腿的顶，都落在同一个角上，谁后写算谁的，雪就一帧多一帧少地闪。
    所以把高度、第几帧也记下来，只认最高的那个；一样高的认暗的，那是方块本身，亮的是机器上单独画的灯。high 是这个角在方块里有多高，0 到 1。 */
void noteTop(ivec3 at, float high, vec2 lm) {
    vec4 old = imageLoad(top_img, at);
    bool fresh = (frameCounter - int(old.a * 255.0 + 0.5) & 255) < 24;                          // 太久没人写的不算数：方块换掉了，或者刚从画面外转回来
    if (fresh && (old.b > high + 0.01 || old.b > high - 0.01 && old.r < lm.x - 0.01)) return;
    if (fresh && high < 0.99 && (frameCounter + int(high * 16.0 + 0.5) & 15) != 0) return;       // 不到顶的十六帧写一次，不同高度错开，高的那个写上去以后别的就都停了
    imageStore(top_img, at, vec4(lm, high, float(frameCounter & 255) / 255.0));
}
#endif
bool covered(uint v) { return isLeaf(v) || (v & 1u) != 0u; }                                     // 有方块、有树叶
bool thinSnow(uint v) { return SNOW_LAYER == 1 && isSnow(v); }
/** 这个面旁边哪里有雪，记成几位数，怎么记的见 tracks.glsl；第 9 位往上是光影画的雪积了多少。p 是方块中心，n 是面朝哪边，full 是挂得住雪的整方块。同一个面的顶点算出来都一样。 */
int snowHint(int id, vec3 p, vec3 n, bool full) {
    if (SNOW_RELIEF <= 0.0 || max(max(abs(p.x), abs(p.z)) / float(VOX.x), abs(p.y) / float(VOX.y)) > 0.47) return 0;
    const vec3 UP = vec3(0.0, 1.0, 0.0);
    int hint = 0;
    if (id == 10036) {
        if (SNOW_LAYER == 0 || n.y < 0.9 || dot(p, p) > 1100.0) return 0;
        bool high = isLeaf(cellAt(p - UP));                                                     // 树叶上的雪留着厚度，旁边是光的树叶也看得见边
        for (int i = 0; i < 4; i++) {
            vec3 q = p + (i < 2 ? vec3(float(i) * 2.0 - 1.0, 0.0, 0.0) : vec3(0.0, 0.0, float(i) * 2.0 - 5.0));
            uint a = cellAt(q);
            if (!isSnow(a) && !covered(a) && (high || !covered(cellAt(q - UP)))) hint |= 1 << i;
        }
        return hint;
    }
    if (!full || n.y < -0.5) return 0;
    bool lies = snowAround();
    if (!lies && !snowTime()) return 0;                                                         // 大多数时候没有雪，到这里就完了
    if (n.y < 0.5) {
        uint front = cellAt(p + n);
        if (covered(front)) return 0;                                                          // 贴着别的方块，看不见
        vec3 top = p + UP, side = abs(n.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
        uint over = cellAt(top);
        if (thinSnow(over)) hint = 1;
        else if (!covered(over)) hint = 64 | (thinSnow(cellAt(top - side)) ? 8 : 0) | (thinSnow(cellAt(top + side)) ? 16 : 0);
        uint ground = cellAt(p + n - UP);
        if (thinSnow(front)) hint |= isLeaf(ground) ? 6 : 2;
        else if (covered(ground)) hint |= 32;
        if ((hint & 96) != 0) hint |= freshSnow(p) << 9;
        return (hint & 27) != 0 || hint > 511 ? hint : 0;
    }
    if (id != 10004) return 0;
    uint over = cellAt(p + UP);
    if (covered(over) || isSnow(over)) return 0;
    if (lies) for (int i = 0; i < 9; i++) if (i != 4 && thinSnow(cellAt(p + vec3(float(i % 3) - 1.0, 1.0, float(i / 3) - 1.0)))) hint |= 1 << i;
    return hint | freshSnow(p) << 9;
}
#endif

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color.rgb;
    vec2 trunk;                                         // 树叶的树干在哪边
    bool shy;                                           // 不开花的树
    int id = blockId(mc_Entity.x, trunk, shy);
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
        else if ((id == 10036 || id == 10004) && nearEnough(p)) imageStore(voxel_img, voxelCell(p), uvec4(id == 10036 ? packSnow() : packLeaf()));
        else if ((level > 0 || solid) && nearEnough(p)) imageStore(voxel_img, voxelCell(p), uvec4(packVoxel(solid, level, level > 0 ? lampColor(id, toLinear(textureLod(gtexture, mc_midTexCoord, 3.0).rgb * gl_Color.rgb)) : vec3(0.0))));
    }
#endif
    tag = id;
    bool onLeaf = false;                                        // 树叶上的薄雪，跟着树叶一起摆
#ifdef SNOW_EDGES
    vec3 p = world + at_midBlock.xyz / 64.0;
#if !defined NETHER && !defined END
    if (n.y > 0.9 && abs(at_midBlock.x) > 31.0 && abs(at_midBlock.z) > 31.0 && max(abs(p.x), abs(p.z)) < 62.0 && abs(p.y) < 31.0 && snowTime()) noteTop(topCorner(p, at_midBlock.xyz), saturate(0.5 - at_midBlock.y / 64.0), lm);
#endif
    if ((gl_VertexID & 1) == 0)                                 // 一个面分成两个三角形，只认第 0 和第 2 个顶点的
#ifdef CUTOUT
    tag |= snowHint(id, p, n, corner && (id == 10004 || id == 10008)) << 16;                    // 树叶；还有草方块侧面上单独画的那圈草边，不然它会盖在挂着的雪上面
#else
    tag |= snowHint(id, p, n, corner && (id < 10011 || id > 10029) && id != 10035 && id != 10040 && id != 10041) << 16;                    // 机器、金属块、灯上不挂，正面的图案要看得见
#endif
    if (SNOW_LAYER == 1 && id == 10036) {                                          // 地上薄薄一层雪，上沿压到贴地：和光影画的积雪接得上，脚也正好踩在这么高。远处慢慢恢复；树叶上的留着厚度
        onLeaf = nearEnough(p) && isLeaf(texelFetch(voxel_at, voxelCell(p - vec3(0.0, 1.0, 0.0)), 0).r);
        if (!onLeaf && at_midBlock.y < 28.0) {
            float down = 0.125 * smoothstep(0.98, 0.70, max(max(abs(p.x), abs(p.z)) / (0.5 * float(VOX.x)), abs(p.y) / (0.5 * float(VOX.y))));
            world.y -= down;
            view.xyz -= gbufferModelView[1].xyz * down;
        }
    }
#endif
    vec3 move = sway(onLeaf ? 10004 : id, world + cameraPosition, at_midBlock.xyz / 64.0, uv.y < mc_midTexCoord.y, lm.y, gl_Color.rgb);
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
    } else if (id == 10006) { mat = M_PLANT; n = vec3(0.0, 1.0, 0.0); param = abs(gl_Normal.y) > 0.9 ? 1.0 : 0.0; }              // 平铺的是睡莲：漂在水上，不积雪。蘑菇、瓜藤照旧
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

#if defined ORE_PULSE && (defined GLOWING_ORES || MODE == 1)
    pulse = param;
#endif
#ifdef SEASONAL
    vec4 rest = vec4(0.0, 0.0, 0.0, 1.0), flower = vec4(0.0);
    if (mat == M_LEAF || mat == M_PLANT || id == 10008) {
        vec4 turn = vec4(0.0), season = seasonMix();                              // 这棵树秋天变成什么颜色、变得多晚；春天开不开花
        float bloom = 0.0;
        vec3 mid = world + at_midBlock.xyz / 64.0;
        if (season.x + season.z > 0.0) {                                          // 夏天冬天用不上
            if (mat == M_LEAF && trunk.x < 90.0) treeOf(mod(floor(mid.xz + fract(cameraPosition.xz)) + floor(cameraPosition.xz) + trunk, 4096.0), turn, bloom);                 // 整数、零头分开加，走到几万格外也不会差一格
            // 只能猜的：一个面分成两个三角形，只认第 0 和第 2 个顶点的，找树干要查 25 处，另外两个顶点按位置给一个差不多的就行。草地是更大的一片一片
            else treeAt(mat != M_LEAF ? (mid.xz + cameraPosition.xz) / 2.5 : ((gl_VertexID & 1) == 0 ? trunkOf(mid) : mid.xz) + cameraPosition.xz, turn, bloom);
        }
        float firm = 0.0;
        if (mat == M_LEAF) {                                                      // 有的树叶颜色画在贴图上，有的是灰的、由游戏染，两样乘起来才是看到的颜色
            vec4 whole_ = vec4(0.0);                                              // 整张贴图的平均颜色，透明的洞不算
            for (int i = 0; i < 4; i++) { vec4 s = textureLod(gtexture, mc_midTexCoord + abs(uv - mc_midTexCoord) * (vec2(i & 1, i >> 1) - 0.5), 3.0); whole_ += vec4(s.rgb * s.a, s.a); }
            firm = evergreen(whole_.a < 0.05 ? gl_Color.rgb : whole_.rgb / whole_.a * gl_Color.rgb);
        }
        seasonShift(mat == M_LEAF, firm, turn, shy ? 0.0 : bloom, rest, flower);
    }
    hues = uvec4(packHalf2x16(rest.rg), packHalf2x16(rest.ba), packHalf2x16(flower.rg), packHalf2x16(flower.ba));
#endif
#ifdef MARKED
    ground = marking() && length(world) < SPAWN_RANGE + 2.0 && gl_Normal.y > 0.9 && mat != M_LEAF && id != 10035 && id != 10040 && id != 10041 && min(abs(at_midBlock.x), abs(at_midBlock.z)) > 31.0
        && (at_midBlock.y < -31.0 || (id == 10034 || id == 10036) && at_midBlock.y > 15.0) ? 1.0 : 0.0;                    // 顶面要铺满一格、和方块一样高；薄薄一层雪上也站得住。机器外壳、金属块、凿子的方块上不刷怪
#ifdef COLORED_LIGHT
    if (ground > 0.5 && drowned(world + at_midBlock.xyz / 64.0)) ground = 0.0;
#endif
#endif
    place = world;
    int tops = textureQueryLevels(gtexture) - 1;
    face = foldNormal(n) | material(mat, param) << 16;
    wall = uint(tops) * LEVELS;
    vec2 wide = abs(uv - mc_midTexCoord);
#ifndef CUTOUT
    cut = uvec3(0u);
    axes = uvec2(0u);
    sunRay = vec2(1e9);
    usual = vec2(0.0);
#endif
    if ((mat == M_BLOCK || mat == M_METAL) && wide.x > 0.0) {                       // 只有普通方块和金属做凹凸
        wall |= RAISED;
#ifdef PBR_PACK
        if (dot(textureLod(specular, mc_midTexCoord, 3.0), vec4(1.0)) > 0.0) wall |= MAPPED;                 // 包里没有的，反光图是全 0
#endif
#ifndef CUTOUT
        ivec2 size = textureSize(gtexture, 0), span = ivec2(round(wide * 2.0 * vec2(size)));
        ivec2 low = ivec2(round((mc_midTexCoord - wide) * vec2(size)));
        if (min(min(low.x, low.y), min(span.x, span.y) - 1) < 0 || any(greaterThan(low + span, size))) wall &= ~(RAISED | MAPPED);             // 有的模组贴图坐标伸到图集外面，或者缩成一条线：不做凹凸
        cut = uvec3(fold(max(low, ivec2(0))), fold(max(span, ivec2(1))), fold(size));
        vec4 tangent = dot(at_tangent.xyz, at_tangent.xyz) > 0.25 && abs(at_tangent.w) > 0.5 ? at_tangent : vec4(abs(gl_Normal.y) > 0.5 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(gl_Normal.z, 0.0, -gl_Normal.x) + vec3(1e-6, 0.0, 0.0)), -1.0);              // 没给贴图朝向的，按原版的铺法猜
        axes = uvec2(packSnorm4x8(tangent), packSnorm4x8(vec4(gl_Normal, 0.0)));
        if (CARVE > 0.0 && (wall & RAISED) != 0u && min(span.x, span.y) > 7 && (gl_VertexID & 1) == 0 && dot(world, world) < sqr(CARVE_RANGE + 2.0)) {
            wall |= CARVED;
            vec3 across = tangent.xyz, down = cross(across, gl_Normal) * tangent.w, sun = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
            float up = dot(sun, gl_Normal);
            if (up > 0.02) {
                sunRay = vec2(dot(sun, across), dot(sun, down)) / max(up, 0.10);                        // 贴图不是正方形时怎么换算，由像素自己看：半砖的侧面，两个三角形在这里看到的不一样
                sunRay += vec2(lessThan(abs(sunRay), vec2(1e-4))) * 1e-4;
            }
            if ((wall & MAPPED) == 0u) {
                vec3 mean = averageOf(wide, tops);
                float hi = max(mean.r, max(mean.g, mean.b));
                usual = vec2(2.3 / max(luma(mean), 0.06), (hi - min(mean.r, min(mean.g, mean.b))) / max(hi, 0.05) * 3.0);
            }
#ifdef COLORED_LIGHT
            if (corner) wall |= wallEnds(world + at_midBlock.xyz / 64.0, gl_Normal, round(across), round(down));
#endif
        }
#endif
    }
    if (id == 10034 || id == 10036) {                                               // 真的雪、沙子。冰踩不出印子，它是蓝的，按颜色认
        vec3 mean = textureLod(gtexture, mc_midTexCoord, float(min(tops, 4))).rgb;              // 整张贴图大概什么颜色
        if (min(mean.r, min(mean.g, mean.b)) > 0.78 && abs(mean.b - mean.r) < 0.09) wall |= SNOWY;
        else if (mean.r > mean.b + 0.06) wall |= SANDY;
    }
    gl_Position = gl_ProjectionMatrix * (view + vec4(mat3(gbufferModelView) * move, 0.0));
    gl_Position.xy += jitter() * gl_Position.w;
}
