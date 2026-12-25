#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec3 tint;
flat in vec2 surface;
flat in vec4 sprite;
in vec3 place;
flat in vec4 light;                 // 太阳或月亮的方向；最后一个数是贴图缩小了几级
#ifndef CUTOUT
in float whole;                     // 1 是铺满方块的一整面
#endif
flat in int what;                   // block.properties 里的编号
#include "/lib/season.glsl"
#ifdef SEASONAL
flat in vec4 rest;                  // 这个季节草木的颜色怎么改，见 season.glsl 的 seasonShift
flat in vec3 flower;
#else
const vec4 rest = vec4(0.0, 0.0, 0.0, 1.0);
const vec3 flower = vec3(0.0);
#endif
#include "/lib/lava.glsl"
#include "/lib/sparkle.glsl"
#include "/lib/tracks.glsl"
#include "/lib/marks.glsl"
#ifdef MARKED
in float ground;
#endif
/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;

#ifdef PBR_PACK
uniform sampler2D normals, specular;    // 材质包画的凹凸和反光，格式是 LabPBR
bool mapped = false;                    // 这种方块包里有没有画

/** 反光图：红是光滑度，绿 230 以上是金属，透明度是自己发多少光（255 是不发光）。 */
void polish(vec4 s, inout int mat, inout float param) {
    if (s.a > 0.004 && s.a < 0.998) { mat = M_GLOW; param = s.a; }
    else { mat = M_PBR; param = (floor(saturate(s.r) * 15.0 + 0.5) + (s.g > 0.9 ? 16.0 : 0.0)) / 31.0; }
}
#else
const bool mapped = false;
#endif

#ifndef CUTOUT
/** 整张贴图的平均颜色。 */
vec3 averageOf(sampler2D t) {
    float top = light.w;
    if (top >= 4.0) return textureLod(t, sprite.xy, 4.0).rgb;
    vec2 q = sprite.zw * 0.5;                       // 没开多级贴图，取几处凑合
    return (textureLod(t, sprite.xy + q, top).rgb + textureLod(t, sprite.xy - q, top).rgb + textureLod(t, sprite.xy + vec2(q.x, -q.y), top).rgb + textureLod(t, sprite.xy + vec2(-q.x, q.y), top).rgb) * 0.25;
}

float vivid(vec3 c) { float hi = max(c.r, max(c.g, c.b)); return (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.05); }
/** 这个颜色在整张贴图里算多低，0 是表面。比整张贴图暗的是缝；比整张贴图灰的也是缝（砖墙的灰缝），更鲜艳的是砖本身、矿石的矿点。 */
float lowness(vec3 c, vec3 mean) {
    float m = max(luma(mean), 0.06), dark = max((m - luma(c)) / m, 0.0) * 2.3, rich = (vivid(c) - vivid(mean)) * 3.0;
    return max(dark - max(rich, 0.0), -rich);
}
/** 是不是慢慢变暗的（机器外壳上光滑的明暗过渡），不是缝。和自己周围 8×8 或者 4×4 的平均差不多就是；缝和周围差得多。 */
bool smoothly(vec3 c, ivec2 texel) {
    if (light.w < 3.0) return false;
    float l = luma(c);
    return abs(luma(texelFetch(gtexture, texel >> 3, 3).rgb) - l) < 0.13 * max(l, 0.05) || abs(luma(texelFetch(gtexture, texel >> 2, 2).rgb) - l) < 0.08 * max(l, 0.05);
}
/** 这一格贴图像素陷下去多深，0 到 1。分成四级，免得到处是碎小的台阶。 */
float sunk(vec2 cell, ivec2 corner, vec2 wide, vec3 mean) {
    ivec2 texel = corner + ivec2(mod(cell, wide));
#ifdef PBR_PACK
    if (mapped) return 1.0 - texelFetch(normals, texel, 0).a;
#endif
    vec3 c = texelFetch(gtexture, texel, 0).rgb;
    float own = lowness(c, mean);
    return own < 0.24 || smoothly(c, texel) ? 0.0 : floor(saturate(own - 0.12) * 4.0 + 0.5) * 0.25;
}
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform usampler3D voxel_at;
bool blockAt(vec3 p) { return (texelFetch(voxel_at, voxelCell(p), 0).r & 1u) != 0u; }
#endif
/** 视线在凹处里走到了贴图的边。边外面还是同一面墙的话，接着往下一块的贴图里走；是墙角、拐角、方块不满一格的话，就到此为止。
    不分清楚的话，会照着贴图另一头画出一片立着的薄边，可那里根本没有方块。
    at 是走到的位置，along 是往哪边走，n 是这个面朝哪边。 */
