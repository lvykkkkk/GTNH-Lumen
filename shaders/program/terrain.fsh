#include "/lib/common.glsl"
#include "/lib/card.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec3 tint, place;
flat in uint face, wall;            // 这个面的法线、材质、各种记号，见 card.glsl
flat in int tag;                    // 低 16 位是 block.properties 里的编号，再往上是这个面旁边哪里有薄雪，见 tracks.glsl
#ifndef CUTOUT
in float whole;                     // 1 是铺满方块的一整面
flat in uvec3 cut;                  // 贴图在图集里从哪一格开始、有多大，图集有多大
flat in uvec2 axes;                 // 贴图的横着朝哪边，这个面朝哪边
flat in vec2 sunRay;                // 阳光每往外走一格，在贴图上横着、竖着走几格
flat in vec2 usual;                 // 整张贴图平常多亮、多鲜艳
#endif
#if defined ORE_PULSE && (defined GLOWING_ORES || MODE == 1)
flat in float pulse;
#endif
#include "/lib/season.glsl"
#ifdef SEASONAL
flat in uvec4 hues;                 // 这个季节草木的颜色怎么改，见 season.glsl 的 seasonShift
#endif
#include "/lib/lava.glsl"
#include "/lib/sparkle.glsl"
uniform vec3 shadowLightPosition;
uniform float sunAngle;
/** 太阳或月亮的方向。整屏都一样，用到时现算，不占着地方。 */
vec3 sunward() { return normalize(mat3(gbufferModelViewInverse) * shadowLightPosition); }
#define PIT_SUN sunward()
#include "/lib/tracks.glsl"
#include "/lib/marks.glsl"
#ifdef SNOW_EDGES
#define TOPS_READ
#include "/lib/toplight.glsl"
#endif
#ifdef MARKED
in float ground;
#endif
/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;

#ifdef SNOW_EDGES
/** top 上面积了多少光影画的雪，和 snow.csh 算的一样：屋檐下、灯旁边积不住。top 是盖着雪的那个顶面上的一点，往下挪了一丝。 */
float lying(vec3 top) {
    float white = float(tag >> 25) / 63.0;
    if (white <= 0.0) return 0.0;
    vec2 there = topLight(snowCell(top), int(floor(top.y + fract(cameraPosition.y))) + int(floor(cameraPosition.y)));
    return white * keeps(abs(there.x - lm.x) < 0.30 && abs(there.y - lm.y) < 0.20 ? there : lm);         // 顶面还没画过的，没有记下来，差得很远，就用这里自己的
}
/** 侧面上的这一点，雪是从哪个顶面上来的：上半截是从自己头顶挂下来的，下半截是在跟前的地上堆起来的。 */
vec3 topOf(vec3 n) { return rowAt(place) > 8.5 ? place - n * 0.03 - vec3(0.0, 3e-5, 0.0) : place + n * 0.03 - vec3(0.0, 1.0, 0.0); }
/** 这一小格盖着挂下来、堆起来的雪。n 是这个面朝哪边，drape 见 drapeAt。 */
void snowed(vec3 n, vec3 drape, out vec3 paint, out uint facing, out uint made, out float mark) {
    paint = vec3(0.76, 0.81, 0.89) * (n.y > 0.5 ? 1.0 : 1.0 + (flakes(snowCell(place - n * 0.03) + ivec2(rowAt(place) * vec2(5.0, 11.0))).a - 0.5) * 0.10);
    facing = foldNormal(normalize(n + vec3(abs(n.x) > 0.5 ? 0.0 : drape.z, drape.y, abs(n.x) > 0.5 ? drape.z : 0.0) * min(SNOW_RELIEF, 1.5)));
    made = uint(M_BLOCK);
    mark = n.y > 0.5 ? packSnowTop(1.0) : packCarve(1.0, false);
}
#endif

#ifdef PBR_PACK
uniform sampler2D normals, specular;    // 材质包画的凹凸和反光，格式是 LabPBR
/** 反光图：红是光滑度，绿 230 以上是金属，透明度是自己发多少光（255 是不发光）。返回材质编号和参数，见 card.glsl。 */
uint polished(vec4 s) { return s.a > 0.004 && s.a < 0.998 ? material(M_GLOW, s.a) : uint(M_PBR) | uint(saturate(s.r) * 15.0 + 0.5) + (s.g > 0.9 ? 16u : 0u) << 4; }
#endif

