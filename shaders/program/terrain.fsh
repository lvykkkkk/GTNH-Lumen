#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec3 tint;
flat in vec2 surface;
flat in vec4 sprite;
in vec3 place;
flat in vec4 light;                 // 太阳或月亮的方向；最后一个数是贴图缩小了几级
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
/** 上下左右一个低的都没有，就是孤零零一个暗点（沙子、土路上的），不该陷下去，不然像奶酪。只用在视线碰到的第一格：从那里走到的低处都是和它连着的。 */
bool lonely(vec2 cell, ivec2 corner, vec2 wide, vec3 mean) {
    for (int i = 0; i < 4; i++) {
        vec2 step_ = i < 2 ? vec2(float(i) * 2.0 - 1.0, 0.0) : vec2(0.0, float(i) * 2.0 - 5.0);
        if (lowness(texelFetch(gtexture, corner + ivec2(mod(cell + step_, wide)), 0).rgb, mean) >= 0.24) return false;
    }
    return true;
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
        float det = dx.x * dy.y - dx.y * dy.x, tight = sqrt(abs(det)), wider = max(length(dx), length(dy));          // 一个屏幕像素盖住几个贴图像素：平均下来，和最挤的那个方向
        // 立体效果做到多远。要按平均的算：斜着看地面，贴图只在一个方向上挤，按最挤的算，脚下六七格就没了
        const float REACH = max(CARVE_RANGE / 64.0, 0.5);
        float near = min(saturate(3.0 - 3.0 * length(place) / CARVE_RANGE), saturate(2.5 - 2.5 * tight / REACH));
        if (abs(det) < 1e-7) near = 0.0;                                                                // 贴图坐标缩成一条线的怪方块，算不出方向
        bool carve = CARVE > 0.0 && min(sprite.z * size.x, sprite.w * size.y) > 3.5;
        vec3 mean = vec3(0.5);
        vec2 wide = round(sprite.zw * 2.0 * size), at = (uv - sprite.xy + sprite.zw) * size, cell = floor(at);              // 贴图多大、现在在第几个像素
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
            det = abs(det) < 1e-9 ? 1e-9 : det;
            vec3 t = (px * dy.y - py * dx.y) / det, b = (py * dx.x - px * dy.x) / det;                      // 贴图横竖两个方向上，走一个贴图像素在世界里是多少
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
                    vec2 ray = vec2(dot(light.xyz, t) / dot(t, t), dot(light.xyz, b) / dot(b, b)) * unit / max(up, 0.10), here = at + go * z;
                    ray += vec2(lessThan(abs(ray), vec2(1e-4))) * 1e-4;
                    vec2 c = from, d2 = sign(ray), x2 = (c + max(d2, 0.0) - here) / ray, m2 = abs(1.0 / ray);
                    for (int i = 0; i < 8; i++) {
                        float go2 = min(x2.x, x2.y);
                        if (go2 >= z) break;                                           // 已经出了凹处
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
}