bool goesOn(vec3 at, vec3 along, vec3 n) {
    if (whole < 0.999) return false;
#ifdef COLORED_LIGHT
    if (!nearEnough(at)) return true;                       // 远处看不出薄边
    vec3 p = at + along * 0.3;
    return blockAt(p - n * 0.3) && !blockAt(p + n * 0.3);
#else
    return false;
#endif
}
/** 贴图的横、竖各朝哪边、走一个贴图像素是多远，是拿相邻屏幕像素的差算的。图集有八千多个像素宽，脸贴着方块看时，差值只剩最后一两位，方向和长短每个像素都在抖，凹处的边就毛了。
    平平正正的方块面，这两个方向必定顺着坐标轴，一格正好铺一张图：差得不多就直接取准。per 是一格有几个贴图像素，full 是不是铺满方块的一整面（是的话方向一定准，长短也放得更宽）。 */
vec3 exactly(vec3 v, float per, bool full) {
    float len = max(length(v), 1e-9), big = max(abs(v.x), max(abs(v.y), abs(v.z)));
    if (!full && big < 0.9 * len) return v;
    return sign(v) * step(big, abs(v)) * (abs(len * per - 1.0) < (full ? 0.45 : 0.3) ? 1.0 / per : len);
}
bool leafy(vec3 c) { return c.g > max(c.r, c.b) * 1.06; }
/** 从贴图这一边走出去，再从对边走进来，两头对不对得上。草方块的侧面上边是草、下边是土，绕过去的话，土的底下会漏出一条绿线。 */
bool joins(ivec2 corner, vec2 cell, vec2 next, vec2 wide) { return leafy(texelFetch(gtexture, corner + ivec2(mod(cell, wide)), 0).rgb) == leafy(texelFetch(gtexture, corner + ivec2(mod(next, wide)), 0).rgb); }
/** 上下左右一个低的都没有，就是孤零零一个暗点（沙子、土路上的），不该陷下去，不然像奶酪。只用在视线碰到的第一格：从那里走到的低处都是和它连着的。 */
bool lonely(vec2 cell, ivec2 corner, vec2 wide, vec3 mean) {
    for (int i = 0; i < 4; i++) {
        vec2 step_ = i < 2 ? vec2(float(i) * 2.0 - 1.0, 0.0) : vec2(0.0, float(i) * 2.0 - 5.0);
        if (lowness(texelFetch(gtexture, corner + ivec2(mod(cell + step_, wide)), 0).rgb, mean) >= 0.24) return false;
    }
    return true;
}
uniform float sunAngle;
/** 这里看不看得出灯光：夜里、屋里、洞里才看得出，大白天的露天看不出来，不用算。日出日落时慢慢接上。 */
float lampSeen() { return max(sunAngle < 0.25 ? smoothstep(0.03, 0.0, sunAngle) : smoothstep(0.46, 0.50, sunAngle), smoothstep(-0.10, 0.15, lm.x - lm.y)); }
/** 灯光斜着照过来，朝着灯的一面亮一点、背着的一面暗一点，平的地方不变。返回灯在哪边、有多偏，和法线一点乘就是要亮多少。
    灯在哪边：方块光在这个面上往哪边变亮，灯就在哪边。from 是这个面本来朝哪边。要在往凹处里走之前算好：只留三个数，走的时候少占地方，整屏都快一些。 */
vec3 lampSide(vec3 from, vec3 px, vec3 py, float lx, float ly) {
    float area = dot(cross(px, py), from);
    if (abs(area) < 1e-12) return vec3(0.0);
    vec3 to = (cross(py, from) * lx + cross(from, px) * ly) / area;                  // 沿着这个方向走一格，方块光亮多少
    float fast = length(to);
    return to * (0.17 * LAMP_RELIEF * smoothstep(0.010, 0.050, fast) / max(fast, 1e-6));                // 一格差不到一级的，是好几盏灯混在一起，不分方向
}
#endif