#ifndef CUTOUT
// ---------- 立体贴图 ----------
// 循环里一直留着的数越少，显卡同时能算的像素越多，所以这里省得很细：格子都用图集里的整数坐标，方向都换算到贴图的横、竖、往外三个方向上

float vivid(vec3 c) { float hi = max(c.r, max(c.g, c.b)); return (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.05); }
/** 这个颜色在整张贴图里算多低，0 是表面。比整张贴图暗的是缝；比整张贴图灰的也是缝（砖墙的灰缝），更鲜艳的是砖本身、矿石的矿点。 */
float lowness(vec3 c) { float rich = vivid(c) * 3.0 - usual.y; return max(max(2.3 - luma(c) * usual.x, 0.0) - max(rich, 0.0), -rich); }
/** 是不是慢慢变暗的（机器外壳上光滑的明暗过渡），不是缝。和自己周围 8×8 或者 4×4 的平均差不多就是；缝和周围差得多。 */
bool smoothly(vec3 c, ivec2 texel) {
    if ((wall & 15u * LEVELS) < 3u * LEVELS) return false;
    float l = luma(c);
    return abs(luma(texelFetch(gtexture, texel >> 3, 3).rgb) - l) < 0.13 * max(l, 0.05) || abs(luma(texelFetch(gtexture, texel >> 2, 2).rgb) - l) < 0.08 * max(l, 0.05);
}
/** 走到旁边一块去了的格子，换成这张贴图里对应的那一格。 */
ivec2 homed(ivec2 texel) {
    ivec2 low = unfold(cut.x), wide = unfold(cut.y);
    return texel + wide * (ivec2(lessThan(texel, low)) - ivec2(greaterThanEqual(texel, low + wide)));
}
/** 这一格贴图像素陷下去多深，0 到 1。分成四级，免得到处是碎小的台阶。 */
float sunk(ivec2 texel) {
#ifdef PBR_PACK
    if ((wall & MAPPED) != 0u) return 1.0 - texelFetch(normals, texel, 0).a;
#endif
    vec3 c = texelFetch(gtexture, texel, 0).rgb;
    float own = lowness(c);
    return own < 0.24 || smoothly(c, texel) ? 0.0 : floor(saturate(own - 0.12) * 4.0 + 0.5) * 0.25;
}
bool leafy(vec3 c) { return c.g > max(c.r, c.b) * 1.06; }
/** 从贴图这一边走出去，再从对边走进来，两头对不对得上。草方块的侧面上边是草、下边是土，绕过去的话，土的底下会漏出一条绿线。 */
bool joins(ivec2 a, ivec2 b) { return leafy(texelFetch(gtexture, homed(a), 0).rgb) == leafy(texelFetch(gtexture, homed(b), 0).rgb); }
/** 上下左右一个低的都没有，就是孤零零一个暗点（沙子、土路上的），不该陷下去，不然像奶酪。只用在视线碰到的第一格：从那里走到的低处都是和它连着的。 */
bool lonely(ivec2 texel) {
    for (int i = 0; i < 4; i++) if (lowness(texelFetch(gtexture, homed(texel + (i < 2 ? ivec2(i * 2 - 1, 0) : ivec2(0, i * 2 - 5))), 0).rgb) >= 0.24) return false;
    return true;
}
/** 四边外面是什么，见 terrain.vsh 的 wallEnds。不满一格的方块，四边都算到头。 */
uint endsOf() {
#ifdef COLORED_LIGHT
    return whole > 0.999 ? wall & 255u : 15u * RIMS;
#else
    return 0u;
#endif
}
/** 墙的最外沿有几格宽：一格方块的十六分之一。那里不往下陷：很多方块贴图最外一圈是黑边，陷下去的话，黑边还贴在方块原来的外沿上，看着像外面又套了一层壳。 */
ivec2 rimLow(uint ends, ivec2 wide) { return ivec2((ends & RIMS) != 0u ? wide.x + 15 >> 4 : 0, (ends & RIMS << 2) != 0u ? wide.y + 15 >> 4 : 0); }
ivec2 rimHigh(uint ends, ivec2 wide) { return ivec2((ends & RIMS << 1) != 0u ? wide.x >> 4 : 0, (ends & RIMS << 3) != 0u ? wide.y >> 4 : 0); }
/** 从 texel 出发，走到多远时会碰到墙的最外沿、贴图的边：到那时才用得着细看（beyond），路上不用每一步都比。go 是横着、竖着走一格算多远（带正负，正的往右、往下），next 是走到横着、竖着的下一格算多远。 */
float checkAt(uint ends, ivec2 texel, vec2 go, vec2 next) {
    ivec2 wide = unfold(cut.y), low = unfold(cut.x), high = low + wide - rimHigh(ends, wide);
    low += rimLow(ends, wide) - 1;
    vec2 at = next + abs(go) * vec2((go.x > 0.0 ? high.x - texel.x : texel.x - low.x) - 1, (go.y > 0.0 ? high.y - texel.y : texel.y - low.y) - 1);
    return min(at.x, at.y) * 0.9999 - 1e-4;                                                          // 宁可早一点点看，不能漏
}
/** texel 这一格是哪里：0 是贴图里面，没什么特别；1 是墙的最外沿，不陷下去；2 是出了贴图的边，外面还是同一面墙，接着往下一块的贴图里走；3 是墙角、拐角、方块不满一格，到此为止。
    不分清楚的话，会照着贴图另一头画出一片立着的薄边，可那里根本没有方块。 */
