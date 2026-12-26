// 平地上的积雪：盖到哪、有多厚、边上露出的侧面、脚印。算好放在一张和屏幕一样大的图里（snow_at），光照那一步照着画。
// 单独拆出来是因为它最占寄存器：写在光照里的话，哪怕眼前没有雪，整个光照都要慢一成多。没有雨雪的时候，这一步一进来就走
#include "/lib/common.glsl"
#if defined NETHER || defined END
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#ifdef COLORED_LIGHT
#define TOPS_READ
#endif
#include "/lib/weather.glsl"
#include "/lib/season.glsl"
#include "/lib/snowmap.glsl"
#define NOISE_READY
uniform sampler2D noisetex;
#include "/lib/tracks.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const vec2 workGroupsRender = vec2(1.0, 1.0);
layout(rg32ui) writeonly uniform uimage2D snow_img;
uniform sampler2D depthtex0, colortex1;
uniform vec3 shadowLightPosition;
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform usampler2D glass_at;
uniform usampler3D voxel_at;
#endif

const int NOWHERE = -10000;             // 没有记下这个面的灯光，见 lightOf
/** 这一小格有多少灯光、天光。storey 是方块在第几层；没有记下来的，就用屏幕上这个像素自己的 lm。 */
vec2 lightOf(ivec2 cell, int storey, vec2 lm) {
#ifdef TOPS_READ
    if (storey != NOWHERE) return topLight(cell, storey);
#endif
    return lm;
}
/** 雪盖到了哪，见 overAt。bare 是没有雪时的 levelAt，much 是空旷的地方积了多少，lm 是这里的灯光、天光。 */
float levelOf(float bare, float much, vec2 lm) { return bare + much * keeps(lm) * 1.15; }

/** 光影盖上去的雪，边上看得出厚度：露出一截侧面，在旁边的地上投下影子。
    c 是这一小格，p 是它在世界里的位置，storey 和 lm 见 lightOf，much 是空旷的地方积了多少（后两个数是往东、往南走一小格它变多少），spill 是旁边的薄雪漫到了哪（xy 是往东、往南走一小格它变多少），thick 是雪比地面高出几小格。on 返回这里有没有雪，grain 是这一小格的深浅。 */