void main() {
#ifdef TAA
    vec4 c = texture(gtexture, uv, -0.6);
#else
    vec4 c = texture(gtexture, uv);
#endif
#ifdef CUTOUT
    if (c.a < 0.1) discard;
#endif
    color = vec4(toLinear(c.rgb * tint), 1.0);
    data = vec4(surface.x, pack2(lm), surface.y, 1.0);
#ifndef CUTOUT
#ifdef PBR_PACK
    const bool ALWAYS = true;           // 用材质包的话，反光和凹凸都要读
#else
    const bool ALWAYS = false;
#endif
    if ((ALWAYS || RELIEF > 0.0 || CARVE > 0.0) && sprite.z > 0.0) {
        vec2 size = vec2(textureSize(gtexture, 0)), dx = dFdx(uv) * size, dy = dFdy(uv) * size;             // 一个屏幕像素走几个贴图像素。图集很大，不先乘上大小，后面的数会小到被当成 0
        vec3 px = dFdx(place), py = dFdy(place);                                                        // 求变化率的都放在分支外面，不然显卡会两边都跑，慢很多
        float lx = LAMP_RELIEF > 0.0 ? dFdx(lm.x) : 0.0, ly = LAMP_RELIEF > 0.0 ? dFdy(lm.x) : 0.0;
        float det = dx.x * dy.y - dx.y * dy.x, tight = sqrt(abs(det)), wider = max(length(dx), length(dy));          // 一个屏幕像素盖住几个贴图像素：平均下来，和最挤的那个方向
        // 立体效果做到多远。要按平均的算：斜着看地面，贴图只在一个方向上挤，按最挤的算，脚下六七格就没了
        const float REACH = max(CARVE_RANGE / 64.0, 0.5);
        float near = min(saturate(3.0 - 3.0 * length(place) / CARVE_RANGE), saturate(2.5 - 2.5 * tight / REACH));
        if (abs(det) < 1e-7) near = 0.0;                                                                // 贴图坐标缩成一条线的怪方块，算不出方向
        bool carve = CARVE > 0.0 && min(sprite.z * size.x, sprite.w * size.y) > 3.5;
        vec3 mean = vec3(0.5);
        vec2 wide = round(sprite.zw * 2.0 * size), at = clamp((uv - sprite.xy + sprite.zw) * size, vec2(0.0), max(wide - 0.001, vec2(0.0))), cell = floor(at);              // 贴图多大、现在在第几个像素
        ivec2 corner = ivec2(round((sprite.xy - sprite.zw) * size));
#ifdef PBR_PACK
        bool crowded = wider > 1.0;
        mapped = dot(textureLod(specular, sprite.xy, 3.0), vec4(1.0)) > 0.0;                              // 包里没有的，反光图是全 0
        if (mapped && carve) carve = texelFetch(normals, corner + ivec2(mod(cell, wide)), 0).a < 0.995;           // 本来就在表面，不用往里走
#endif
        if (carve && near > 0.0 && !mapped) {
            mean = averageOf(gtexture);
            if (lowness(c.rgb, mean) < 0.24 || smoothly(c.rgb, corner + ivec2(mod(cell, wide))) || lonely(cell, corner, wide, mean)) near = 0.0;                    // 本来就在表面，不用往里走。大多数像素在这里就结束了
        }
        uint k = uint(surface.y * 65535.0 + 0.5);
        int mat = int(k & 15u);
        float param = float(k >> 4 & 31u) / 31.0;
        if (near > 0.0) {
            vec3 n = octDecode(unpack2(surface.x));
            bool top = n.y > 0.9;
            float lampy = LAMP_RELIEF > 0.0 && lm.x > 0.02 ? lampSeen() : 0.0;
            vec3 lampTo = lampy > 0.0 ? lampSide(n, px, py, lx, ly) * lampy : vec3(0.0);
            det = abs(det) < 1e-9 ? 1e-9 : det;
            vec3 t = (px * dy.y - py * dx.y) / det, b = (py * dx.x - px * dy.x) / det;                      // 贴图横竖两个方向上，走一个贴图像素在世界里是多少
            if (max(abs(n.x), max(abs(n.y), abs(n.z))) > 0.995) { bool full = whole > 0.999; t = exactly(t, wide.x, full); b = exactly(b, wide.y, full); }
            float lit = 1.0;
            if (carve) {
                vec3 eye = normalize(gbufferModelViewInverse[3].xyz - place);
                float unit = length(t), deep = CARVE * 1.5 * min(wide.x, wide.y) / 16.0 * near;               // 最深陷下去几个贴图像素
                vec2 tb = vec2(dot(eye, t) / dot(t, t), dot(eye, b) / dot(b, b)), go = -tb * unit / max(dot(eye, n), 0.12);       // 视线每深入一个像素，横着走几个
                go += vec2(lessThan(abs(go), vec2(1e-4))) * 1e-4;
                vec2 dirs = sign(go), cross_ = (cell + max(dirs, 0.0) - at) / go, more = abs(1.0 / go);
                vec3 face = n;
                float floor_ = sunk(cell, corner, wide, mean) * deep, z = 0.0;
                vec2 from = cell;
                for (int i = 0; i < 14; i++) {
                    float leave = min(cross_.x, cross_.y);
                    if (floor_ <= leave) { z = floor_; break; }                        // 碰到这一格的底
                    bool side = cross_.x < cross_.y;
                    float to = side ? cell.x + dirs.x : cell.y + dirs.y;
                    if ((to == -1.0 || to == (side ? wide.x : wide.y)) && (!goesOn(place + (t * go.x + b * go.y) * leave, side ? normalize(t) * dirs.x : normalize(b) * dirs.y, n) || !joins(corner, cell, side ? vec2(to, cell.y) : vec2(cell.x, to), wide))) { z = floor_; break; }          // 墙到头了：底一直平着通到边上
                    from = cell;
                    if (side) { cell.x += dirs.x; cross_.x += more.x; } else { cell.y += dirs.y; cross_.y += more.y; }
                    z = leave;
                    float next = sunk(cell, corner, wide, mean) * deep;
                    if (next < z) { face = side ? -dirs.x * normalize(t) : -dirs.y * normalize(b); break; }          // 碰到下一格的侧壁
                    floor_ = next;
                    from = cell;
                }
                // 从碰到的地方往太阳走，看会不会被旁边高起来的挡住
                float up = dot(light.xyz, n);
#if !defined NETHER && defined SHADOWS
                if (tight < 0.6 && up > 0.02 && z > 0.05 && dot(light.xyz, face) > 0.0) {                    // 太远的，凹处里的影子还不到一个像素宽
                    vec2 ray = vec2(dot(light.xyz, t) / dot(t, t), dot(light.xyz, b) / dot(b, b)) * unit / max(up, 0.10), here = clamp(at + go * z, from, from + 1.0);
                    ray += vec2(lessThan(abs(ray), vec2(1e-4))) * 1e-4;
                    vec2 c = from, d2 = sign(ray), x2 = (c + max(d2, 0.0) - here) / ray, m2 = abs(1.0 / ray);
                    for (int i = 0; i < 8; i++) {
                        float go2 = min(x2.x, x2.y);
                        if (go2 >= z) break;                                           // 已经出了凹处
                        bool side = x2.x < x2.y;
                        float to = side ? c.x + d2.x : c.y + d2.y;
                        if ((to == -1.0 || to == (side ? wide.x : wide.y)) && !goesOn(place + t * (here.x - at.x + ray.x * go2) + b * (here.y - at.y + ray.y * go2), side ? normalize(t) * d2.x : normalize(b) * d2.y, n)) break;            // 墙到头了，外面没有东西挡太阳
                        if (x2.x < x2.y) { c.x += d2.x; x2.x += m2.x; } else { c.y += d2.y; x2.y += m2.y; }
                        if (sunk(c, corner, wide, mean) * deep < z - go2 - 0.02) { lit = 0.0; break; }
                    }
                }
#endif
                vec3 found = texelFetch(gtexture, corner + ivec2(mod(cell, wide)), 0).rgb;
                color.rgb = mix(color.rgb, toLinear(found * tint), saturate(near * 4.0) * saturate(1.7 - wider)) * (1.0 - 0.32 * z / max(deep, 0.5));             // 远处用取过平均的颜色，不然会闪。越深越暗。要和这张贴图最深能到多少比：64×64 的深得多，照 16×16 的算会变成负数
                n = face;
            } else if (RELIEF > 0.0 && !mapped) {
            // 亮的像素当成高一点，和旁边的比，算出斜面
            vec2 e = 1.0 / size, room = max(sprite.zw - e * 0.5, vec2(0.0)), mid = uv - sprite.xy;
            float h = luma(c.rgb), hx = luma(textureLod(gtexture, sprite.xy + clamp(mid + vec2(e.x, 0.0), -room, room), 0.0).rgb), hy = luma(textureLod(gtexture, sprite.xy + clamp(mid + vec2(0.0, e.y), -room, room), 0.0).rgb);
            n = normalize(n + (normalize(t) * (h - hx) + normalize(b) * (h - hy)) * RELIEF * 1.7 * near);
            }
#ifdef PBR_PACK
            if (mapped && dot(n, octDecode(unpack2(surface.x))) > 0.99) {                                // 侧壁不用再歪了
                vec2 lean = (texelFetch(normals, corner + ivec2(mod(cell, wide)), 0).xy * 2.0 - 1.0) * near * saturate(1.7 - wider);                 // 远处慢慢变平：不要一下子没了，也不要细得一闪一闪
                n = normalize(normalize(t) * lean.x + normalize(b) * lean.y + n * sqrt(max(1.0 - dot(lean, lean), 0.05)));
            }
#endif
            if (lampy > 0.0) data.y = pack2(vec2(saturate(lm.x * (1.0 + dot(n, lampTo))), lm.y));
            data.x = pack2(octEncode(n));
            data.a = packCarve(lit, top);
        }
#ifdef PBR_PACK
        if (mapped) {
            ivec2 here = corner + ivec2(mod(cell, wide));
            vec4 shine = texelFetch(specular, here, 0);
            float corner_ = texelFetch(normals, here, 0).b;
            if (crowded) {                                                                               // 一个屏幕像素里不止一个贴图像素了，取平均。发不发光还是看自己那一格，不然一颗小灯会把整台机器带亮；一大半是金属就算金属
                vec4 mean4 = textureGrad(specular, uv, dx / size, dy / size);
                shine = vec4(mean4.r, step(0.5, mean4.g), 0.0, shine.a > 0.998 ? 1.0 : mean4.a);
                corner_ = textureGrad(normals, uv, dx / size, dy / size).b;
            }
            polish(shine, mat, param);
            color.rgb *= mix(1.0, corner_, 0.75);                                                       // 角落、缝里暗一些
            near = 1.0;
        }
#endif
        if (near > 0.0) data.z = surfaceTag(data.x, mat, param);
    }
#elif defined PBR_PACK
    if (sprite.z > 0.0) {
        uint k = uint(surface.y * 65535.0 + 0.5);
        int mat = int(k & 15u);
        float param = float(k >> 4 & 31u) / 31.0;
        vec4 s = textureLod(specular, uv, 0.0);
        if (dot(s, vec4(1.0)) > 0.0) {
            polish(s, mat, param);
            color.rgb *= mix(1.0, textureLod(normals, uv, 0.0).b, 0.75);
            data.z = surfaceTag(data.x, mat, param);
        }
    }
#endif
#if defined ORE_PULSE && (defined GLOWING_ORES || MODE == 1)
    if (what == 10030) data.z = surfaceTag(data.x, M_GLOW, saturate(sprite.w + (ign(gl_FragCoord.xy, frameCounter) - 0.5) / 31.0));               // 两档之间靠每帧换的噪点混出来
#endif
    if ((SEASON > 0 || GREEN_HUE != 0.0 || GREEN_VIVID != 1.0) && (what >= 10001 && what <= 10005 || what == 10007 || what == 10008)) {
        // 庄稼、花、树苗是贴图上画好的颜色，不跟着变，熟没熟要看得出来；草和藤的颜色是游戏按地方染上去的，按这个认
        if (what == 10004 || what == 10005 || what == 10008 || grassy(tint)) color.rgb = verdant(color.rgb, rest, flower);
    }
    if ((LAVA_FLOW > 0.0 || LAVA_COLOR != 0.0) && (what == 10011 || what == 10012)) {
        float coarse = max(length(dFdx(place)), length(dFdy(place))) * 16.0;
        color.rgb = molten(color.rgb, place, octDecode(unpack2(surface.x)), what == 10011, coarse);
    }
#ifndef NETHER
    if (SNOW_SPARKLE > 0.0 && what == 10034) {
        float coarse = max(length(dFdx(place)), length(dFdy(place))) * 16.0, spark = lm.y > 0.93 ? glintAt(place, octDecode(unpack2(surface.x)), normalize(place - gbufferModelViewInverse[3].xyz), light.xyz, coarse) : 0.0;                       // 天光差一点点就不画：水底的沙子不该闪
        if (spark > 0.03) data.z = surfaceTag(data.x, M_GLINT, spark);
    }
#endif
    if (what == 10034) color.rgb *= mix(1.0, pow(0.25 + 0.75 / max(max(tint.r, max(tint.g, tint.b)), 0.2), 2.2), smoothstep(0.70, 0.80, min(c.r, min(c.g, c.b))));                 // 雪很亮，光在角落里来回弹：游戏自己给角落压的那层暗减掉大半，不然和光影的叠在一起，贴着地的雪层边上黑成一条线
    if ((FOOTPRINTS > 0 || SNOW_RELIEF > 0.0) && what == 10034 && dot(place, place) < 900.0 && octDecode(unpack2(surface.x)).y > 0.9) {                 // 真的雪、沙子。冰踩不出印子，它是蓝的，按颜色认
        vec3 mean = textureLod(gtexture, sprite.xy, min(max(light.w, 0.0), 4.0)).rgb;                             // 整张贴图大概什么颜色
        bool snowy = min(mean.r, min(mean.g, mean.b)) > 0.78 && abs(mean.b - mean.r) < 0.09;
        if (snowy || FOOTPRINTS > 1 && mean.r > mean.b + 0.06) {
            Pit pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
#if FOOTPRINTS > 0
            pit = pitAt(place, normalize(gbufferModelViewInverse[3].xyz - place), light.xyz, (snowy ? 3.0 : 2.0) * FOOTPRINT_DEPTH, snowy ? 0.20 : 0.08);
#endif
            float seen = smoothstep(30.0, 22.0, length(place));
            if (pit.deep > 0.0 || snowy && SNOW_RELIEF > 0.0) {
                vec3 was;
                vec2 l;
                int m;
                float v;
                readSurface(data, was, l, m, v);
                if (pit.deep > 0.0) {
                    vec2 there = sprite.xy + (fract(place.xz + fract(cameraPosition.xz)) * 2.0 - 1.0) * sprite.zw;
                    if (sprite.z > 0.0 && distance(there, uv) < sprite.z * 0.02) color.rgb *= toLinear(textureLod(gtexture, sprite.xy + (fract(place.xz + fract(cameraPosition.xz) + pit.shift) * 2.0 - 1.0) * sprite.zw, 0.0).rgb) / max(toLinear(textureLod(gtexture, uv, 0.0).rgb), vec3(0.02));         // 坑底的颗粒跟着坑底走，不浮在面上
                    color.rgb *= troddenTint(pit.deep * seen, snowy) * mix(1.0, pit.open, 0.75 * seen);
                    if (m == M_GLINT) { m = M_BLOCK; v = 0.0; }                                   // 踩实了的雪和沙不闪
                    data.a = packCarve(mix(1.0, pit.lit, seen), true);
                } else {
                    vec2 roll = rollAt(flakes(snowCell(place)));                                  // 没踩过的雪面，缓缓起伏
                    pit.n = normalize(vec3(roll.x, 0.8, roll.y));
                }
                data.x = pack2(octEncode(normalize(mix(vec3(0.0, 1.0, 0.0), pit.n, seen))));
                data.z = surfaceTag(data.x, m, v);
            }
        }
    }
#ifdef MARKED
    vec3 mx = dFdx(place), my = dFdy(place);
    vec2 hx = dFdx(lm), hy = dFdy(lm);
    if (ground > 0.999) {
        vec4 mark = spawnMark(place, lm, mx, my, hx, hy);
        color.rgb = mix(color.rgb, mark.rgb, mark.a);
        if (mark.a * 3.0 > ign(gl_FragCoord.xy, frameCounter)) data.z = surfaceTag(data.x, M_GLOW, (mark.a > 0.45 ? 2.0 : 1.0) / 31.0);          // 自己发一点点光，漆黑的地方也看得见。边上用噪点慢慢淡掉
    }
#endif
}