int beyond(uint ends, ivec2 texel) {
    ivec2 wide = unfold(cut.y);
    texel -= unfold(cut.x);
    if (texel.x < 0 || texel.y < 0 || texel.x >= wide.x || texel.y >= wide.y) return (ends & GOES << (texel.x < 0 ? 0 : texel.x >= wide.x ? 1 : texel.y < 0 ? 2 : 3)) != 0u ? 2 : 3;
    return any(lessThan(texel, rimLow(ends, wide))) || any(greaterThanEqual(texel, wide - rimHigh(ends, wide))) ? 1 : 0;
}
/** 走到旁边一块去了以后，那个方向上两头都当成还是同一面墙。state 见 main 里往凹处走的那一段。 */
uint endsAfter(int state) {
    uint ends = endsOf();
    if ((state & 64) != 0) ends = ends & ~(3u * RIMS) | 3u * GOES;
    if ((state & 128) != 0) ends = ends & ~(12u * RIMS) | 12u * GOES;
    return ends;
}
#ifdef PBR_PACK
#define MAPPED_HERE ((wall & MAPPED) != 0u)
#else
#define MAPPED_HERE false
#endif
/** 最深陷下去几个贴图像素。 */
#define DEEPEST (CARVE * 1.5 / 16.0 * float(min(int(cut.y & 65535u), int(cut.y >> 16))))
/** 这里看不看得出灯光：夜里、屋里、洞里才看得出，大白天的露天看不出来，不用算。日出日落时慢慢接上。 */
float lampSeen() { return max(sunAngle < 0.25 ? smoothstep(0.03, 0.0, sunAngle) : smoothstep(0.46, 0.50, sunAngle), smoothstep(-0.10, 0.15, lm.x - lm.y)); }
#endif