Pit snowAt(vec3 place, vec3 eye, vec3 light, ivec2 c, vec2 p, int storey, vec2 lm, vec3 much, vec3 spill, float thick, out float on, out float grain) {
    Pit pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
    vec4 f = flakes(c);
    vec2 roll = rollAt(f);
    float over = overAt(ownAt(c), max(levelOf(levelAt(p, 0.0), much.x, lm), spill.z));
    on = 1.0;
    grain = f.a;
    if (over > 0.115) {                                                                         // 雪地中间，绝大多数地方到这里就算完了
        pit.n = normalize(vec3(roll.x, 0.8, roll.y));
        return pit;
    }
// 往旁边走 d 小格，雪盖到了哪。要和那一格自己算出来的一样，估算的不行：相邻两格对不上，雪边会碎成一条条的
#define LEVEL(d) max(levelOf(levelAt(p + vec2(d) / 16.0, 0.0), much.x + dot(much.yz, vec2(d)), lightOf(c + (d), storey, lm)), spill.z + dot(spill.xy, vec2(d)))
    vec2 at = fract((place.xz + fract(cameraPosition.xz)) * 16.0), go = -eye.xz / max(eye.y, 0.12), ray = light.xz / max(light.y, 0.06);
    go = mix(go, vec2(1e-4), vec2(lessThan(abs(go), vec2(1e-4))));
    ray = mix(ray, vec2(1e-4), vec2(lessThan(abs(ray), vec2(1e-4))));
    if (over < -0.05 * (1.5 + thick * min(max(length(go), min(length(ray), 4.0)), 6.0))) {       // 光地中间：眼睛和太阳都看不到旁边的雪
        on = 0.0;
        pit.open = 1.0 - 0.06 * thick;
        return pit;
    }
    vec2 dirs = sign(go), next = (max(dirs, 0.0) - at) / go, more = abs(1.0 / go);
    ivec2 d = ivec2(0);
    float low = edgeAt(over, thick), z = low;
    vec3 wall = vec3(0.0);
    on = step(0.0, over);
    for (int i = 0; i < 10; i++) {                                                              // 顺着视线往下走，看先碰到底还是先碰到旁边的雪
        float leave = min(next.x, next.y);
        if (low <= leave) { z = low; break; }
        bool side = next.x < next.y;
        ivec2 to = d + (side ? ivec2(dirs.x, 0) : ivec2(0, dirs.y));
        float own = overAt(ownAt(c + to), LEVEL(to)) + (on > 0.5 ? 0.002 : -0.002), deeper = edgeAt(own, thick);              // 正好压在界线上的，跟着眼前这一格算，不然两格各说各的，碎成一片小点
        z = leave;
        grain = flakes(c + to).a;
        if (deeper < z) { if (on < 0.5) wall = side ? vec3(-dirs.x, 0.0, 0.0) : vec3(0.0, 0.0, -dirs.y); on = max(on, step(0.0, own)); break; }              // 碰到的是雪的侧面
        on = step(0.0, own);
        d = to;
        low = deeper;
        if (side) next.x += more.x; else next.y += more.y;
    }
#define LOW(d) edgeAt(overAt(ownAt(c + (d)), LEVEL(d)), thick)
    vec4 round_ = vec4(LOW(d + ivec2(1, 0)), LOW(d - ivec2(1, 0)), LOW(d + ivec2(0, 1)), LOW(d - ivec2(0, 1)));                 // 四邻有多低
    bool upright = dot(wall, wall) > 0.5;
    pit.n = upright ? wall : normalize(vec3((round_.x - round_.y) / 1.3 + roll.x / 0.8, 1.0, (round_.z - round_.w) / 1.3 + roll.y / 0.8));
    if (on > 0.5 && dot(light, pit.n) <= 0.0) pit.lit = 0.0;
    else if (light.y > 0.02) {                                                                  // 往太阳走，被旁边的雪挡住的晒不到
        vec2 here = clamp(at + go * z, vec2(d) + 0.001, vec2(d) + 0.999);
        dirs = sign(ray); next = (vec2(d) + max(dirs, 0.0) - here) / ray; more = abs(1.0 / ray);
        for (int i = 0; i < 6; i++) {
            float up = min(next.x, next.y);
            if (up >= z) break;
            if (next.x < next.y) { d.x += int(dirs.x); next.x += more.x; } else { d.y += int(dirs.y); next.y += more.y; }
            pit.lit = min(pit.lit, 1.0 - smoothstep(0.25, 1.0, z - up - LOW(d)));
            if (pit.lit <= 0.0) break;
        }
    }
    pit.open = 1.0 - 0.12 * dot(clamp((vec4(z) - round_) * 0.5, 0.0, 1.0), vec4(1.0)) - 0.06 * z - (upright ? 0.16 * saturate(z / thick) : 0.0);
    pit.lit = max(pit.lit, 0.20 * on);                                                          // 雪透光，影子里不会全黑
    if (on > 0.5) { pit.n = normalize(pit.n + vec3(0.0, 0.16, 0.0)); if (upright || max(max(round_.x, round_.y), max(round_.z, round_.w)) > thick * 0.999) on = 0.66; }              // 紧挨着光地的那一格只薄薄蒙着一层，透出一点底下，不像一张剪出来的白垫子
    return pit;
}


#if SNOW_LAYER == 1 && defined COLORED_LIGHT
/** 原版那层薄雪往旁边没雪的地上漫出去一点，边才化得开，不是方方正正的一块。z 是漫到了哪（见 overAt），没有就是 -1；xy 是往东、往南走一小格它变多少。 */
vec3 spillAt(vec3 world) {
    const vec3 NONE = vec3(0.0, 0.0, -1.0);
    vec3 p = world + vec3(0.0, 0.5, 0.0);
    if (!nearEnough(p) || isSnow(texelFetch(voxel_at, voxelCell(p), 0).r)) return NONE;               // 就是薄雪自己的，不用再看
    vec2 f = (floor(fract((p + cameraPosition).xz) * 16.0) + 0.5) / 16.0, way = vec2(0.0);
    float near_ = 1.0;
    for (int i = 0; i < 9; i++) {
        if (i == 4) continue;
        vec2 o = vec2(float(i % 3), float(i / 3)) - 1.0;
        if (!isSnow(texelFetch(voxel_at, voxelCell(p + vec3(o.x, 0.0, o.y)), 0).r)) continue;
        vec2 a = abs(o) * mix(f, 1.0 - f, step(0.5, o));                                          // 离那一格的雪还有多远
        float d = length(a);
        if (d < near_) { near_ = d; way = -o * a / d; }
    }
    return near_ < 1.0 ? vec3(way * (-0.58 / 16.0), 0.73 - 0.58 * near_) : NONE;
}
#endif

