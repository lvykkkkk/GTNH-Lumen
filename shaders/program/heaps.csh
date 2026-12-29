// 写实云的立体图（见 lib/cumulus.glsl）第一步：离云面多远。横着 256×256 根柱子，每帧更新挨在一起的十六分之一；人一下子走远了、刚进游戏、每小时归零的时候，过时的当场补上。
// 第二步是 dusk.csh，照着这张图算哪里晒得到太阳。分成两步，是因为一边写一张图一边查它，有的显卡会读到坏数
#define FIELD_MAKER
#include "/lib/atmosphere.glsl"
#include "/lib/clouds.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(8, 8, 1);
layout(rg16f) writeonly uniform image3D cloud_img;
layout(r32ui) uniform uimage2D notes_img;                  // 从 FIELD_NOTES 起：每根柱子里现在装的是哪一格
uniform sampler3D swell;                                   // 平滑的起伏，一圈里最大的有 4 个
uniform vec3 shadowLightPosition;
#define HEAP_IMG cloud_img
#define HEAP_SEAT 0
#include "/lib/heapput.glsl"
float swellAt(vec3 p) { return textureLod(swell, p, 0.0).r; }
/** 菜单、天气里的“多多少云”换算成云山的厚薄。和平常一样多就是一半左右；到 0.35 往上就快盖满了。 */
float amassed(float cover) { return cover * (cover < 0.0 ? 1.05 : 0.35) - 0.06 + 2.6 * max(cover - 0.33, 0.0); }
const float STORM_CELL = RING / 4.0, LENS_CELL = RING / 6.0;                                          // 隔多远一朵
const int STORMS = STORM_ANVIL > 1.2 ? 3 : 2;                                                         // 雷雨云顺着、横着各查几格：顶摊得特别开的，隔两格也伸得过来
/** 第 c 格的雷雨云离这根柱子多远（x、y），云柱多粗，长出来多少。它和别的云一起走。 */
vec4 stormNear(vec2 q, vec2 c, float amount) {
    vec2 id = WIND_SHIFT > 0 ? c : mod(c, 4.0), mid = (c + 0.5 + (vec2(pick(id, 5), pick(id, 6)) - 0.5) * 0.24) * STORM_CELL;               // 风向固定时，一小时吹过整圈，得还是那几朵
    float grown = pick(id, 8) > 0.5 ? 0.0 : saturate((amount * 1.15 - 0.15 - 0.45 * pick(id, 1)) * 2.5) * smoothstep(2600.0 * PUFF, 5600.0 * PUFF, distance(mid - carried(), cameraPosition.xz));               // 总在远处：到了头顶，看见的只是一片灰
    return vec4(q - mid, mix(1200.0, 1700.0, pick(id, 2)) * PUFF * mix(0.5, 1.0, grown), grown);
}
/** 雷雨云：一座粗壮的云塔，长到顶上撞到“天花板”，往四周摊平，顺风的一边摊得远得多，边上被扯成一丝一丝。返回离云面多远，和有多光滑：摊开的顶上鼓包很浅。 */
vec2 stormAt(vec4 s, float up, float streak) {
    float tall = STORM_TALL * mix(0.45, 1.0, s.w), h = up / tall, trunk = s.z, wide = trunk * mix(1.0, 1.70 * STORM_ANVIL, smoothstep(0.4, 1.0, s.w));
    vec2 q = s.xy - DOWNWIND * (h * h * 900.0 * PUFF);
    float along = dot(q, DOWNWIND), side = dot(q, CROSSWIND), r = length(vec2(along * (along > 0.0 ? 0.58 : 1.35), side)) * (1.0 + 0.16 * streak), body = length(vec2(along, side));
    float column_ = min((trunk * (1.05 - 0.34 * smoothstep(0.0, 0.75, h)) - body) * 0.8, (1.03 - 0.10 * sqr(body / trunk) - h) * tall * 0.8);
    float sheet = min(min(mix(1.0, 0.975, saturate(r / wide)) - h, h - mix(0.66, 0.90, smoothstep(0.5 * trunk, wide, r))) * tall * 0.85, (wide - r) * 0.30);
    return vec2(max(column_, sheet), 0.62 * smoothstep(0.70, 0.84, h));
}
/** 荚状云：光滑的透镜，上面鼓、下面平，有的两三片叠着。它不跟着风走：风从里面穿过去，迎风的一头一直在长，背风的一头一直被吹散。 */
float lensAt(vec2 xz, float up, float amount) {
    vec2 c = floor(xz / LENS_CELL);
    float grown = saturate((amount * 0.80 - pick(c, 1)) * 10.0), size = mix(900.0, 1600.0, pick(c, 2)) * PUFF, best = -1e4;
    if (grown <= 0.0) return best;
    vec2 q = xz - (c + 0.5 + (vec2(pick(c, 5), pick(c, 6)) - 0.5) * 0.30) * LENS_CELL;
    up -= mix(620.0, 1150.0, pick(c, 7)) * HEAP_THICK;
    for (int k = 0; k < 1 + int(pick(c, 3) * 2.99); k++) {
        float R = size * (1.0 - 0.20 * float(k)), x = dot(q, DOWNWIND) / R - 0.12 * float(k), z = dot(q, CROSSWIND) / (R * 1.45) + 0.14 * sin(x * 2.4 + pick(c, 4) * 6.28), in_ = 1.0 - x * x * (x < 0.0 ? 1.20 : 0.80) - z * z;
        float y = up - (0.17 * float(k) + 0.04 * x) * size;                                             // 顺风的一头翘起来一点
        best = max(best, in_ > 0.0 ? min(0.19 * R * pow(in_, 0.6) - y, y + 0.07 * R * sqrt(in_)) * 0.85 : in_ * R * 0.4 - abs(y) * 0.5);
    }
    return best - (1.0 - grown) * 0.2 * size;
}
void column(ivec2 i, ivec2 cell, Weather w) {
    vec2 q = (vec2(cell) + 0.5) * HEAP_CELL, xz = q - carried();
    // 三种大小的起伏叠在一起：几朵大云凑成的一大片、一朵大云、零散的小云。它们自己也在慢慢变，云就有聚有散
    float over = 0.0;
    if (w.front > 0.0) { over = frontAt(xz, w, swellAt(vec3(q.yx * 3.0 / RING, 0.57) + blown(vec3(0.0, 0.0, 4.0) * CHANGE))); q -= flowAt(xz, w, over); }             // 变天时整片天一起动，见 flowAt
    float a = swellAt(vec3(q / RING, 0.13) + blown(vec3(0.0, 0.0, 1.0) * CHANGE)), b = swellAt(vec3(q.yx * 3.0 / RING, 0.57) + blown(vec3(0.0, 0.0, 4.0) * CHANGE)), c = swellAt(vec3(q * 9.0 / RING, 0.31) + blown(vec3(0.0, 0.0, 9.0) * CHANGE));
    float cover = cloudCover(w), sleek = saturate(w.bags + mix(1.0, 0.45, w.scud) * w.waves + w.calm), kind = saturate(w.kind + (a - 0.5) * 0.50 * (1.0 - sleek));
    if (w.front > 0.0) cover += (1.0 - over) * swelling(w) - w.gain * mod(w.front, 2.0);
    float uneven = (b - 0.5) * mix(0.34, 0.70, kind) + (c - 0.5) * mix(0.60, 0.16, kind), heap = (a - 0.5) * mix(0.55, 0.85, kind) * HEAP_GATHER + uneven + amassed(cover), wall = turning(w);                 // wall：正在变天，云的侧面露出来了
    heap = w.front > 0.0 ? clamp(heap, uneven * 0.7 - 0.42, 0.80) : min(heap, 0.80);                   // 变天时，“没有云”也别离“有云”太远，还要照样有疏有密：选了晴朗无云的，不然边上直得像一堵墙，还变得太快
    if (over > 0.0) heap = mix(heap, min(amassed(cover + w.gain) + (b - 0.5) * 0.4, 0.80), over);                                 // 雨云是从薄到厚一点点压过来的
    vec4 storms[STORMS * STORMS];
    float streak = 0.0;
    int stormy = 0;                                                                                   // 够得着这里的雷雨云有几朵：顶摊得很开，会伸到隔壁那几格
    if (w.storm > 0.01) {
        for (int k = 0; k < STORMS * STORMS; k++) {
            vec4 s = stormNear(q, floor(q / STORM_CELL - 0.5 * float(3 - STORMS)) + vec2(k % STORMS, k / STORMS) - float(STORMS - 2), w.storm);
            if (s.w <= 0.0) continue;
            heap += 0.42 * s.w * exp(-dot(s.xy, s.xy) / sqr(2.4 * s.z));                                // 四周的云也长得高，不然孤零零一根像蘑菇
            if (length(s.xy) < max(3.0 * STORM_ANVIL + 0.8, 5.0) * s.z) storms[stormy++] = s;
        }
        if (stormy > 0) streak = swellAt(vec3(dot(q, DOWNWIND) * 3.0, 0.0, dot(q, CROSSWIND) * 24.0) / RING + 0.2) - 0.5 + 0.6 * (swellAt(vec3(q * 14.0 / RING, 0.7)) - 0.5);
    }
    if (CLOUD_TYPE != 18) heap -= 0.20 * HEAP_CLEARING * (1.0 - smoothstep(700.0, 3200.0, distance(xz, cameraPosition.xz) / sqrt(PUFF))) * (1.0 - smoothstep(0.12, 0.42, cover)) * (1.0 - over);                 // 晴天里，人头顶上留出一片空地：大云都在四周。老站在一朵大云底下，看见的只是一块灰天花板
    float tall = heapTall(kind, w), step_ = heapStep(w), wide = mix(900.0, 2500.0, kind) * PUFF, bulge = mix(0.30, 0.95, kind) * HEAP_BIG * PUFFY;
    for (int y = 0; y < HEAPS.y; y++) {
        float up = (float(y) - 1.0) * step_, h = up / tall;
        vec3 p = vec3(q.x, up, q.y);
        float d = (heap - 0.62 * h * (0.45 + 0.55 * h)) * wide;
        d += (textureLod(lumps, p / (4.0 * PUFFY) - blown(2.0 * GROW), 0.0).r - 0.52) * bulge * mix(0.35, 1.0, smoothstep(0.0, 260.0 * PUFF, up)) * (1.0 - 0.6 * sleek * (1.0 - wall * smoothstep(30.0 * PUFF, 200.0 * PUFF, up)));                         // 最大的鼓包，慢慢往上翻。雨云、层云身上平一些，变天时露出来的侧面除外
        d *= 0.55 * min(1.0, 1.7 * tall / wide);                                                      // 云身很陡，按直的算会迈过头；云调得又宽又薄的时候更陡
        float sleek_ = 0.0;
        for (int n = 0; n < stormy; n++) {
            vec2 s = stormAt(storms[n], up, streak);
            if (s.x < -900.0 * PUFF) { d = max(d, s.x); continue; }                                    // 还远，不用雕；但离它多远得记对，不然视线一大步就从云顶里穿过去了
            s.x += (textureLod(lumps, p / (4.0 * PUFFY) + 0.37 - blown(3.0 * GROW), 0.0).r - 0.52) * PUFFY * 0.55 * (1.0 - 1.1 * s.y);
            float k = saturate(0.5 + 0.5 * (s.x - d) / (160.0 * PUFF));
            sleek_ = mix(sleek_, s.y, k);
            d = mix(d, s.x, k) + 160.0 * PUFF * k * (1.0 - k);
        }
        if (w.lens > 0.01) { float s = lensAt(xz + LAYOUT, up, w.lens); if (s > d) { sleek_ = 1.0; d = s; } }
        float level_ = up * 0.9, k = clamp(0.5 + 0.5 * (level_ - d) / (110.0 * PUFF), 0.0, 1.0);        // 云底是平的
        d = mix(level_, d, k) - 110.0 * PUFF * k * (1.0 - k) * 0.5;
        vec4 v = vec4(d, swellAt(p * 6.0 / RING) + 0.25 * swellAt(p.yzx * 15.0 / RING + 0.4) - 0.625 - 4.0 * sleek_, 0.0, 0.0);
        put(i, y, v);
    }
}

void main() {
    Weather w = weatherNow();
    turnSpot = spotOf(normalize(mat3(gbufferModelViewInverse) * shadowLightPosition));
    ivec2 mid = heapMid();
    for (int k = 0; k < 16; k++) {
        ivec2 i, cell;
        if (heapDue(k, 0, mid, w, i, cell)) column(i, cell, w);
    }
}