void main() {
#ifdef TAA
    vec4 c = texture(gtexture, uv, -0.6);
#else
    vec4 c = texture(gtexture, uv);
#endif
#if defined CUTOUT && defined SEASONAL
    float buds = length(fwidth(place)) * 8.0;                   // 一个屏幕像素盖住几朵花，见 season.glsl 的 opened。求变化率要放在分支外面
#endif
#ifdef CUTOUT
    if (c.a < 0.1 && (tag < 65536 || (tag & 65535) == 10036)) discard;
#endif
    // 颜色、法线、材质、方块光、立体贴图的记号，最后一起写出去
    vec3 paint = toLinear(c.rgb * tint);
    uint facing = face & 65535u, made = face >> 16;
    float lamp = lm.x, mark = 1.0;
#if defined CUTOUT && defined SNOW_EDGES
    vec3 drape = vec3(0.0);                                                                 // 挂在树叶边上的雪；还有草方块侧面上单独画的那圈草边，不然它会盖在挂着的雪上面
    if (tag > 65535 && (tag & 65535) != 10036) {
        vec3 n = unfoldNormal(facing);
        int hint = tag >> 16 & 511;
        drape = n.y > 0.5 ? vec3(strayAt(place, hint, lying(place - vec3(0.0, 0.02, 0.0))), 0.0, 0.0) : drapeAt(place, n, hint, lying(topOf(n)), (tag & 65535) == 10004);
        if (drape.x > 0.5) snowed(n, drape, paint, facing, made, mark);
        else if (c.a < 0.1) discard;                                                         // 树叶的洞，挂着雪的地方要补实
    }
    if (drape.x < 0.5) {
#endif
#ifndef CUTOUT
    // 下面一段里，一直留着的数能少一个是一个：要用时能从这个面的记号里现算的，就不先算好放着
#ifdef PBR_PACK
    const bool ALWAYS = true;           // 用材质包的话，反光和凹凸都要读
#else
    const bool ALWAYS = false;
#endif
    if ((ALWAYS || RELIEF > 0.0 || CARVE > 0.0) && (wall & RAISED) != 0u) {
        vec2 at = uv * vec2(unfold(cut.z)) - vec2(unfold(cut.x)), dx = dFdx(at), dy = dFdy(at);                // 在贴图的第几格；一个屏幕像素走几个贴图像素。求变化率的都放在分支外面，不然显卡会两边都跑，慢很多
        float det = dx.x * dy.y - dx.y * dy.x, tight = sqrt(abs(det)), wider = sqrt(max(dot(dx, dx), dot(dy, dy)));          // 一个屏幕像素盖住几个贴图像素：平均下来，和最挤的那个方向
        vec2 rise = LAMP_RELIEF > 0.0 ? (vec2(dy.y, -dy.x) * dFdx(lm.x) + vec2(-dx.y, dx.x) * dFdy(lm.x)) / det : vec2(0.0);                // 在贴图上横着、竖着走一格，方块光亮多少
        // 立体效果做到多远。要按平均的算：斜着看地面，贴图只在一个方向上挤，按最挤的算，脚下六七格就没了
        const float REACH = max(CARVE_RANGE / 64.0, 0.5);
        float near = min(saturate(3.0 - 3.0 * length(place) / CARVE_RANGE), saturate(2.5 - 2.5 * tight / REACH));
        if (abs(det) < 1e-7) near = 0.0;                                                                // 贴图坐标缩成一条线的怪方块，算不出方向
        ivec2 texel = unfold(cut.x) + clamp(ivec2(floor(at)), ivec2(0), max(unfold(cut.y) - 1, ivec2(0)));
        bool carve = (wall & CARVED) != 0u;
#ifdef PBR_PACK
        vec4 bump = vec4(0.5, 0.5, 1.0, 1.0);
        if (near > 0.0 && MAPPED_HERE) {
            bump = texelFetch(normals, texel, 0);
            carve = carve && bump.a < 0.995;                                                            // 本来就在表面，不用往里走
        }
#endif
        if (near > 0.0 && carve && !MAPPED_HERE && (lowness(c.rgb) < 0.24 || smoothly(c.rgb, texel) || lonely(texel))) near = 0.0;                    // 本来就在表面，不用往里走。大多数像素在这里就结束了
        if (near > 0.0) {
            vec3 q;                                                                                     // 碰到的那一面朝哪边：贴图的横、竖、往外各多少
            float lit;
            uint lampTo = 0u;                                                                           // 灯在贴图的哪边、有多偏，两个数并在一起
            if (LAMP_RELIEF > 0.0 && lm.x > 0.02) {
                // 灯光斜着照过来，朝着灯的一面亮一点、背着的一面暗一点，平的地方不变。灯在哪边：方块光往哪边变亮，灯就在哪边。一格差不到一级的，是好几盏灯混在一起，不分方向
                float seen = lampSeen();
                if (seen > 0.0) {
                    rise *= whole > 0.999 ? vec2(unfold(cut.y)) : vec2(max(max(int(cut.y & 65535u), int(cut.y >> 16)), 16));                               // 换成走一整格方块
                    float fast = length(rise);
                    lampTo = packHalf2x16(rise * (0.17 * LAMP_RELIEF * smoothstep(0.010, 0.050, fast) / max(fast, 1e-6) * seen));
                }
            }
            if (carve && beyond(endsOf(), texel) == 0) {
                // 从眼睛往凹处里走，一格一格地看先碰到底还是先碰到侧壁。深浅都按最深的地方算 1
                int state = tight < 0.6 ? 0 : 256;                                                      // 低四位数走了几步；16、32 是横着、竖着走碰到了侧壁；64、128 是横着、竖着走到旁边一块去了；256 是太远了，不看影子
                vec4 t = unpackSnorm4x8(axes.x);
                vec3 n = unpackSnorm4x8(axes.y).xyz, eye = normalize(gbufferModelViewInverse[3].xyz - place);
                vec2 go = -vec2(dot(eye, t.xyz), dot(eye, cross(t.xyz, n)) * t.w * (whole > 0.999 ? float(int(cut.y >> 16)) / float(int(cut.y & 65535u)) : 1.0)) / max(dot(eye, n), 0.12);       // 视线每深入一个贴图像素，横着、竖着走几个
                go += vec2(lessThan(abs(go), vec2(1e-4))) * 1e-4;
                go = 1.0 / (go * DEEPEST * near);                                                       // 横着、竖着走一格，视线深入多少
                at -= floor(at);
                vec2 next = abs(go) * mix(at, 1.0 - at, vec2(greaterThan(go, vec2(0.0))));              // 深入多少时，碰到横着、竖着的下一格
                float check = checkAt(endsOf(), texel, go, next), low = sunk(texel), z = 0.0;
                while ((state & 15) < 14) {
                    z = min(next.x, next.y);
                    if (low <= z) { z = low; break; }                                                   // 碰到这一格的底
                    bool side = next.x < next.y;
                    if (side) texel.x += go.x > 0.0 ? 1 : -1; else texel.y += go.y > 0.0 ? 1 : -1;
                    int there = z > check ? beyond(endsAfter(state), texel) : 0;
                    if (there > 1) {
                        ivec2 was = texel;
                        if (side) was.x -= go.x > 0.0 ? 1 : -1; else was.y -= go.y > 0.0 ? 1 : -1;
                        if (there == 3 || !joins(was, texel)) { texel = was; z = low; break; }          // 墙到头了：底一直平着通到边上
                        texel = homed(texel);
                        state |= side ? 64 : 128;
                        check = checkAt(endsAfter(state), texel, go, next + vec2(side, !side) * abs(go));
                    }
                    low = there == 1 ? 0.0 : sunk(texel);
                    if (low < z) { state |= side ? 16 : 32; break; }                                     // 碰到下一格的侧壁
                    if (side) next.x += abs(go.x); else next.y += abs(go.y);
                    state++;
                }
                float deep = DEEPEST * near;                                                            // 最深的地方陷下去几个贴图像素
                lit = 1.0;
#if !defined NETHER && defined SHADOWS
                // 从碰到的地方往太阳走，看会不会被旁边高起来的挡住。太远的不看，凹处里的影子还不到一个像素宽；看不到天的地方也不看
                if ((state & 256) == 0 && z * deep > 0.05 && sunRay.x < 1e8 && lm.y > 0.015 && ((state & 48) == 0 || ((state & 16) != 0 ? go.x * sunRay.x : go.y * sunRay.y) < 0.0)) {
                    ivec2 from = texel;
                    if ((state & 16) != 0) from.x -= go.x > 0.0 ? 1 : -1;
                    if ((state & 32) != 0) from.y -= go.y > 0.0 ? 1 : -1;
                    at = clamp((next - z) / abs(go), 0.0, 1.0);                                         // 离前面的边还有多远
                    at = mix(1.0 - at, at, vec2(greaterThan(go * sunRay, vec2(0.0))));
                    vec2 ray = 1.0 / (sunRay * vec2(1.0, whole > 0.999 ? float(int(cut.y >> 16)) / float(int(cut.y & 65535u)) : 1.0) * deep);
                    next = abs(ray) * at;
                    float ends = checkAt(endsAfter(state), from, ray, next);
                    for (int i = 0; i < 8; i++) {
                        float up = min(next.x, next.y);
                        if (up >= z) break;                                                             // 已经出了凹处
                        bool side = next.x < next.y;
                        if (side) { from.x += ray.x > 0.0 ? 1 : -1; next.x += abs(ray.x); } else { from.y += ray.y > 0.0 ? 1 : -1; next.y += abs(ray.y); }
                        int there = up > ends ? beyond(endsAfter(state), from) : 0;
                        if (there == 3) break;                                                          // 墙到头了，外面没有东西挡太阳
                        if ((there == 1 ? 0.0 : sunk(homed(from))) < z - up - 0.02 / deep) { lit = 0.0; break; }
                    }
                }
#endif
                float sharp = saturate(near * 4.0) * saturate(1.7 - wider);                             // 远处用取过平均的颜色，不然会闪
                c.rgb = toLinear(texelFetch(gtexture, texel, 0).rgb * tint);
                if (sharp < 1.0) c.rgb = mix(toLinear(textureLod(gtexture, uv, max(log2(wider) - 0.6, 0.0)).rgb * tint), c.rgb, sharp);
                paint = c.rgb * (1.0 - 0.32 * CARVE_DIM * z * min(deep * 2.0, 1.0));                                // 越深越暗
                q = (state & 16) != 0 ? vec3(go.x > 0.0 ? -1.0 : 1.0, 0.0, 0.0) : (state & 32) != 0 ? vec3(0.0, go.y > 0.0 ? -1.0 : 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
#ifdef PBR_PACK
                bump = texelFetch(normals, texel, 0);
#endif
            } else if (!carve && RELIEF > 0.0 && !MAPPED_HERE) {
                // 亮的像素当成高一点，和旁边的比，算出斜面
                ivec2 last = unfold(cut.x) + unfold(cut.y) - 1;
                vec2 fall = vec2(luma(texelFetch(gtexture, ivec2(min(texel.x + 1, last.x), texel.y), 0).rgb), luma(texelFetch(gtexture, ivec2(texel.x, min(texel.y + 1, last.y)), 0).rgb));
                q = normalize(vec3((luma(c.rgb) - fall) * RELIEF * 1.7 * near, 1.0));
                lit = 1.0;
            } else { q = vec3(0.0, 0.0, 1.0); lit = 1.0; }
#ifdef PBR_PACK
            if (MAPPED_HERE && q.z > 0.99) {                                                                  // 侧壁不用再歪了
                vec2 lean = (bump.xy * 2.0 - 1.0) * near * saturate(1.7 - wider);                         // 远处慢慢变平：不要一下子没了，也不要细得一闪一闪
                q = normalize(vec3(lean, sqrt(max(1.0 - dot(lean, lean), 0.05))));
            }
#endif
            lamp = saturate(lamp * (1.0 + dot(q.xy, unpackHalf2x16(lampTo))));
            vec4 t = unpackSnorm4x8(axes.x);
            vec3 n = unpackSnorm4x8(axes.y).xyz;
            facing = foldNormal(normalize(t.xyz * q.x + cross(t.xyz, n) * (t.w * q.y) + n * q.z));
            mark = packCarve(lit, n.y > 0.9);
        }
#ifdef PBR_PACK
        if (MAPPED_HERE) {
            vec4 shine;
            if (wider > 1.0) {                                                                           // 一个屏幕像素里不止一个贴图像素了，取平均。发不发光还是看自己那一格，不然一颗小灯会把整台机器带亮；一大半是金属就算金属
                float blur = log2(wider);
                shine = textureLod(specular, uv, blur);
                shine.g = step(0.5, shine.g);
                if (shine.a < 0.998 && texelFetch(specular, texel, 0).a > 0.998) shine.a = 1.0;
                bump.b = textureLod(normals, uv, blur).b;
            } else {
                shine = texelFetch(specular, texel, 0);
                if (near <= 0.0) bump.b = texelFetch(normals, texel, 0).b;
            }
            made = polished(shine);
            paint *= 0.25 + 0.75 * bump.b;                                                              // 角落、缝里暗一些
        }
#endif
    }
#elif defined PBR_PACK
    if ((wall & RAISED) != 0u) {                            // 镂空的方块正中间常常是洞，不能只看那一处有没有材质
        vec4 s = textureLod(specular, uv, 0.0);
        if (dot(s, vec4(1.0)) > 0.0) {
            made = polished(s);
            paint *= 0.25 + 0.75 * textureLod(normals, uv, 0.0).b;
        }
    }
#endif
    int what = tag & 65535;
#if defined ORE_PULSE && (defined GLOWING_ORES || MODE == 1)
    if (what == 10030) made = material(M_GLOW, pulse + (ign(gl_FragCoord.xy, frameCounter) - 0.5) / 31.0);               // 两档之间靠每帧换的噪点混出来
#endif
    if (what > 10000) {                                     // 登记过的方块才有下面这些
    if ((SEASON > 0 || GREEN_HUE != 0.0 || GREEN_VIVID != 1.0) && (what <= 10005 || what == 10007 || what == 10008)) {
        // 庄稼、花、树苗是贴图上画好的颜色，不跟着变，熟没熟要看得出来；草和藤的颜色是游戏按地方染上去的，按这个认
#ifdef SEASONAL
        if (what == 10004 || what == 10005 || what == 10008 || grassy(tint)) {
            vec4 flower = vec4(unpackHalf2x16(hues.z), unpackHalf2x16(hues.w));
#ifdef CUTOUT
            if (flower.a > 0.01 && flower.a < 0.99) flower.a = opened(flower.a, place - unfoldNormal(face & 65535u) * 0.01, buds);
#else
            flower.a = opened(flower.a, vec3(0.0), 9.0);                // 树叶设成“流畅”、不透明时走这里，只按几成混
#endif
            paint = verdant(paint, vec4(unpackHalf2x16(hues.x), unpackHalf2x16(hues.y)), flower);
        }
#else
        if (what == 10004 || what == 10005 || what == 10008 || grassy(tint)) paint = verdant(paint, vec4(0.0, 0.0, 0.0, 1.0), vec4(0.0));
#endif
    }
    if ((LAVA_FLOW > 0.0 || LAVA_COLOR != 0.0) && (what == 10011 || what == 10012)) {
        float coarse = max(length(dFdx(place)), length(dFdy(place))) * 16.0;
        paint = molten(paint, place, unfoldNormal(face & 65535u), what == 10011, coarse);
    }
    if (what == 10034 || what == 10036) {                   // 雪、冰、沙子
        bool top = unfoldNormal(face & 65535u).y > 0.9;
#ifndef NETHER
        float coarse = max(length(dFdx(place)), length(dFdy(place))) * 16.0;                // 求变化率的不能放进下面的分支里
        if (SNOW_SPARKLE > 0.0 && lm.y > 0.93) {            // 天光差一点点就不画：水底的沙子不该闪
            float spark = glintAt(place, unfoldNormal(face & 65535u), normalize(place - gbufferModelViewInverse[3].xyz), sunward(), coarse, sunAngle < 0.5 ? 1.0 : 0.35);
            if (spark > 0.03) made = material(M_GLINT, spark);
        }
#endif
#ifdef TAA
        c = texture(gtexture, uv, -0.6);                    // 再取一次：一直留着的话，别的方块也跟着慢
#else
        c = texture(gtexture, uv);
#endif
        float white = smoothstep(0.70, 0.80, min(c.r, min(c.g, c.b))), dim = max(max(tint.r, max(tint.g, tint.b)), 0.2), shade = pow(0.25 * dim + 0.75, 2.2);                 // 雪很亮，光在角落里来回弹：游戏自己给角落压的那层暗减掉大半，不然和光影的叠在一起，贴着地的雪层边上黑成一条线
#if SNOW_LAYER == 1
        float own = top && dot(place, place) < 4900.0 ? 1.0 + (flakes(snowCell(place)).a - 0.5) * 0.10 : mix(1.0, luma(toLinear(c.rgb)) / 0.62, 0.25);                 // 和光影画的积雪一个颜色，侧面留一点点原来的花纹
        paint = mix(paint, vec3(0.76, 0.81, 0.89) * shade * own, white);
#else
        paint *= mix(1.0, shade / pow(dim, 2.2), white);
#endif
        if (white > 0.5 && top) mark = packSnowTop(1.0);
        bool snowy = (wall & SNOWY) != 0u;
        if ((FOOTPRINTS > 0 || SNOW_RELIEF > 0.0) && top && (snowy || FOOTPRINTS > 1 && (wall & SANDY) != 0u) && dot(place, place) < 900.0) {
            float seen = smoothstep(30.0, 22.0, length(place));
#if FOOTPRINTS > 0
            ivec3 now = tracksNow();
            float most = (snowy ? 3.0 : 2.0) * FOOTPRINT_DEPTH;
            Hole h;
            h.low = 0.0;
            if (now.z >= 0) h = holeAt(place, normalize(gbufferModelViewInverse[3].xyz - place), most, now.xy, now.z);
            if (h.low > 0.0) {
#ifndef CUTOUT
                if (axes.x == 0x7F00007Fu && whole > 0.999 && !(SNOW_LAYER == 1 && snowy)) {     // 贴图正正地铺着的：坑底的颗粒跟着坑底走，不浮在面上
                    vec2 at = uv * vec2(unfold(cut.z));
                    paint *= toLinear(texelFetch(gtexture, homed(ivec2(floor(at + h.z / h.go / 16.0 * vec2(unfold(cut.y))))), 0).rgb) / max(toLinear(texelFetch(gtexture, homed(ivec2(floor(at))), 0).rgb), vec3(0.02));
                }
#endif
                Pit pit = pitIn(h, place.y + cameraPosition.y, vec3(0.0), most, snowy ? 0.20 : 0.08, now.z);
                paint *= troddenTint(pit.deep * seen, snowy) * mix(1.0, pit.open, 0.75 * seen);
                if ((made & 15u) == uint(M_GLINT)) made = uint(M_BLOCK);                          // 踩实了的雪和沙不闪
                mark = snowy ? packSnowTop(mix(1.0, pit.lit, seen)) : packCarve(mix(1.0, pit.lit, seen), true);
                facing = foldNormal(normalize(mix(vec3(0.0, 1.0, 0.0), pit.n, seen)));
            } else
#endif
            if (snowy && SNOW_RELIEF > 0.0) {
                vec2 roll = rollAt(flakes(snowCell(place)));                                      // 没踩过的雪面，缓缓起伏
#ifdef SNOW_EDGES
                if (tag > 65535) roll += rimAt(place, tag >> 16) * SNOW_RELIEF;
#endif
                facing = foldNormal(normalize(mix(vec3(0.0, 1.0, 0.0), normalize(vec3(roll.x, 0.8, roll.y)), seen)));
            }
        }
    }
#ifdef SNOW_EDGES
    if (SNOW_LAYER == 1 && what == 10036) {                                                       // 树叶上那层雪露出来的侧面：上沿往上弯，和顶面接得圆
        vec3 n = unfoldNormal(face & 65535u);
        if (abs(n.y) < 0.1) {
            facing = foldNormal(normalize(n + vec3(0.0, fract(place.y + fract(cameraPosition.y) - 3e-5) * 16.0 > 1.0 ? 1.0 : 0.3, 0.0) * min(SNOW_RELIEF, 1.5)));
            made = uint(M_BLOCK);
            mark = packCarve(1.0, false);
        }
    }
#endif
    }
#ifdef SNOW_EDGES
#ifdef CUTOUT
    if (drape.x < -0.5) paint *= 0.72;
    }
#else
    // 挂在边上、堆在墙脚的雪。放在最后算：放前面的话，中间几个数要一直留着，没有雪的地方也会慢
    if (tag > 65535 && what != 10036) {
        vec2 uvx = dFdx(uv), uvy = dFdy(uv);
        vec3 n = unfoldNormal(face & 65535u), drape = whole > 0.999 ? drapeAt(place, n, tag >> 16 & 511, lying(topOf(n)), false) : vec3(0.0);
        if (drape.x < 0.5 && what == 10008 && n.y < 0.5) {                                          // 草方块的侧面自己画着一条雪边，和挂下来的雪一个颜色
            c = textureGrad(gtexture, uv, uvx, uvy);
            if (min(c.r, min(c.g, c.b)) > 0.80) drape = vec3(1.0, 0.0, 0.0);
        }
        if (drape.x > 0.5) {
            snowed(n, drape, paint, facing, made, mark);
            lamp = lm.x;
        } else if (drape.x < -0.5) paint *= 0.72;
    }
#endif
#endif
#ifdef MARKED
    vec3 mx = dFdx(place), my = dFdy(place);
    vec2 hx = dFdx(lm), hy = dFdy(lm);
    if (ground > 0.999) {
        vec4 note = spawnMark(place, lm, mx, my, hx, hy);
        paint = mix(paint, note.rgb, note.a);
        if (note.a * 3.0 > ign(gl_FragCoord.xy, frameCounter)) made = uint(M_GLOW) | (note.a > 0.45 ? 2u : 1u) << 4;          // 自己发一点点光，漆黑的地方也看得见。边上用噪点慢慢淡掉
    }
#endif
    color = vec4(paint, 1.0);
    data = vec4(float(facing) / 65535.0, pack2(vec2(lamp, lm.y)), sealed(facing, made), mark);
}