void main() {
    float winter = winterSnow();
    bool weather = max(rain_white * SNOW_COVER, winter) > 0.01, layer = false;                 // 只下雨不积雪的，不用算。light.fsh 里读这张图的条件要和这里一样
#if SNOW_LAYER == 1 && defined COLORED_LIGHT
    layer = max(texelFetch(glass_at, ivec2((frameCounter & 3) + 4, 0), 0).r, texelFetch(glass_at, ivec2(((frameCounter + 3) & 3) + 4, 0), 0).r) > 0u;
#endif
    ivec2 px = ivec2(gl_GlobalInvocationID.xy);
    if (!weather && !layer || px.x >= int(viewWidth) || px.y >= int(viewHeight)) return;
    vec3 n;
    vec2 lm;
    int mat;
    float param;
    vec4 data = texelFetch(colortex1, px, 0);
    if (!readSurface(data, n, lm, mat, param) || !snowGround(n, mat, carvedSide(data.a)) || !(weather && lm.y > 0.85 || layer)) return;
    float depth = texelFetch(depthtex0, px, 0).r;
    if (depth < 0.56 || depth >= 1.0) return;
    vec3 world = worldFromView(viewFromScreen(vec3((vec2(px) + 0.5) / vec2(viewWidth, viewHeight) - jitter() * 0.5, depth))), spill = vec3(0.0, 0.0, -1.0);             // spill 是旁边原版的薄雪漫过来多少
    vec2 p = (world + cameraPosition).xz, middle = (floor(p * 16.0) + 0.5) / 16.0;                           // 雪的边和贴图的像素对齐，连成一片一片的
    ivec2 cell = snowCell(world);
    int storey = NOWHERE;
    float dist = length(world), close = smoothstep(70.0, 25.0, dist), much = 0.0;
    vec2 change = vec2(0.0);
    if (weather && lm.y > 0.85) {
        vec3 here = world + vec3(middle.x - p.x, 0.0, middle.y - p.y) * close;
        vec2 falls = fallsAt(here);
        much = fallen(falls, winter);
        if (max(falls.x, falls.y) < 0.99) change = (vec2(fallen(fallsAt(here + vec3(0.25, 0.0, 0.0)), winter), fallen(fallsAt(here + vec3(0.0, 0.0, 0.25)), winter)) - much) * 0.25;            // 沙漠、雪原的交界：雪越来越薄
    }
#ifdef TOPS_READ
    if (much > 0.0 && max(abs(world.x), abs(world.z)) < 60.0 && abs(world.y) < 30.0) {                       // 整块的面都记着四个角的灯光。对不上的是柱子、栅栏这些不满一格的，没有记
        int s = int(floor(world.y + cameraPosition.y - 0.02));
        vec2 told_ = topLight(cell, s);
        if (abs(told_.x - lm.x) < 0.16 && abs(told_.y - lm.y) < 0.10) { storey = s; lm = dist < 30.0 ? told_ : mix(lm, told_, close); }
    }
#endif
    float white = much * keeps(lm);
#if SNOW_LAYER == 1 && defined COLORED_LIGHT
    if (layer) spill = spillAt(world);
#endif
    uvec2 told = uvec2(0u);
    if (white > 0.01 || spill.z > 0.0) {                                  // 露天朝上的面慢慢变白：先是一块一块的，后来连成片
        Pit pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
        float laid = 0.0, grain = 0.5;
        if (dist < 30.0) {                                                // 近处的有厚度，踩得出脚印
            vec3 eye = normalize(gbufferModelViewInverse[3].xyz - world), light = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
#if FOOTPRINTS > 0
            pit = pitAt(world, eye, light, FOOTPRINT_DEPTH * (2.40 + 0.60 * smoothstep(0.25, 0.90, rain_white * SNOW_COVER)), 0.20);                 // 冬天的薄雪、刚开始积的雪，踩不了多深
#endif
            if (pit.deep > 0.0 || SNOW_RELIEF <= 0.0) {
                ivec2 there = snowCell(world + vec3(pit.shift.x, 0.0, pit.shift.y));
                vec4 f = flakes(there);
                grain = f.a;
                laid = step(0.0, overAt(ownAt(there), max(levelOf(levelAt(middle + vec2(there - cell) / 16.0, 0.0), much, lightOf(there, storey, lm)), spill.z)));
                if (laid < 0.5) pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));                 // 没积雪的地方没有坑
            } else pit = snowAt(world, eye, light, cell, middle, storey, lm, vec3(much, change), spill, SNOW_RELIEF * mix(1.3, 2.2, smoothstep(0.25, 0.90, max(white, (spill.z - 0.11) * 1.6))) * mix(0.15, 1.0, smoothstep(28.0, 9.0, dist)), laid, grain);                // 远处慢慢变薄：斜着看过去，雪一厚，露出来的地面就全被挡住，走近了才忽然冒出来
        } else {
            float level = max(levelAt(close > 0.0 ? mix(p, middle, close) : p, white), spill.z), over = 0.0;
            if (close < 1.0) over = overAt(textureLod(snow_cover, p / 64.0, 0.0).r, level);
            if (close > 0.0) { vec4 f = flakes(cell); grain = f.a; over = mix(over, overAt(ownAt(cell), level), close); }
            laid = smoothstep(-mix(0.14, 0.005, close), mix(0.10, 0.005, close), over);
        }
        told = packLaid(laid, grain, pit.deep, pit.lit, pit.open, pit.n);
    }
    imageStore(snow_img, px, uvec4(told, 0u, 0u));
}
#endif
