// 云。低处的云是一层立体的积云，形状全部来自立体噪声：大团决定哪里鼓起来，小疙瘩雕边。荚状云和雷雨云一朵一朵单独画。
// 平面的噪声只能拿来调“这一片云多还是云少”，拿来做形状会从上到下拉出竖条纹
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif
#include "/lib/skyhue.glsl"
#include "/lib/times.glsl"
#include "/lib/cloudrun.glsl"
uniform sampler3D cloud_noise;          // 红是大团，绿是小疙瘩，都是越大越实
#define CLOUD_NOISE_READY
uniform sampler2D underside;            // 厚云的底面，红是往下鼓的圆包，绿是一道道的波，都是越大越往下伸

// DAY_ 开头的来自选中的天空预设，和菜单里调的乘在一起
const float THICK = CLOUD_THICKNESS * DAY_THICK;
const float CLOUD_LOW = CLOUD_BASE, CLOUD_HIGH = CLOUD_LOW + THICK * 1.6;                // 最高的云山能到平常的一倍半高
float cloudTop(float kind) { return mix(0.26, 1.5, kind * kind * 0.55 + kind * 0.45); }              // 这种云的顶有多高：平铺的薄，云山高

// ---------- 风 ----------
/** 这张噪声到现在走了几圈。k 是一小时走几圈，取整数：frameTimeCounter 每小时归零一次，正好走完整圈，归零那一下才看不出来。 */
vec3 blown(vec3 k) { return fract(frameTimeCounter * (floor(k + 0.5) / 3600.0)); }
#ifdef MIST_CLOUDS
const float CHANGE = CLOUD_CHANGE * 0.55;                         // 一根根柱子是慢慢长高、慢慢化掉的，聚散快一点也不闹眼
#elif defined BLOCK_CLOUDS
const float CHANGE = CLOUD_CHANGE * 0.40;                         // 方块云的格子是固定的，云在里面变形就是一块块地长、一块块地缩，太快了满眼都在动
#else
const float CHANGE = CLOUD_CHANGE;
#endif
const vec3 GALE = vec3(1.0, 0.0, 1.0) * CLOUD_SPEED, GROW = vec3(0.0, 1.0, 0.0) * CHANGE;                // 横着吹，和竖着翻（云自己鼓起来、散开）
const float CELL = SPAN / 48.0;                                                                                // 云场（见下面）一格多大
// 方块云一块多宽、一共几层。标准是云场的一格一块；小的把一格分成两半，形状由显卡从相邻几格之间匀出来；大的两格并一块
const float BRICK_WIDE = CELL * (BRICK_SIZE == 0 ? 0.5 : BRICK_SIZE == 2 ? 2.0 : 1.0), TIERS = BRICK_SIZE == 0 ? 48.0 : BRICK_SIZE == 2 ? 12.0 : 24.0;
#ifdef MIST_CLOUDS
const int MIST_FOLD = BRICK_SIZE == 0 ? 1 : BRICK_SIZE == 2 ? 3 : 2;                                          // 光雾方块：一根柱子占云场几格
const float SIDE = CELL * float(MIST_FOLD);
#else
const float SIDE = BRICK_WIDE;
#endif
const vec2 LAYOUT = fract(float(CLOUD_LAYOUT) * vec2(0.6180340, 0.3542486)) * 33600.0 * PUFF, LAYOUT_HIGH = fract(float(CLOUD_LAYOUT) * vec2(0.7548777, 0.5698403)) * 8.0;                // “云层布局”：整片花纹挪开这么远，看到的就是另一片天
#if WIND_SHIFT > 0
/** 云整个被带走了多远。加上它，就是跟着云一起走的坐标。 */
vec2 carried() { return WIND_LOW * LOW_FAR + LAYOUT; }
/** 一圈是 size 格的花纹，跟着云一起走，到现在走了几圈。 */
vec3 along(float size) { vec2 g = fract(WIND_LOW * (LOW_FAR / size)); return vec3(g.x, 0.0, g.y); }
#else
vec2 carried() { return RUN * LAP * (frameTimeCounter / 3600.0) + LAYOUT; }
vec3 along(float size) { return blown(vec3(RUN.x, 0.0, RUN.y) * (LAP / size)); }
#endif

// 乱风：八层大小、方向、快慢都不同的旋涡叠在一起，一直在移动。前两个数是两圈噪声里有几个来回，都是整数，绕一圈接得上；然后是一小时过去几个，最后是风有多快（每秒几格）
const vec4 SWIRL[8] = vec4[8](vec4(1.0, 1.0, 14.0, 3.0), vec4(1.0, 2.0, -21.0, 2.6), vec4(-3.0, 1.0, 28.0, 2.0), vec4(2.0, 3.0, -31.0, 1.75), vec4(3.0, -4.0, 38.0, 1.25), vec4(5.0, 3.0, -44.0, 1.1), vec4(-2.0, 7.0, 54.0, 0.85), vec4(8.0, -3.0, -64.0, 0.7));
/** 这个地方、这一刻的乱风。h 是多高，高处和低处的旋涡错开一点，云才会被扭歪。 */
vec2 gusts(vec2 q, float h, float when) {
    vec2 sum = vec2(0.0);
    float last = h * 0.9;
    for (int i = 0; i < 8; i++) {
        vec4 s = SWIRL[i];
        float a = 6.2831853 * (dot(s.xy, q) / (2.0 * SPAN) + floor(s.z * CHANGE + 0.5) * (when / 3600.0) + float(i) * 0.37) + 0.8 * last;
        last = sin(a);
        sum += cos(a) * s.w / length(s.xy) * vec2(s.y, -s.x);
    }
    return sum;
}
const float MEMORY = 37.0;           // 记得多少秒以前的风
/** 沿着风倒着走一分钟，看这里的云是从哪儿被吹过来的。近的算数，远的慢慢忘掉，所以只会被扯歪、卷起来，不会越扯越碎。返回一共被吹了多远。 */
vec2 blownFar(vec2 q, float h) {
    const int STEPS = 8;
    vec2 sum = vec2(0.0);
    for (int i = 0; i < STEPS; i++) {
        float x = (float(i) + 0.5) / float(STEPS);
        vec2 way = gusts(q, h, frameTimeCounter - x * MEMORY / max(CHANGE, 0.01)) * 0.55 * PUFF * MEMORY / float(STEPS);
        q -= way;
        sum += way * (1.0 - smoothstep(0.15, 1.0, x));
    }
    return sum;
}

// ---------- 今天是哪种天 ----------
struct Weather {
    float cover;            // 比平常多多少云
    float kind;             // 0 是平平的一片，0.5 是一朵一朵，1 是高高堆起来的云山
    float wisps;            // 高空一丝一丝的卷云
    float scales;           // 鱼鳞一样一小块一小块的高积云
    float veil;             // 蒙在整个天上的薄云，太阳周围会有一圈日晕
    float lens;             // 荚状云：像飞碟，停在原地不跟风走
    float bags;             // 云底往下鼓出一个个圆包
    float waves;            // 云底像从水下往上看的海面
    float storm;            // 顶上摊平的雷雨云
    float dark;             // 整个发暗多少，负数是发亮
    float drop;             // 云底比平常低多少格
    float calm;             // 有多平滑、看不出形状，下雪的云就是一整片
    float gain;             // 下雨比平常多出来的云
    float front;            // 雨云推进到哪了，见 weather.glsl
    float scud;             // 云底挂着的碎云有多少
    float murk;             // 雨雪里看不远，远处的云多早融进天边
};
/** 随机配一种天：低处的云、卷云、鱼鳞云、薄云各抽各的，再偶尔来一种少见的。高处的云不能老有，鱼鳞云十来次才碰上一回，天才干净。 */
Weather wildSky(int n) {
    float low = chance(n, 1), c = chance(n, 2), odd = chance(n, 6);
    Weather w = Weather(mix(-0.11, 0.045, chance(n, 7)), low < 0.32 ? mix(0.20, 0.38, c) : low < 0.72 ? mix(0.42, 0.62, c) : mix(0.75, 1.0, c), max(chance(n, 3) - 0.80, 0.0) * 3.1, chance(n, 4) < 0.91 ? 0.0 : mix(0.40, 0.75, chance(n, 14)), max(chance(n, 5) - 0.80, 0.0) * 5.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    if (low < 0.10) { w.cover = 0.25; w.kind = 0.05; }                                            // 一大片碎云
    if (odd < 0.06) {                                                                              // 铺满天的鼓包云、波浪云不自己来：看着不像真的。想看的在预设里选
        w.storm = 1.0; w.cover = -0.05; w.kind = 0.55; }
    return w;
}
Weather blend(Weather a, Weather b, float f) {
    return Weather(mix(a.cover, b.cover, f), mix(a.kind, b.kind, f), mix(a.wisps, b.wisps, f), mix(a.scales, b.scales, f), mix(a.veil, b.veil, f), mix(a.lens, b.lens, f), mix(a.bags, b.bags, f), mix(a.waves, b.waves, f), mix(a.storm, b.storm, f), mix(a.dark, b.dark, f), mix(a.drop, b.drop, f), mix(a.calm, b.calm, f), mix(a.gain, b.gain, f), mix(a.front, b.front, f), mix(a.scud, b.scud, f), mix(a.murk, b.murk, f));
}
/** 菜单里单独调过的，照调的来；负数是没调，跟着预设。 */
float own(float mine, float given) { return mine < 0.0 ? given : mine; }
#ifdef WEATHER_GIVEN                                      // 整个画面都一样，在顶点里算一次传进来就够
flat in vec4 skyA, skyB, skyC, skyD;
Weather weatherNow() { return Weather(skyA.x, skyA.y, skyA.z, skyA.w, skyB.x, skyB.y, skyB.z, skyB.w, skyC.x, skyC.y, skyC.z, skyC.w, skyD.x, skyD.y, skyD.z, skyD.w); }
#else
const int PACE = SKY_PACE == 0 ? 3600 : SKY_PACE == 2 ? 18000 : SKY_PACE == 3 ? 36000 : 8000;                       // 多久换一种天，一秒是 20
/** 不下雨时的天。隔一阵换一种，快换的那一段慢慢过渡。按世界时间定，所以同一个服务器里大家看到的一样。 */
Weather fairSky() {
#if CLOUD_TYPE > 0
    Weather w = DAY_NOW;
#else
    int now = int(floor(mod(day_now, 60000.0) + 0.5)) * 24000 + worldTime, n = now / PACE;
    Weather w = blend(wildSky(n), wildSky(n + 1), smoothstep(0.55, 1.0, float(now % PACE) / float(PACE)));
#endif
    if (TERMED) {                                                       // 跟着节气：夏天的云又高又大，秋天少而高，冬天多、平、发灰。自己选定了一种天的，只动一半
        const float MUCH = CLOUD_TYPE > 0 ? 0.5 : 1.0;
        w.cover += byTerm(0.015, -0.010, -0.045, 0.085) * MUCH;
        w.kind = saturate(w.kind + byTerm(-0.04, 0.20, -0.06, -0.16) * MUCH);
        w.dark += byTerm(0.0, -0.08, -0.04, 0.24) * MUCH;
        w.drop += byTerm(0.0, 0.0, -16.0, 8.0) * MUCH;
    }
    w.kind = own(CLOUD_KIND, w.kind); w.wisps = own(CLOUD_WISPS, w.wisps); w.scales = own(CLOUD_SCALES, w.scales); w.veil = own(CLOUD_VEIL, w.veil);
    w.lens = own(CLOUD_LENS, w.lens); w.bags = own(CLOUD_BAGS, w.bags); w.waves = own(CLOUD_WAVES, w.waves);
    w.storm = own(CLOUD_STORM, max(w.storm, rain_after * 0.85));                                    // 雷雨来的时候天边先长出云柱，过后也要好一阵才散
#ifdef BLOCK_CLOUDS
    w.wisps = w.lens = w.storm = 0.0;                                  // 一丝一丝的、一大朵光滑的，方块堆不出来
#endif
    if (NIGHT_CLOUDS < 1.0) {                                          // 夜里少一些云：从日落到天黑慢慢散，天亮前后再长回来。改的是“多实才算云”，所以云是一点点缩小，不是整片变透明
#if defined SEASONAL && defined SUN_SEASON
        float left = 1.0 - (1.0 - NIGHT_CLOUDS) * smoothstep(0.457, 0.565, sunAngle) * smoothstep(1.0, 0.916, sunAngle);               // 天黑得早晚不一样，看太阳走到哪了
#else
        float t = float(worldTime), left = 1.0 - (1.0 - NIGHT_CLOUDS) * smoothstep(11800.0, 14200.0, t) * smoothstep(23600.0, 21400.0, t);
#endif
        w.cover = mix(-0.62 - 0.23 * max(CLOUD_COVER - 1.0, 0.0), mix(min(w.cover, 0.22), w.cover, left), pow(left, 0.36));
        w.wisps *= left; w.scales *= left; w.veil *= left; w.lens *= left; w.storm *= left;
    }
    return w;
}
/** 下雨、下雪时的天。小雨薄、浅灰、有的地方透亮；越大越低、越厚、越黑，底面翻着浪；打雷时最黑，底下鼓着圆包；下雪是一整片发白，看不出形状；沙漠里只是阴天。 */
Weather rainSky(Rain r) {
    float big = smoothstep(0.0, 0.9, r.size);
    Weather w = Weather(mix(0.68, 1.20, smoothstep(0.0, 0.6, r.size)), mix(0.22, 0.50, big), 0.0, 0.0, 0.0, 0.0, 0.0, mix(0.12, 0.34, big), 0.0, mix(-0.50, 0.66, big), mix(6.0, 44.0, big), 0.30 * (1.0 - big), 0.0, 0.0, mix(0.15, 1.0, big), mix(0.25, 0.80, big));
    w = blend(w, Weather(1.25, 0.55, 0.0, 0.0, 0.0, 0.0, 0.90, 0.22, 0.0, 1.10, 54.0, 0.0, 0.0, 0.0, 0.55, 0.70), r.storm);
    w = blend(w, Weather(1.30, 0.20, 0.0, 0.0, 0.0, 0.0, 0.0, 0.16, 0.0, mix(-1.10, -0.60, r.size), 14.0, 0.84, 0.0, 0.0, 0.0, 1.0), r.snow);
    w = blend(w, Weather(0.70, 0.30, 0.3, 0.0, 0.4, 0.0, 0.0, 0.10, 0.0, -0.40, -8.0, 0.2, 0.0, 0.0, 0.0, 0.30), r.dry);
    w.cover *= RAINY_COVER;
    w.dark += 0.9 * RAINY_DARK;
    w.drop *= RAINY_DROP;
    return w;
}
#ifdef WEATHER_HERE                                       // 计算着色器没有顶点帮忙先算好：每个线程开头调一次 weatherNew 存着，后面都用存着的
Weather keptWeather;
Weather weatherNow() { return keptWeather; }
#define TODAY weatherNew
#else
#define TODAY weatherNow
#endif
Weather TODAY() {
    Weather w = fairSky();
    Rain r = rainNow();
    if (max(r.gather, mod(r.front, 2.0)) <= 0.002) return w;
    Weather rainy = rainSky(r);
    rainy.drop = min(rainy.drop, max(CLOUD_LOW - 112.0, 0.0));               // 云本来就低的，别再压到地面上
    float fair = w.cover, f = mod(r.front, 2.0);
    w = blend(w, rainy, f);
    w.cover = fair;                                                       // 云量不能整片天一起变，那样像原地充气。从上风头推过来，也从上风头先散，见 cloudRule
    w.gain = rainy.cover - fair;
    w.front = r.front;
    return w;
}
/** 顶点里算好，拆成四份传给片元。 */
void giveWeather(Weather w, out vec4 a, out vec4 b, out vec4 c, out vec4 d) { d = vec4(w.gain, w.front, w.scud, w.murk); a = vec4(w.cover, w.kind, w.wisps, w.scales); b = vec4(w.veil, w.lens, w.bags, w.waves); c = vec4(w.storm, w.dark, w.drop, w.calm); }
#endif

/** 人在多高。云压低多少，就当成人站高了多少，后面算云的地方就都不用改。 */
float eyeHigh(Weather w) { return cameraPosition.y + w.drop; }
#ifdef MIXED_CLOUDS
const float CLOUD_FLOOR = CLOUD_LOW - 2.0 - 24.0 * PUFF * max(HEAP_FLOOR, 1.0), SKY_FROM = 0.003;                                  // 云底的鼓包最低挂到哪；站在云底下时，从多高往上才有云（地面是弯的，远处的云底差不多贴着地平线）
#else
const float CLOUD_FLOOR = CLOUD_LOW - 2.0, SKY_FROM = 0.015;
#endif
/** 人比云底高的话，云会挡在地面前面，盖住地面的那些也要算。 */
bool aboveClouds(Weather w) { return eyeHigh(w) > CLOUD_FLOOR; }

// ---------- 低处的一层 ----------
/** 云量，加上菜单里调的。 */
float cloudCover(Weather w) { return w.cover + w.gain * mod(w.front, 2.0) + (CLOUD_COVER > 1.0 ? 0.23 : 0.16) * (CLOUD_COVER - 1.0); }
/** 整个天被厚云盖住了多少。阴天的光是从整片云里散下来的，太阳照不出影子。 */
float overcast(Weather w) {
#ifdef CLOUDS
    return smoothstep(0.35, 0.75, cloudCover(w));
#else
    return 0.0;
#endif
}
/** 头顶上的天有多阴。飞到厚云上面就是大晴天了。 */
float gloomy(Weather w) { return overcast(w) * (1.0 - smoothstep(CLOUD_LOW, CLOUD_LOW + 0.7 * THICK, eyeHigh(w))); }
#ifdef MIXED_CLOUDS
const float WIDE = 4.0;                       // 变天时云聚拢、散开的尺寸：云大，口子也跟着大
#else
const float WIDE = 1.0;
#endif
vec2 turnSpot = vec2(0.0);                    // 云从哪里裂开、最后在哪里合上，离人多远。画之前填好，没填就是头顶
/** 那个地方就在太阳（夜里是月亮）前面，太阳很低时不能跑得太远。 */
vec2 spotOf(vec3 light) {
    vec2 v = light.xz / max(light.y, 0.25) * max(CLOUD_LOW + 40.0 - cameraPosition.y, 60.0);
    return v * min(1.0, 700.0 * WIDE / max(length(v), 1.0));
}
/** 正在变天吗，0 是没有，变到一半时是 1。 */
float turning(Weather w) { float f = mod(w.front, 2.0); return saturate(6.0 * f * (1.0 - f)); }
/** 雨云盖到这个地方没有，0 到 1。
    追着太阳开合：放晴时云从太阳那里化开一个口子，越开越大，一直退到天边；要下雨时从天边合拢，最后把太阳吞掉。
    风推过来：像一道锋面，从上风头推过来，走的时候也是上风头先放晴。 */
float frontAt(vec2 xz, Weather w, float uneven) {
#if CLOUD_TURN == 0
    float r = distance(xz, cameraPosition.xz + turnSpot), g = min(r / (r + 320.0 * WIDE) * 1.14, 1.0), f_ = mod(w.front, 2.0);
#ifdef MIXED_CLOUDS
    return smoothstep(0.0, 1.0, f_ * 4.2 - 3.2 + 2.2 * g + (uneven - 0.5) * 2.0 * saturate(8.0 * f_ * (1.0 - f_)));                       // 写实的云有几百格厚，边上得是一道宽宽的斜坡：太窄的话，云就一根根直着冒起来
#endif
    return smoothstep(0.0, 1.0, f_ * 11.4 - 10.4 + 6.4 * g + ((uneven - 0.5) * 2.6 + (textureLod(cloud_noise, vec3(xz.x, 110.0, xz.y) / (820.0 * WIDE) + along(820.0 * WIDE), 0.0).r - 0.5) * 2.6) * saturate(8.0 * f_ * (1.0 - f_)));          // 破口一开始就有，看上去是匀着张开的：近处走得慢，远处走得快
#endif
    float f = mod(w.front, 2.0), side = w.front >= 2.0 && w.front < 4.0 ? -1.0 : 1.0, sweep = w.front >= 4.0 ? 0.25 : 0.80;
    return smoothstep(0.0, 1.0, f * (1.0 + 2.0 * sweep) - sweep - side * sweep * clamp(dot(xz - cameraPosition.xz, DOWNWIND) / (1300.0 * WIDE), -1.0, 1.0) + (uneven - 0.5) * 2.4 * f * (1.0 - f));
}
/** 变天时整片天一起动，不分原来的云和雨云：要下雨，原来的云往太阳那边聚，后面的压过来；放晴，都往外退。风推过来的，就都顺着风走。
    over 是雨云盖到这里没有。返回这里的云离它本来的位置挪了多远，变完天正好是 0。 */
vec2 flowAt(vec2 xz, Weather w, float over) {
    float f = mod(w.front, 2.0);
    if (f <= 0.0) return vec2(0.0);
#if CLOUD_TURN == 0
    vec2 out_ = xz - cameraPosition.xz - turnSpot;
    return out_ / max(length(out_), 260.0 * WIDE) * mix(-95.0 * f, 190.0 * (1.0 - f), over) * WIDE;
#else
    return DOWNWIND * (w.front >= 2.0 && w.front < 4.0 ? 1.0 : -1.0) * mix(-150.0 * f, 260.0 * (1.0 - f), over) * WIDE;
#endif
}
/** 正在化开、合拢的边上，越高的地方云越少：边缘是往里收的斜坡，不是一圈竖着的悬崖。加在“要多实才算云”上。 */
float taper(Weather w, float over, float h) { return 4.0 * over * (1.0 - over) * turning(w) * 0.62 * (h - 0.12); }
/** 还没被雨云盖住的地方，云比平常多还是少：要下雨时原来的云先鼓大，和压过来的连成一片；放晴时先空出一片干净的蓝天，小云再慢慢长回来。 */
float swelling(Weather w) { float f = mod(w.front, 2.0); return w.front >= 2.0 && w.front < 4.0 ? -0.36 * smoothstep(0.0, 0.60, f) : 0.26 * smoothstep(0.0, 0.85, f); }
/** 这一片的云多不多（大团要多实才算云），是哪种云。map 是大范围的疏密。 */
vec2 cloudMap(vec2 xz) { return textureLod(cloud_noise, vec3(xz / (3300.0 * PUFF), 0.37).xzy + along(3300.0 * PUFF) + blown(3.0 * GROW), 0.0).rg; }
float cloudKind(vec2 map, Weather w) { return saturate(w.kind + (map.g - 0.55) * 0.50 * (1.0 - max(max(w.bags, w.waves), w.calm))); }
vec2 cloudRule(vec2 xz, vec2 map, Weather w) {
    float kind = cloudKind(map, w);
    float roll = sin(dot(xz, vec2(0.93, 0.37)) / (24.0 * PUFF) + map.g * 16.0) * saturate(1.0 - kind * 2.4) * 0.080 * (1.0 - w.calm);              // 平铺的云排成一道一道的滚轴
    float cover = cloudCover(w);
    if (w.front > 0.0) { float over = frontAt(xz, w, map.g); cover += w.gain * (over - mod(w.front, 2.0)) + (1.0 - over) * swelling(w); }
    return vec2(mix(0.80, 0.47, map.r) + roll - cover, kind);
}
#ifdef MIXED_CLOUDS
const float UNDER = 2.6, SEA = 26.0;          // 写实的云底高出一倍多，底面的起伏跟着放大，抬头看才一样大；波浪高低差多少
#else
const float UNDER = 1.0, SEA = 40.0;
#endif
/** 云底比平常高多少格。只有厚云、雨云的底面才起伏：圆包跟着风走；波浪是两层花纹错开着走，叠出来的样子一直在变。 */
float cloudLift(vec2 xz, Weather w) {
#ifdef BLOCK_CLOUDS
    return 0.0;                                      // 方块云的底是平的
#endif
    if (max(max(w.bags, w.waves), w.scud) <= 0.01) return 0.0;
    float up = 0.0;
    vec2 map = cloudMap(xz), bend = (map.rg - 0.5) * 0.30;                                           // 花纹弯一弯，不然一排排直着伸到天边，像扇子骨
    if (w.bags > 0.01) up += w.bags * 27.0 * (0.45 + 0.55 * smoothstep(0.10, 0.60, map.g)) * (1.0 - textureLod(underside, xz / (1520.0 * UNDER) + along(1520.0 * UNDER).xz, 0.0).r);
    if (w.waves > 0.01) up += w.waves * SEA * (1.0 - 0.62 * textureLod(underside, xz / (1250.0 * UNDER) + bend + windborne(WIND_LOW, 15.3 * CLOUD_SPEED), 0.0).g - 0.38 * textureLod(underside, (xz.yx * vec2(0.4, 1.0) + xz * vec2(1.0, 0.25)) / (1150.0 * UNDER) - bend.yx + windborne(WIND_LOW, mat2(1.0, 1.0, 0.4, 0.25) * (9.5 * CLOUD_SPEED)), 0.0).g);
    if (w.scud > 0.01) {                                                          // 大雨的云底：一条条云堤，边上撕开，低的地方更黑。整片跟着风走，但是排成的方向不变：跟着风转的话，离世界中心远的地方会整片横扫过去
        const vec2 ROW = vec2(-0.978, -0.210), GAP = vec2(0.210, -0.978);
        vec2 q = vec2(dot(xz, ROW) / 1050.0, dot(xz, GAP) / 430.0) / UNDER + windborne(WIND_LOW, mat2(ROW.x / 1050.0, GAP.x / 430.0, ROW.y / 1050.0, GAP.y / 430.0) * (LOW_FAR / UNDER));
        vec2 rag = textureLod(cloud_noise, vec3(q.x, 0.61, q.y) + blown(14.0 * GROW), 0.0).rg;
        up += w.scud * 26.0 * (1.0 - smoothstep(0.34, 0.72, rag.r + (rag.g - 0.5) * 0.22));
    }
    return min(up * UNDER * UNDERSIDE, 0.50 * THICK * cloudTop(cloudKind(map, w)) * UNDER);                   // 云调得很薄的时候，底面别把云顶穿了
}

/** 厚云底面上更细的皱纹，加在 cloudLift 上，只给头顶上的。大的起伏图一个点有两格多宽，抬头看时就是二十来个像素，光靠它，头顶像一块绷着的布。 */
float cloudWrinkles(vec2 xz, Weather w) {
    vec2 a = 1.0 - textureLod(underside, xz / (231.0 * UNDER) + along(231.0 * UNDER).xz, 0.0).rg, b = 1.0 - textureLod(underside, xz.yx / (83.0 * UNDER) + windborne(WIND_LOW, mat2(0.0, 1.0, 1.0, 0.0) * (0.8 * LOW_FAR / (83.0 * UNDER))), 0.0).rg;
    return UNDER * UNDERSIDE * (w.waves * (a.g * 6.0 + b.g * 2.2) + w.bags * (a.r * 3.0 + b.g * 1.8) + w.scud * (a.g * 4.0 + b.g * 2.0));
}

#ifndef MIXED_CLOUDS                                                        // 从这里到 cloudShape，是方块云的形状
/** 云的大样子，比“算云”的要求多出多少。from 是跟着云走、又去掉了乱风的坐标；h 是离云底多高，云厚是 1；rule 见上面；life 是这一朵正在长大还是变小。
    云底是平的、比上面宽：最下面两成照着同一层往下拉直，往上才一个个鼓起来，而且一直在往上翻；云顶被风吹得往前倾。 */
float cloudBody(vec2 from, float h, vec2 rule, float life) {
    float sheet = saturate(1.0 - rule.y * 2.6), y = CLOUD_LOW / THICK + mix(max(h, 0.22 * cloudTop(rule.y)), h, 0.35);
    vec2 at = from - DOWNWIND * (h * 46.0 * min(CLOUD_SPEED, 1.0));
    float n = textureLod(cloud_noise, vec3(at.x / SPAN, y * mix(1.8, 1.15, rule.y) * 0.184, at.y / SPAN) - blown(7.0 * GROW), 0.0).r;
    if (sheet > 0.0) n = mix(n, textureLod(cloud_noise, vec3(at.y / SPAN * 2.0, y * 0.594, at.x / SPAN * 2.0) - blown(14.0 * GROW), 0.0).r, 0.55 * sheet);                // 平铺的云是一块块碎的
    return n - rule.x + life;
}
/** 这一朵正在长大还是变小。 */
float cloudLife(vec2 from) { return (textureLod(cloud_noise, vec3(from.x / (2.0 * SPAN), 0.0, from.y / (2.0 * SPAN)) + blown(5.0 * GROW), 0.0).g - 0.55) * 0.34; }

// 云场：跟着云走的一块立体图，人在正中间，横着 256 格、高 24 格。红是上面说的“大样子”，绿是哪种云，蓝和不透明度是被乱风吹了多远。
// 由 skyfield.csh 每帧更新十六分之一。那里可以慢慢追风，画云时只查一次，比原来现算还省
const ivec3 FIELD = ivec3(256, 24, 256);
const float TALL = 1.6;              // 云场最高到几倍云厚
#ifdef MIST_CLOUDS
const float MIST_LEAST = SIDE * 0.62, MIST_RISE = 1.75, MIST_MOST = MIST_LEAST + TALL * THICK * MIST_RISE, MIST_STEP = SIDE * 0.80, MIST_HANG = SIDE * 2.0;        // 最矮也有大半格厚，不许有薄片；整体拉高多少；最高能有多高；高矮一级差多少；阴天时底最多抬高多少
/** 云场里这一列一共有 raw 格厚的云，换算成柱子有多高（按最高的算）、多浓。刚冒出来的是整格慢慢显，不是从薄片长起。高矮一级一级的，看得出是方块；长高时一截一截往上冒。
    pop 是正在变天：一根根先后冒起来，冒过头一点再落稳。 */
vec2 mistPillar(float raw, float pop) {
    float q = max(raw - 8.0, 0.0) / MIST_STEP, tall = MIST_LEAST + (floor(q) + smoothstep(0.25, 0.75, fract(q))) * MIST_STEP;
    return vec2(tall * (1.0 + 0.45 * pop * sin(3.14159 * smoothstep(3.0, 45.0, raw))) / MIST_MOST, smoothstep(3.0, 6.0, raw));
}
#endif
#if defined CLOUDS && !defined FIELD_MAKER
#define FIELD_READY
uniform sampler3D cloud_at;
#endif
/** 走出云场的地方现算，不追风：都在两千格以外，看不出来。 */
vec4 cloudFar(vec2 xz, float h, Weather w) {
    vec2 map = cloudMap(xz), rule = cloudRule(xz, map, w), moved = vec2(0.0);
    if (w.front > 0.0) { float over = frontAt(xz, w, map.g); moved = flowAt(xz, w, over); rule.x += taper(w, over, h); }
#ifdef BLOCK_CLOUDS
    moved = vec2(0.0);                                   // 方块云不雕花，后两个数改放翻涌时云底抬高了几层，远处没有
#endif
    return vec4(cloudBody(xz + carried() - moved, h, rule, 0.0), rule.y, moved);
}
#ifdef FIELD_MAKER
// 云的翻涌：一个个鼓包从云里冒出来，顺着流动的方向往前推，推到头化掉，换下一批；云底的高低也跟着一起走。中间始终是实的，不会撕出洞来。
// 花纹顺着流动挪一段，挪到头换一层新的，两层轮着淡入淡出，所以能一直往一个方向流。都在云场里算好，画的时候不多查一次
#ifdef BLOCK_CLOUDS
const float CHURN = 100.0 * floor(6.4 * CLOUD_CHANGE + 0.5), SWELL = 0.190, DENT = 0.0;                   // 一小时换几层花纹，取 100 的倍数，每小时归零的那一下才接得上；鼓多高；凹多深。方块云不往里凹，不然云身上会破洞
#else
const float CHURN = 100.0 * floor(3.9 * CLOUD_CHANGE + 0.5), SWELL = 0.135, DENT = 0.36;
#endif
const float TRAVEL = 64.0 * PUFF;                                                                          // 一层花纹挪多远
const float RISE = BILLOW_WAY == 0 ? 0.24 : BILLOW_WAY == 1 ? 0.30 : BILLOW_WAY == 2 ? -0.30 : 0.0;       // 往外翻的时候，云顶上的鼓包同时往上拱
/** 这里往哪边流。slope 是往哪边走云越来越厚、有多陡；云的正中间没有方向，慢慢过渡，花纹就从那里化开。 */
vec2 churnWay(vec2 slope) {
    vec2 out_ = -slope / (length(slope) + 1.2 / SPAN);
#if BILLOW_WAY == 1
    return out_;
#elif BILLOW_WAY == 2
    return -out_;
#elif BILLOW_WAY == 3
    return DOWNWIND;
#elif BILLOW_WAY == 4
    return -DOWNWIND;
#else
    return out_ * 0.80 + DOWNWIND * 0.45;
#endif
}
/** 走到第几层了，小数是这一层挪了多少。各处错开一点，不然满天的云一起一伏像在喘气。 */
float churnClock(vec2 q) { return frameTimeCounter * (CHURN / 3600.0) + 2.0 * textureLod(cloud_noise, vec3(q.x / (2.0 * SPAN), 0.61, q.y / (2.0 * SPAN)), 0.0).g; }
/** 这里现在鼓起来多少，0 到 1。q 是跟着云走的位置。 */
float churn(vec2 q, float h, vec2 way, float rise, float clock) {
    vec2 sum = vec2(0.0);
    for (int i = 0; i < 2; i++) {
        float c = clock + 0.5 * float(i), n = floor(c), u = c - n - 0.5, w = 1.0 - 2.0 * abs(u);
        vec2 at = (q - way * u * TRAVEL) / SPAN * 4.0;
        sum += vec2((textureLod(cloud_noise, vec3(at.x, h * 0.55 - rise * u + fract(n * 0.37), at.y), 0.0).g - 0.5) * w, w * w);
    }
    return 0.5 + sum.x / sqrt(sum.y);
}
#endif
vec4 cloudField(vec2 xz, float h, Weather w) {
#ifdef BLOCK_CLOUDS                                                                       // 一格就是一块，同一块里处处一样，云影也就是方的
    xz = (floor((xz + carried()) / SIDE) + 0.5) * SIDE - carried();
    h = (floor(h / TALL * TIERS) + 0.5) / TIERS * TALL;
#endif
#ifndef FIELD_READY
    return cloudFar(xz, h, w);
#else
    vec2 off = abs(xz - cameraPosition.xz) / (CELL * 128.0);
    float out_ = smoothstep(0.84, 0.96, max(off.x, off.y));
    vec4 here = vec4(0.0);
    if (out_ < 1.0) { vec2 q = fract((xz + carried()) / (CELL * 256.0)) * 256.0 + 1.0; here = textureLod(cloud_at, vec3(q.x / 258.0, h / TALL, q.y / 258.0), 0.0); }
    return out_ > 0.0 ? mix(here, cloudFar(xz, h, w), out_) : here;
#endif
}

/** 没修边的云有多实，小于 0 就是没有云。lift 是云底抬高了多少。 */
float cloudShape(vec4 f, float h, float lift) {
    float x = h * THICK / max(THICK * cloudTop(f.y) - lift, 18.0);
    return f.x + (1.0 - saturate(1.0 - f.y * 2.6)) * 0.075 * (1.0 - smoothstep(0.0, 0.62, x)) - x * x * 0.34 - smoothstep(0.07, 0.0, x) * 0.30;
}
#endif

float pick(vec2 c, int k) { ivec2 i = ivec2(c) & 1023; return chance(i.x * 1024 + i.y, k + 20); }            // 第 c 格的第 k 个随机数

// ---------- 照亮 ----------
/** 天空光照在云上，哪边亮一些：前三个数是朝哪边，第四个是分得多明显。白天是朝太阳的那边；太阳落下去以后西边的天还亮着，接着照西边，等月亮升起来了再换成朝月亮，换的时候先淡掉再出来。
    不能直接照光源的方向：日落那一刻光源从太阳换成月亮，正好掉个头，整片云会突然变个样。 */
vec4 aimed(vec3 lightDir) {
    if (sunAngle < 0.5) return vec4(lightDir, 1.0);
    return lightDir.y < 0.06 ? vec4(-lightDir.x, lightDir.y, -lightDir.z, smoothstep(0.06, 0.02, lightDir.y)) : vec4(lightDir, smoothstep(0.06, 0.12, lightDir.y));
}
const vec3 CLOUD_HUE = mix(vec3(1.0), CLOUD_TINT > 0.0 ? vec3(1.16, 1.00, 0.64) : vec3(0.74, 0.98, 1.32), abs(CLOUD_TINT));             // 菜单里调的冷暖
/** 照在云上的阳光，和云顶、云底四周的光。 */
void cloudLight(vec3 dir, vec3 sunDir, vec3 lightDir, vec3 sunlight, vec3 skyLight, vec3 bounce, out vec3 light, out vec3 top, out vec3 low) {
    if (SKY_BRIGHTNESS != 1.0 || NIGHT_SKY != 1.0) { float g = skyOnClouds(sunDir.y); skyLight *= g; bounce *= g; }
    // 太阳贴着地平线的那一阵，光从下面照上来，云底发红
    vec3 dusk = DUSK_CLOUD * CLOUD_DUSK * 0.30 * smoothstep(-0.17, -0.03, sunDir.y) * smoothstep(0.14, 0.0, sunDir.y) * (0.30 + 0.70 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * (1.0 - shaded(weatherNow().front)) * DUSK;
    light = mix(sunlight, vec3(luma(sunlight)), 0.60 * smoothstep(0.1, 0.45, lightDir.y)) * mix(0.58, 0.46, smoothstep(0.15, 0.6, lightDir.y));            // 太阳高的时候压一点，不然晒到的一面全是死白，看不出层次
    float late = smoothstep(0.04, -0.12, sunDir.y);
    if (sunAngle >= 0.5) light *= smoothstep(0.06, 0.14, lightDir.y);                                         // 月亮刚升起来时天边还亮，月光照不出来；这时云的明暗也还朝着西边，见 aimed
    light *= 1.0 - 0.34 * late;                                                                               // 月光照着的那面别白得发亮
    vec3 night = mix(vec3(1.0), vec3(1.42, 1.80, 2.22), late);                  // 夜里天是蓝的，云底映着它。不然云底比天还黑，像一团黑烟
    top = skyLight * vec3(0.17, 0.20, 0.25) * night + dusk * 0.45;
    low = (skyLight * vec3(0.07, 0.08, 0.105) + bounce * 0.07) * night * night + dusk;
    if (CLOUD_DUSK < 1.0) light = mix(light, vec3(luma(light)), (1.0 - CLOUD_DUSK) * 0.90 * smoothstep(0.45, 0.12, sunDir.y) * smoothstep(-0.08, 0.0, sunDir.y));          // 不想让云变红的，低低的阳光照在云上也是白的
    if (CLOUD_TINT != 0.0) { light *= CLOUD_HUE; top *= CLOUD_HUE; low *= CLOUD_HUE; }
    light *= CLOUD_SUNLIT; top *= CLOUD_SKYLIT; low *= CLOUD_UNDERLIT;
}
/** 光在云里会撞很多次。撞得越多，越不挑方向、越能钻到里面，这里算三档加起来。 */
vec3 cloudPhase(float mu) {
    vec3 p = vec3(mix(phaseMie(mu, 0.75), phaseMie(mu, -0.2), 0.3) + 0.10 * phaseMie(mu, 0.92), mix(phaseMie(mu, 0.38), phaseMie(mu, -0.1), 0.3), 0.0796);
    if (CLOUD_GLOW != 1.0) p.xy += (CLOUD_GLOW - 1.0) * (CLOUD_GLOW < 1.0 ? vec2(1.0) : vec2(1.5, 2.2)) * max(p.xy - 0.085, 0.0);               // 迎着太阳看时云边的亮光：比平均多出来的那部分，才加强或去掉
    return p * 12.566 * vec3(0.98, 0.62, 0.145);
}
/** d 是这一点有多浓，block 是朝太阳那边还隔着多厚的云，h 是多高。 */
vec3 cloudLit(float d, float block, float h, vec3 phase, vec3 light, vec3 ambientTop, vec3 ambientLow) {
    return light * dot(exp(-block * CLOUD_SHADE * DAY_SHADE * vec3(0.115, 0.045, 0.014)), phase) * (1.0 - 0.35 * exp(-d * 5.0)) + mix(ambientLow, ambientTop, sqrt(h));
}
const float SPREAD = CLOUD_RANGE == 0 ? 0.45 : CLOUD_RANGE == 2 ? 1.90 : 1.0;                // 云铺到多远
const float CLOUD_STOPS = 0.140 * CLOUD_DENSITY * CLOUD_DENSITY * DAY_DENSE;             // 走一格挡住多少光

#ifdef MIXED_CLOUDS
#include "/lib/cumulus.glsl"
#else
/** 云在地上的影子，0 是完全挡住。 */
float cloudShadow(vec3 worldPos, vec3 lightDir) {
#ifdef CLOUD_SHADOWS
    Weather w = weatherNow();
    worldPos.y += w.drop;
    if (lightDir.y < 0.06 || worldPos.y > CLOUD_LOW + 0.14 * THICK) return 1.0;
    vec3 up = lightDir / lightDir.y, at = worldPos + up * (CLOUD_LOW + 0.14 * THICK - worldPos.y);
    float dark = smoothstep(-0.02 * CLOUD_SHADOW_SOFT, 0.16 * CLOUD_SHADOW_SOFT, cloudShape(cloudField(at.xz, 0.14, w), 0.14, cloudLift(at.xz, w)));
    return 1.0 - min(mix(0.72, 0.96, overcast(w)) * CLOUD_SHADOW_DARK, 0.97) * dark * smoothstep(0.06, 0.2, lightDir.y);
#else
    return 1.0;
#endif
}
#endif

#ifdef BLOCK_CLOUDS
float cloudFirst = 0.0;                      // 上一次走的那条视线，看见的云有多远。抗锯齿要照着它挪
const float NOTHING = 60000.0;               // 没有云
// ---------- 像素风格的云：一块块方块堆起来的 ----------
// 整片跟着风走；哪一格有、哪一格没有，和真实风格的云是同一份，所以一样会长大、散开
const float PUFFED = 0.62 * BRICK_TALL, BRICK = THICK * TALL * PUFFED / TIERS;              // 一块是扁的，像原版的云：堆得太高、太方的话，天上是一坨一坨的
// 每一格有没有方块、多大、多实，由 bricks.csh 每帧算好一部分，存进立体图 brick_at，画的时候只查一次。以前是每个像素一路走一路现算，一个像素要查上百次噪声。
// 图是首尾相接的：格子的编号除以边长取余数，就是它在图里的位置，云飘走了、人走开了都不用搬
#if CLOUD_RANGE == 0
const int WALL = BRICK_SIZE == 0 ? 320 : BRICK_SIZE == 2 ? 80 : 160;
#elif CLOUD_RANGE == 2
const int WALL = BRICK_SIZE == 0 ? 1280 : BRICK_SIZE == 2 ? 320 : 640;
#else
const int WALL = BRICK_SIZE == 0 ? 704 : BRICK_SIZE == 2 ? 176 : 352;                                          // 横着有多少格。shaders.properties 里照这个建图
#endif
const int STOREYS = int(TIERS), PILE = STOREYS / 6;                                                             // 竖着有多少层；四格见方、PILE 层高的一堆算一个大格，大格空着的话一步跨过去。六个大格里各有没有方块，一位一个，记在 tops_at 里。图的上半截另记每一块朝太阳那边隔着多厚的云
int around(int x, int n) { return int(uint(x + n * 30000) % uint(n)); }                                      // 负数取余在规范里没有定义，先挪成正的
#ifdef BRICK_MAKER
float heave = 0.0;                           // 上一次查的那根柱子，翻涌把云底抬高了几层
/** 这一格有多实，小于 0 就是空的。k 是格子的编号。底层不收边，整朵云的底是平的，往上才一层层收拢。 */
float bulk(vec3 k, Weather w) {
    if (k.y < 0.0 || k.y > TIERS - 0.5) return -1.0;
    float h = (k.y + 0.5) / TIERS * TALL;
    vec4 f = cloudField((k.xz + 0.5) * BRICK_WIDE - carried(), h, w);
    float x = h / cloudTop(f.y);
    heave = f.z;
#if BRICK_SIZE == 0                                 // 小块的形状是从大格之间匀出来的，太光滑，像一个个蘑菇。再加一层小疙瘩
    float bumpy = smoothstep(-0.10, 0.07, f.x);                                      // 只往云身上加。离云远的地方加了，云边会撒一圈孤零零的碎方块
    if (bumpy > 0.0) f.x += ((textureLod(cloud_noise, k / vec3(24.0, 36.0, 24.0) - blown(20.0 * GROW), 0.0).g - 0.5) * 0.17 + (textureLod(cloud_noise, k.zxy / vec3(12.0, 12.0, 18.0) - blown(GROW * 41.0).zxy, 0.0).g - 0.5) * 0.11) * bumpy;
#endif
    return f.x + (1.0 - saturate(1.0 - f.y * 2.6)) * 0.115 * (1.0 - smoothstep(0.0, 0.62, x)) - x * x * 0.34;
}
float ceiling_ = 0.0, popping = 0.0;         // 头顶的天有多阴；是不是正在变天。画之前填好
/** 满天厚云时，云底一根根柱子高低错落，不然头顶只是一整块平板。返回这一列的底抬高了几层。 */
float hang(vec2 c) {
    float low = BRICK_BASE * TIERS / 24.0 * 2.4 * smoothstep(0.34, 0.76, textureLod(cloud_noise, vec3(c.x, 0.0, c.y) * (BRICK_WIDE / (CELL * 12.0)) + vec3(0.0, 0.17, 0.0) + blown(14.0 * GROW), 0.0).g);           // 平时底面也有高有低，不是刀切的一片
    if (ceiling_ < 0.01) return low;
    float n = textureLod(cloud_noise, vec3(c.x, 0.0, c.y) * (BRICK_WIDE / (CELL * 48.0)) + vec3(0.0, 0.41, 0.0) + blown(9.0 * GROW), 0.0).g;
    return low + BRICK_BASE * ceiling_ * TIERS / 24.0 * (2.6 * smoothstep(0.30, 0.74, n) + 0.24 * hash12(mod(c, 48.0)));                // 都是 48 格一轮：每小时归零的那一下，格子的编号正好跳过整数轮，看不出来
}
/** 这一格里的方块长到多大了，0 是没有，1 是占满一格。s 是 bulk。云聚拢、散开时，方块一点点长大、缩小，始终是实心的，不会半透明，也不会一下子蹦出来。 */
float grown(vec3 k, float s) {
    if (popping > 0.0) {                                    // 变天的时候，像爆米花：一块块先后不一地弹出来，弹过头一点再缩回去
        s += (hash12(mod(k.xz, 48.0) + k.y * 7.3) - 0.5) * 0.22 * popping;
        s = min(smoothstep(0.040, 0.130, s) * 1.10, 1.0);
        return min(s * (1.0 + 0.30 * popping * sin(s * 3.14159)), 1.0);
    }
    return min(smoothstep(0.040, 0.130, s) * 1.10, 1.0);
}
#else
uniform sampler3D brick_at;
uniform sampler2D tops_at;                    // 高积云每一列有多鼓、十六格见方里有没有方块、最高的柱子有多高，见 notes.glsl 和 bricks.csh
float popping = 0.0;
// 图里一格的数：0 是空的；到 0.5 是从小长到占满一格；再往上是长满的，1 是底不抬高，越接近 0.5 底抬得越高（翻涌的云底，见 bricks.csh）
uint column(uvec4 g, ivec2 o) { uvec2 r = o.y == 0 ? g.wz : g.xy; return o.x == 0 ? r.x : r.y; }
float layer(uint v, int y) { return uint(y) < 32u ? float(v >> y & 1u) : 0.0; }
/** 面前那一格和它旁边三格有没有长满的方块：x 是正前方 f，y 是再往 u 一格，z 是往 w 一格，w 是斜角。一竖列有哪几层记成一个数，一次取相邻的四列（notes.glsl 的 PILE_NOTES）。 */
vec4 beside(ivec3 f, ivec3 u, ivec3 w) {
    ivec2 back = max(-(u.xz + w.xz), ivec2(0)), low = f.xz - back;                                         // 四列里最小的那个角；正前方那一列在四列里的哪个位置
    bool upper = f.y > 23;
    uvec4 g = textureGather(notes_at, vec2(PILE_NOTES + 1 + ivec2(around(low.x, WALL), around(low.y, WALL) + (upper ? WALL + 1 : 0))) / vec2(textureSize(notes_at, 0)), 0);
    int y = f.y - (upper ? 16 : 0);
    return vec4(layer(column(g, back), y), layer(column(g, back + u.xz), y + u.y), layer(column(g, back + w.xz), y + w.y), layer(column(g, back + u.xz + w.xz), y + u.y + w.y));
}
/** 沿着视线一格一格走过去，空的大格一步跨过。返回颜色和背后还能透过来多少光。 */
vec4 brickMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow) {
    Weather sky = weatherNow();
    eye.y += sky.drop;
    vec3 gloom = exp(-vec3(0.49, 0.43, 0.32) * sky.dark);
    light *= gloom.x; ambientTop *= gloom.y; ambientLow *= gloom.z;
    float peak = min(cloudTop(min(sky.kind + 0.24, 1.0)) * 1.04, TALL), high = CLOUD_LOW + THICK * PUFFED * peak, t0 = (CLOUD_LOW - eye.y) / dir.y, t1 = (high - eye.y) / dir.y;
    if (t0 > t1) { float t = t0; t0 = t1; t1 = t; }
    t0 = max(t0, 0.0);
    float flat_ = max(length(dir.xz), 1e-4), reach = float(WALL / 2 - 10) * BRICK_WIDE / flat_;                      // 图里装得下多远
    t1 = min(t1, min(limit, reach));
    if (t1 <= 0.0 || t0 >= (CLOUD_FADE < 1.0 ? t1 : min(2600.0 * SPREAD, t1))) return vec4(0.0, 0.0, 0.0, 1.0);
    vec3 grid = vec3(BRICK_WIDE, BRICK, BRICK_WIDE), way = vec3(dir.x < 0.0 ? -1.0 : 1.0, dir.y < 0.0 ? -1.0 : 1.0, dir.z < 0.0 ? -1.0 : 1.0), slope = way * max(abs(dir), vec3(1e-5)) / grid;
    vec3 from = (eye + dir * (t0 + 0.02) + vec3(carried().x, -CLOUD_LOW, carried().y)) / grid, k = floor(from), pace = 1.0 / abs(slope), next = (way * (k - from) + way * 0.5 + 0.5) * pace;            // next 是往三个方向各走多远碰到下一格
    vec3 came = vec3(0.0, -way.y, 0.0), me = from - slope * (t0 + 0.02);              // came 是从哪一面走进这一格的，me 是人在第几格
    float gone = 0.0, deep = 0.0;
    bool hit = false;
    vec3 cell = k, side = came;
    ivec3 seat = ivec3(0);
    const vec3 HEAP = vec3(4.0, float(PILE), 4.0);
    const int MOST = WALL / 2 + 64;                                                                  // 走到图的边上为止，斜着走步数最多；平常一二十步就结束了
    // 走到碰着一块为止，出了循环再算明暗。显卡三十二个像素一伙一起走，在循环里算，一伙里谁碰到大家都得陪着；外面再套一层“看不够实就接着走”，也要慢一大半。
    // 所以方块一律是实的，一条视线只碰一块
    for (int i = 0; i < MOST; i++) {
        ivec3 h = ivec3(k), c = ivec3(around(h.x, WALL), h.y, around(h.z, WALL));
        uint filled = uint(texelFetch(tops_at, ivec2(c.x >> 2, (c.z >> 2) + TOPS_LOW), 0).r * 255.0 + 0.5);
        float v = texelFetch(brick_at, ivec3(c.x, clamp(c.y, 0, STOREYS - 1), c.z), 0).r;                                  // 两样一起查，只等一次
        if (uint(h.y) >= uint(STOREYS) || (filled >> (h.y / PILE) & 1u) == 0u) {                 // 这一大格是空的，直接走到它的对面。整根柱子都空的，上下也不用管
            vec3 big = filled == 64u ? vec3(16.0, HEAP.y, 16.0) : HEAP;              // 周围十六格见方都空着，跨得更远
            filled &= 63u;
            vec3 heap = floor(k / big), edge = (heap + way * 0.5 + 0.5) * big, far_ = (edge - from) / slope;
            if (filled == 0u) far_.y = 1e9;
            gone = min(far_.x, min(far_.y, far_.z));
            if (t0 + gone > t1) break;
            vec3 out_ = step(far_, min(far_.yzx, far_.zxy)), spot = from + slope * gone;
            k = mix(clamp(floor(spot), vec3(heap.x * big.x, filled == 0u ? -1.0 : heap.y * big.y, heap.z * big.z), vec3(heap.x * big.x + big.x - 1.0, filled == 0u ? TIERS : heap.y * big.y + big.y - 1.0, heap.z * big.z + big.z - 1.0)), edge + way * 0.5 - 0.5, out_);
            next = (way * (k - from) + way * 0.5 + 0.5) * pace;
            came = dot(out_, vec3(1.0)) > 1.5 ? vec3(0.0, -way.y, 0.0) : -way * out_;
            continue;
        }
        if (v > 0.0) {
            float size = min(v * 2.0, 1.0), near_ = t0 + gone < 40.0 ? smoothstep(5.0, 16.0, length((k + 0.5 - me) * grid)) : 1.0, lift = v > 0.5 ? 2.0 - 2.0 * v : 0.0, in_ = gone, out_ = 1e9;
            vec3 face = came;
            size *= near_;                                                                     // 贴近人的缩起来，在身边让出一个洞，不然飞进云里满屏是白的
            if (size < 1.0 || lift > 0.0) {
                // 没长满的：这一格里放一个按 size 缩小的方块，左右居中、贴着底，像站在下面那一块上，云底始终是平的。看视线碰不碰得到它
                float half_ = 0.5 * size + 0.002;                                                  // 多出一丝丝，挨着的两块之间才不会漏出针眼
                vec3 lo = vec3(k.x + 0.5 - half_, k.y + lift - 0.002, k.z + 0.5 - half_), hi = vec3(k.x + 0.5 + half_, k.y + max(size, lift + 0.05) + 0.002, k.z + 0.5 + half_);
                vec3 a = (lo - from) / slope, b = (hi - from) / slope, enter = min(a, b), leave = max(a, b);
                in_ = max(enter.x, max(enter.y, enter.z)); out_ = min(leave.x, min(leave.y, leave.z));
                face = in_ <= 0.0 || enter.y >= max(enter.x, enter.z) ? vec3(0.0, -way.y, 0.0) : enter.x >= enter.z ? vec3(-way.x, 0.0, 0.0) : vec3(0.0, 0.0, -way.z);           // 一开始就在里面的，是从云底、云顶进来的
            }
            if (in_ < out_ && out_ > 0.0 && t0 + in_ < t1 && size > 0.02) {
                hit = true; cell = k; seat = c; side = face; deep = max(in_, 0.0);
                break;
            }
        }
        vec3 over = step(next, min(next.yzx, next.zxy));
        gone = min(next.x, min(next.y, next.z));
        if (t0 + gone > t1) break;
        k += way * over;
        next += pace * over;
        came = dot(over, vec3(1.0)) > 1.5 ? vec3(0.0, -way.y, 0.0) : -way * over;
    }
    if (!hit) return vec4(0.0, 0.0, 0.0, 1.0);
    float t = t0 + deep, d = smoothstep(1.0, 0.9, t / reach) * exp(-sqr(t * CLOUD_FADE / mix(2300.0 * SPREAD, 950.0, sky.murk))) * BRICK_SOLID;                 // 图的边上、很远的地方慢慢淡掉
    // 每个朝向一个底色，和游戏里方块的画法一样：顶上最亮，两对侧面一深一浅，底下最暗。没有太阳的夜里，全靠它看得出一块一块
    float tone_ = mix(1.0, side.y > 0.5 ? 1.0 : side.y < -0.5 ? 0.46 : abs(side.x) > 0.5 ? 0.66 : 0.84, BRICK_FACES);
    // 凹角、贴着墙根和被上面压住的地方暗下去：看这个面前方最近的几格。正前方也有一块的，是两块之间的窄缝，更暗
    vec3 at = from + slope * deep - cell - 0.5, u = abs(side.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), w = abs(side.z) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
    float p = dot(at, u) * 2.0, q = dot(at, w) * 2.0, pp = p * p, qq = q * q;
    u *= p < 0.0 ? -1.0 : 1.0; w *= q < 0.0 ? -1.0 : 1.0;
    vec4 by = beside(ivec3(cell + side), ivec3(u), ivec3(w));
    float ao = (1.0 - 0.44 * BRICK_SEAMS * max(max(by.y * pp, by.z * qq), by.w * pp * qq)) * (1.0 - 0.70 * min(BRICK_SEAMS, 1.35) * by.x);
    // 朝太阳那边还隔着多厚的云，更新云的时候算好了（bricks.csh）
    float block = texelFetch(brick_at, ivec3(seat.x, seat.y + STOREYS, seat.z), 0).r * 2.7;
    float straight = max(dot(side, lightDir), 0.0), tall = saturate((cell.y + 0.5) / TIERS * TALL / (0.75 * peak)), glow = min(0.24 * phaseMie(dot(dir, lightDir), 0.6) * 12.566, 1.3) * CLOUD_GLOW;
    vec3 lit = light * ((0.14 + 1.18 * straight) * exp(-block * 0.80) + (0.26 * CLOUD_SCATTER + glow * exp(-block * 0.4)) * tone_ * exp(-block * 0.30)) * (0.35 + 0.65 * ao)
        + mix(ambientLow, ambientTop, 0.15 + 0.35 * (side.y * 0.5 + 0.5) + 0.50 * tall) * tone_ * ao * 2.05;
    cloudFirst = t;
    return vec4(lit * d * CLOUD_BRIGHTNESS * DAY_LIGHT, 1.0 - d);
}
#endif
#endif

#if defined MIST_CLOUDS && !defined BRICK_MAKER
// ---------- 光雾方块 ----------
// 一根根方柱，中间高四周低，底是齐的。里面是雾：底下最浓，往上越来越淡，顶上化进天空；视线穿过多厚就有多实，所以边角透亮，里外一层透着一层。
// 每根柱子多高、多浓是更新云场时顺手记下的（skyfield.csh），所以云怎么聚、怎么散、怎么翻涌、变天时怎么合拢裂开，都和别的样式一样
uniform sampler2D mist_at;
const float MIST_UNDER = 0.16 * CLOUD_SCATTER, MIST_SHADE = 0.10 * CLOUD_SCATTER;            // 云底最暗还有多亮；背光的一面还有多亮
const float MIST_FIRM = 0.60, MIST_DENSE = 0.90 * CLOUD_DENSITY * CLOUD_DENSITY * DAY_DENSE, MIST_DEEP = 1.25 * CLOUD_SHADE * DAY_SHADE;              // 从多高开始化，往下都是实的；多浓；暗面多暗
// 化开的那一截分成一层一层，每层 MIST_STAIR 格厚，层里一样浓：很远的看着是慢慢化开，近一些是一级级透明的台阶，不是虚的一片。下面的 down 是离柱子顶多少格，z 是 mistLayers
const float MIST_STAIR = 3.0;
/** 这根柱子化开的那一截有几层，和层数平方的倒数。下面两个都要用。 */
vec2 mistLayers(float tall) { float n = tall * ((1.0 - MIST_FIRM) / MIST_STAIR); return vec2(n, 1.0 / (n * n)); }
/** 这么深的地方雾有多浓。 */
float mistAt(float down, vec2 z) { float i = floor(down / MIST_STAIR) + 1.0; return i > z.x ? 1.0 : i * i * z.y; }
/** 从顶到这么深一共攒了多少。每层的浓淡是平方数，前几层加起来有现成的式子。 */
float mistUpTo(float down, vec2 z) {
    float i = min(floor(down / MIST_STAIR), floor(z.x)), j = i + 1.0;
    return i * j * (i + j) * z.y * (MIST_STAIR / 6.0) + (down - i * MIST_STAIR) * (j > z.x ? 1.0 : j * j * z.y);
}
const float MIST_REACH = (124.0 - 4.0 * float(MIST_FOLD)) * CELL;                                             // 画到多远，表里装得下的
const int MIST_HEAP = MIST_FOLD == 1 ? 2 : MIST_FOLD == 2 ? 1 : 0;                                            // 几根见方算一大格，是 2 的几次方。大格里没有够得着视线的，一步跨过去
/** 第 c 根柱子的顶有多高（格）、多浓、底抬高了多少。 */
vec3 mistSeen(ivec2 c) { return texelFetch(mist_at, c * MIST_FOLD + MIST_FOLD / 2 & 255, 0).rgb * vec3(MIST_MOST, 1.0, MIST_HANG); }
/** 最高的柱子到哪，从云底数起。 */
float mistPeak(Weather sky) { return MIST_LEAST + min(cloudTop(min(sky.kind + 0.24, 1.0)) * 1.04, TALL) * THICK * MIST_RISE * (1.0 + 0.45 * turning(sky)); }
/** 沿着视线一根一根走过去。返回颜色和背后还能透过来多少光。 */
vec4 mistMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow) {
    Weather sky = weatherNow();
    eye.y += sky.drop - CLOUD_LOW;                                                                         // 下面的高度都从云底数起
    vec3 gloom = exp(-vec3(0.49, 0.43, 0.32) * sky.dark);
    vec3 tint = mix(vec3(0.748, 0.820, 1.180), vec3(1.02, 1.00, 0.92), smoothstep(0.06, -0.12, sin(sunAngle * 6.2831853)));                   // 暗面偏蓝紫；夜里天本来就蓝，不用再加
    float sunless = saturate(overcast(sky) * max(0.30 + 0.90 * sky.dark, 0.80 * rain_gather));                                       // 阴雨天没有太阳，明暗全靠朝向；颜色也收回灰的，不然满天蓝紫
    tint = mix(tint, vec3(0.96, 0.98, 1.02), sunless);
    light *= gloom.x * vec3(1.039, 0.987, 0.870); ambientTop *= gloom.y * tint; ambientLow *= gloom.z * tint;                                 // 亮面偏奶白
    float a = -eye.y / dir.y, b = (mistPeak(sky) - eye.y) / dir.y, t0 = max(min(a, b), 0.0), t1 = min(max(a, b), min(limit, MIST_REACH / max(length(dir.xz), 1e-4)));
    if (t1 <= t0 || t0 > 2600.0 * SPREAD) return vec4(0.0, 0.0, 0.0, 1.0);
    vec2 home = (eye.xz + carried()) / SIDE;
    ivec2 base = ivec2(floor(home));                                                                       // 从人在的那一根数起，离原点再远也不丢精度
    vec2 slope = dir.xz / SIDE, p = home - vec2(base) + slope * t0, k = floor(p), way = vec2(dir.x < 0.0 ? -1.0 : 1.0, dir.z < 0.0 ? -1.0 : 1.0), pace = 1.0 / max(abs(slope), vec2(1e-7)), next = (way * (k - p) + way * 0.5 + 0.5) * pace;
    float flat_ = max(length(lightDir.xz), 1e-3), glow = min(0.24 * phaseMie(dot(dir, lightDir), 0.6) * 12.566, 1.3) * CLOUD_GLOW, tallest = 200.0 * THICK / 140.0;
    vec4 aim_ = aimed(lightDir);
    float gone = 0.0, clear = 1.0, far_away = 0.0, last = 0.0;                                                  // gone 是从 t0 起走了多远，last 是上一根走到头时雾有多浓，far_away 是看见的云平均多远
    vec3 sum = vec3(0.0), face = vec3(0.0, -1.0, 0.0), came = vec3(0.0, dir.y < 0.0 ? 1.0 : -1.0, 0.0);            // face 是从哪一面走进云里的，came 是从哪一面走进这一根的
    const int MOST = MIST_FOLD == 1 ? 180 : 110;
    ivec2 busy = ivec2(1 << 30);                                                                            // 查过、知道有云的那一大片（十六格云场见方）
    for (int i = 0; i < MOST && clear > 0.02; i++) {
        ivec2 c = base + ivec2(k);
        float h0 = eye.y + dir.y * (t0 + gone);
        if (MIST_HEAP > 0) {
            // 先看十六格见方的一大片，再看四格见方的一大格：里面最高的也够不着视线，就一步跨过去
            ivec2 area = c >> MIST_HEAP + 2;
            int fold = area != busy && texelFetch(tops_at, ivec2(0, TOPS_LOW + 64) + (area & 15), 0).r * MIST_MOST <= max(min(h0, eye.y + dir.y * t1), 0.0) ? MIST_HEAP + 2 : 0;
            if (fold == 0) {
                busy = area;
                vec2 near_ = ((vec2((c >> MIST_HEAP << MIST_HEAP) - base) + (way * 0.5 + 0.5) * float(1 << MIST_HEAP)) - p) * way * pace;
                if (texelFetch(tops_at, ivec2(0, TOPS_LOW) + (c * MIST_FOLD >> 2 & 63), 0).r * MIST_MOST <= max(min(h0, eye.y + dir.y * (t0 + min(near_.x, near_.y))), 0.0)) fold = MIST_HEAP;
            }
            if (fold > 0) {
                int wide = 1 << fold;
                ivec2 heap = (c >> fold << fold) - base;
                vec2 far_ = ((vec2(heap) + (way * 0.5 + 0.5) * float(wide)) - p) * way * pace;
                float out_ = min(far_.x, far_.y);
                if (t0 + out_ >= t1) break;
                bool x = far_.x < far_.y;
                vec2 spot = clamp(floor(p + slope * out_), vec2(heap), vec2(heap + wide - 1));
                k = x ? vec2(float(heap.x) + (way.x > 0.0 ? float(wide) : -1.0), spot.y) : vec2(spot.x, float(heap.y) + (way.y > 0.0 ? float(wide) : -1.0));
                next = (way * (k - p) + way * 0.5 + 0.5) * pace;
                gone = out_;
                came = x ? vec3(-way.x, 0.0, 0.0) : vec3(0.0, 0.0, -way.y);
                last = 0.0;
                continue;
            }
        }
        float end = min(next.x, next.y), upto = min(end, t1 - t0);
        vec3 m = mistSeen(c);
        vec2 z = mistLayers(max(m.x - m.z, 0.01));
        if (m.y > 0.0) {
            // 这一段里，在柱子里面的那一截
            float from = gone, to = upto, tall = m.x - m.z;
            bool roof = dir.y < 0.0 && h0 > m.x, floor_ = dir.y > 0.0 && h0 < m.z;                                 // 从柱子顶上落进来的；从抬高了的底下钻进来的
            if (dir.y > 0.0) { to = min(to, gone + (m.x - h0) / dir.y); if (floor_) from = gone + (m.z - h0) / dir.y; }
            else { if (roof) from = gone + (h0 - m.x) / -dir.y; to = min(to, gone + max(h0 - m.z, 0.0) / -dir.y); }
            if (to > from) {
                float ha = eye.y + dir.y * (t0 + from), hb = eye.y + dir.y * (t0 + to), down = clamp(m.x - ha, 0.0, tall), thick = mistAt(down, z) * m.y;
                if (roof) face = vec3(0.0, 1.0, 0.0); else if (last < 0.4 * thick) face = floor_ ? vec3(0.0, -1.0, 0.0) : came;                // 本来就在云里走着的，不算又从侧面进来，不然每过一根就是一道缝
                float deep = abs(hb - ha) > 0.05 ? abs(mistUpTo(clamp(m.x - hb, 0.0, tall), z) - mistUpTo(down, z)) / abs(dir.y) * m.y : thick * (to - from);         // 一路上的雾加起来有多厚
                float skin = 0.88 * smoothstep(1100.0, 300.0, t0 + from) * sqrt(max(thick - last, 0.0));                                              // 每一层外面有一层皮，碰到就显出来，轮廓才是一条线；很远的没有，照样慢慢化开
                float much = (1.0 - (1.0 - skin) * exp(-MIST_DENSE * deep)) * smoothstep(2.0, 16.0, t0 + from);
                if (much > 0.003) {
                    float seen = ha + clamp((hb - ha) * 0.5, -3.0, 3.0), up = saturate(seen / tallest), shade = 0.0;
                    for (int q = 0; q < 3; q++) {                                                          // 朝太阳那边的三根柱子，比这里高出多少
                        float away_ = q == 0 ? 1.0 : q == 1 ? 2.1 : 3.6;
                        vec3 there = mistSeen(base + ivec2(floor(k + 0.5 + aim_.xz / flat_ * away_)));
                        shade += (q == 0 ? 0.55 : q == 1 ? 0.35 : 0.25) * clamp(there.x * there.y - seen - away_ * SIDE * lightDir.y / flat_ * 0.6, 0.0, 60.0);
                    }
                    float lit = exp(-shade / 24.0 * MIST_DEEP), side = dot(face, lightDir), under = exp(-m.x / 60.0 * MIST_DEEP), power, high;
                    if (face.y < -0.5) { power = MIST_UNDER + 0.60 * under + glow * 0.30 * under; high = 0.25 + 0.50 * under; }                                               // 底面：云薄的地方透亮，厚的地方沉下去
                    else { power = (0.52 + 0.62 * max(side, 0.0) + 0.18 * min(side, 0.0)) * (MIST_SHADE + (1.0 - MIST_SHADE) * lit) + 0.22 * up + glow * 0.55 * lit * (0.4 + 0.6 * up); high = 0.35 + 0.55 * up + 0.10 * mix(0.5, lit, aim_.w); }
                    float tone = face.y < -0.5 ? 0.62 + 0.20 * under + 0.42 * m.z / MIST_HANG : face.y > 0.5 ? 1.15 : abs(face.x) > 0.5 ? 0.98 : 1.24;                      // 底面沉，垂得越低越沉；两对侧面一深一浅
                    sum += (light * power * 1.20 + mix(ambientLow, ambientTop, high) * 2.05 * mix(1.0, tone, sunless)) * much * clear;
                    far_away += (t0 + from) * much * clear;
                    clear *= 1.0 - much;
                }
            }
        }
        if (t0 + end >= t1) break;
        float h1 = eye.y + dir.y * (t0 + end);
        last = m.y > 0.0 && h1 > m.z && h1 < m.x ? mistAt(m.x - h1, z) * m.y : 0.0;
        if (next.x < next.y) { k.x += way.x; next.x += pace.x; came = vec3(-way.x, 0.0, 0.0); } else { k.y += way.y; next.y += pace.y; came = vec3(0.0, 0.0, -way.y); }
        gone = end;
    }
    float t = clear < 0.999 ? far_away / (1.0 - clear) : t0;
    cloudFirst = t;
    float fade = exp(-sqr(t * CLOUD_FADE / mix(1900.0 * SPREAD, 950.0, sky.murk))) * smoothstep(1.0, 0.80, t * length(dir.xz) / MIST_REACH);
    return vec4(sum * fade * CLOUD_BRIGHTNESS * DAY_LIGHT, mix(1.0, clear, fade));
}
#endif

#if defined BLOCK_CLOUDS && !defined BRICK_MAKER
/** 返回云的颜色和背后还能透过来多少光。eye 是人在哪，limit 是最远看到哪（前面有地面时）。 */
vec4 cloudMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise) {
#ifdef MIST_CLOUDS
    return mistMarch(eye, dir, limit, lightDir, light, ambientTop, ambientLow);
#else
    return brickMarch(eye, dir, limit, lightDir, light, ambientTop, ambientLow);
#endif
}
#endif
#ifndef MIXED_CLOUDS
/** 从这个地方朝太阳看过去，有没有云挡着，1 是没有。 */
float cloudGap(vec3 p, vec3 lightDir) {
    Weather w = weatherNow();
    p.y += w.drop;
    if (p.y > CLOUD_HIGH) return 1.0;
    vec2 at = p.xz + lightDir.xz * max(CLOUD_LOW + 0.14 * THICK - p.y, 0.0) / max(lightDir.y, 0.05);
    return smoothstep(0.14, -0.02, cloudShape(cloudField(at, 0.14, w), 0.14, cloudLift(at, w)));
}
#endif

const float HIGH_PACE = CLOUD_SPEED * HIGH_SPEED;                       // 高空的云飘多快
/** 高积云里的一粒粒。at 是头顶那张平面上的位置，inside 是在这一片的多里面，0 是边上、1 是正中。返回 x 有多厚，y 朝着光的那面亮多少。 */
vec2 fleece(vec2 at, float inside, vec3 lightDir) {
    const vec2 LEAN = vec2(0.37, 0.23);                                  // 斜着切过立体噪声：往前走一整格就换了一层，不会一遍遍看到同一朵云
    const vec2 GUST = vec2(0.94, 0.35), SIDE = vec2(-0.35, 0.94);        // 往一个方向压扁一些，排成一道道。方向不跟着风转，不然满天的云会绕着头顶打转
    const mat2 GO = mat2(GUST.x * 3.9, SIDE.x * 2.1, GUST.y * 3.9, SIDE.y * 2.1) * (11.8 * HIGH_PACE);          // 往东、往南吹一小时，各挪几圈
    at = vec2(dot(at, GUST) * 3.9, dot(at, SIDE) * 2.1) / HIGH_SCALE + LAYOUT_HIGH;
    vec4 aim_ = aimed(lightDir);
    vec2 to = vec2(dot(aim_.xz, GUST) * 1.8, dot(aim_.xz, SIDE));
    vec3 q = vec3(at.x, dot(at, LEAN), at.y), sun = vec3(to.x, dot(to, LEAN), to.y);
    vec3 base = q + vec3(windborne(WIND_HIGH, GO), 0.0).xzy + blown(62.0 * GROW), mid = q * 3.7 + 0.31 + vec3(windborne(WIND_HIGH, GO * 3.7), 0.0).xzy + blown(154.0 * GROW);              // 再叠一层细的，头顶上才不糊
    float d = textureLod(cloud_noise, base, 0.0).g, lit = textureLod(cloud_noise, base + sun * 0.030, 0.0).g, a = textureLod(cloud_noise, mid, 0.0).g, a2 = textureLod(cloud_noise, mid + sun * 0.050, 0.0).g;
    float x = (d - mix(0.66, 0.30, inside)) / 0.40, thick = smoothstep(-0.20, 1.15, x - max((1.0 - a) * 0.50 - 0.23, -0.04) * mix(0.35, 0.90, saturate(1.0 - x)));
    return vec2(thick, clamp(1.0 + ((d - lit) * 1.5 + (a - a2) * 0.6) * aim_.w, 0.72, 1.30) * mix(1.04, 0.90, thick));
}

/** 高空的三种薄云，都不用一步步走，直接查图。返回 x 有多浓，y 朝着光的那面亮多少（1 是平均）。方块云的高积云不在这里，见 flockMarch。 */
vec2 highClouds(sampler2D feather, vec3 dir, vec3 lightDir, Weather w) {
    if (dir.y <= 0.02) return vec2(0.0, 1.0);                                // 地平线以下没有，往下算还会除以零
    float low = smoothstep(0.02, 0.28, dir.y), thin = 0.0, shine = 1.0;
    vec2 p = dir.xz / (dir.y + 0.16) * (0.34 / HIGH_SCALE) + LAYOUT_HIGH;
    // 这一片有没有，跟着时间慢慢换地方
    vec2 where = textureLod(cloud_noise, vec3(p * 0.23 + windborne(WIND_HIGH, 5.8 * HIGH_PACE), 0.0).xzy + blown(11.0 * GROW), 0.0).rg;
    if (w.wisps > 0.01) {                                                  // 卷云：一片片羽毛。整片跟着高空的风走，被慢慢扯弯；里面的丝顺着自己的方向往前流，所以一直在变
        vec2 at = cameraPosition.xz + dir.xz / (dir.y + 0.16) * 640.0, off = abs(at - cameraPosition.xz) / (CELL * 128.0), bent = vec2(0.0);
#ifdef FIELD_READY
        if (max(off.x, off.y) < 1.0) { vec2 q = fract((at + carried()) / (CELL * 256.0)) * 256.0 + 1.0; bent = textureLod(cloud_at, vec3(q.x / 258.0, 0.96, q.y / 258.0), 0.0).ba * smoothstep(1.0, 0.7, max(off.x, off.y)) * 0.00030; }
#elif defined MIXED_CLOUDS
        bent = (textureLod(cloud_noise, vec3(at / 2600.0, 0.23).xzy + along(2600.0) + blown(9.0 * GROW), 0.0).rg - 0.5) * 0.026;
#endif
        vec2 a = p * vec2(0.86, 0.70) + bent;
        const mat2 GO = mat2(0.86, 0.0, 0.0, 0.70) * (15.3 * HIGH_PACE);
        float plume = textureLod(feather, a + windborne(WIND_HIGH, GO), 0.0).r, silk = textureLod(feather, a * vec2(3.0, 1.5) + bent + 0.37 + windborne(WIND_HIGH, mat2(3.0, 0.0, 0.0, 1.5) * GO) + blown(vec3(27.0, 0.0, 48.0) * GALE).xz, 0.0).r;
        thin = plume * (0.62 + 0.95 * silk) * smoothstep(0.46, 0.80, where.r + 0.34 * max(w.wisps - 0.3, 0.0)) * min(w.wisps, 1.3);
    }
#ifndef BLOCK_CLOUDS
    if (w.scales > 0.01) {                                                 // 高积云：只占一块天，里面挨得紧，缝里也蒙着淡淡一层，到边上才一粒粒散开、化掉。要是满天均匀地撒，就像爆米花
        vec2 flat_ = dir.xz / (dir.y + 0.10);
        float big = textureLod(cloud_noise, vec3(p * 0.38 + vec2(0.4, 0.2) + windborne(WIND_HIGH, 9.5 * HIGH_PACE), 0.3).xzy + blown(13.0 * GROW), 0.0).r + 0.10 * (where.g - 0.45);
        big += 0.34 * (textureLod(cloud_noise, vec3(p * 1.25 + windborne(WIND_HIGH, 31.0 * HIGH_PACE), 0.7).xzy + blown(41.0 * GROW), 0.0).g - 0.45);              // 边上碎一些
        float inside = smoothstep(0.0, 0.36, big - 0.90 + 0.52 * w.scales), high = smoothstep(0.05, 0.25, dir.y);
        if (inside > 0.0 && high > 0.0) {
            vec2 puff = fleece(flat_, inside, lightDir);
            thin = max(thin, pow(inside, 0.8) * high * (0.28 + 0.88 * puff.x));
            shine = mix(1.0, puff.y, saturate(puff.x * 1.4));
        }
    }
#endif
    if (w.veil > 0.01) thin = max(thin, w.veil * (0.20 + 0.42 * where.r + 0.26 * textureLod(feather, p * 0.5 + 0.21 + windborne(WIND_HIGH, 7.8 * HIGH_PACE), 0.0).r));              // 薄幕：有浓有淡，带一点丝
    return vec2(thin * HIGH_CLOUDS * DAY_HIGH * low, shine * (1.0 + 0.55 * w.veil));
}

/** 太阳贴着地平线的那一阵，高处的云还晒得到太阳，从下面被染成橙红。 */
vec3 duskGlow(vec3 dir, vec3 sunDir) { return (SUNSET_COLOR == 0 ? vec3(1.00, 0.40, 0.23) : DUSK_CLOUD) * CLOUD_DUSK * 0.62 * smoothstep(-0.16, -0.01, sunDir.y) * smoothstep(0.17, 0.02, sunDir.y) * (0.22 + 0.78 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * DUSK; }

#ifdef BLOCK_CLOUDS
// ---------- 方块云里的高积云：很高的地方，一小团一小团的方块 ----------
// 以前是往天上贴一层没有厚度的方片，像撒了一天的碎纸。现在每一团都是立体的，中间鼓，上下一层层收圆，比低处的云远，所以看着小，飘得也慢。
// 每一列有多鼓，由 bricks.csh 算好存进 tops_at，每帧算十六分之一；画的时候沿着视线一格一格走，一列只查一次
const int FLOCK = 512, HEAP_WIDE = BRICK_SIZE == 0 ? 8 : 4;                                          // 图有多少格见方，花纹也正好这么多格一循环；两团隔几格
const float FLOCK_TIERS = BRICK_SIZE == 0 ? 5.0 : 3.0, FLOCK_LOW = CLOUD_LOW + THICK * TALL * PUFFED + 120.0;                // 一团最厚几层；多高，总在最高的低云上面
/** 这一层被风带走了多远，一小时一万来格。 */
vec2 flockDrift() { return windborne(WIND_HIGH, 10800.0 * HIGH_PACE / (float(FLOCK) * BRICK_WIDE)) * (float(FLOCK) * BRICK_WIDE) + LAYOUT; }
#ifdef BRICK_MAKER
/** 这一列有多鼓：0 以下是空的，1 是一团的正中间。c 是格子的正中。一团多大，看它自己那里该有多密的云，所以整团一起长、一起缩；挨着的几团会连起来。 */
float flockFill(vec2 c, float scales) {
    const float WIDE = float(HEAP_WIDE), LOOP = float(FLOCK), WIDEST = BRICK_SIZE == 0 ? 4.6 : 2.6;
    float best = -0.6;
    vec2 heap = floor(c / WIDE);
    for (int n = 0; n < 9; n++) {
        vec2 i = heap + vec2(n % 3, n / 3) - 1.0, mid = (i + 0.5) * WIDE;
        ivec2 id = ivec2(mod(i, LOOP / WIDE));
        int key = id.x * 128 + id.y;
        vec2 bend = textureLod(cloud_noise, vec3(mid.x / 128.0, 0.55, mid.y / 128.0) + blown(9.0 * GROW), 0.0).rg - 0.5;                    // 一行行的排得弯一些，不然像撒在格子纸上
        vec2 at = mid + ((vec2(chance(key, 31), chance(key, 32)) - 0.5) * 0.60 + bend * 1.3) * WIDE, to = (c - at) * vec2(1.0, 0.85 + 0.40 * chance(key, 33));
        if (dot(to, to) >= sqr(1.15 * WIDEST) * (1.0 - best)) continue;                                                            // 再大也够不着这一列
        float much = textureLod(cloud_noise, vec3(at.x / 256.0 + 0.4, 0.3, at.y / 256.0 + 0.2) + blown(13.0 * GROW), 0.0).r + 0.34 * (textureLod(cloud_noise, vec3(at.x / 102.4, 0.7, at.y / 102.4) + blown(41.0 * GROW), 0.0).g - 0.45);
        float R = WIDEST * sqrt(smoothstep(0.0, 0.34, much - 0.90 + 0.52 * scales) * smoothstep(0.0, 0.2, scales)) * (0.45 + 0.70 * chance(key, 34));
        if (R > 1.0) best = max(best, 1.0 - dot(to, to) / (R * R) - smoothstep(2.0, 1.0, R));                                      // 小的从无到有慢慢鼓出来，不是一下子蹦出来
    }
    return best <= -0.6 ? -1.0 : best + (textureLod(cloud_noise, vec3(c.x / 32.0, 0.15, c.y / 32.0) + blown(30.0 * GROW), 0.0).g - 0.5) * 0.55;             // 边上参差一些
}
#else
#define FLOCK_READY
/** 第 y 层要多鼓才有方块：中间那层最宽，往上往下一层比一层难。 */
float flockNeed(float y) { float d = abs(y - 0.5 * (FLOCK_TIERS - 1.0)); return d * (0.11 + 0.09 * d) * (BRICK_SIZE == 0 ? 1.0 : 1.75); }
float flockSeen(ivec2 c) { return texelFetch(tops_at, ivec2(around(c.x, FLOCK), around(c.y, FLOCK)), 0).r; }
/** 沿着视线穿过这一层。返回颜色，和把后面的天盖住了多少。 */
vec4 flockMarch(vec3 eye, vec3 dir, vec3 sunDir, vec3 lightDir, vec3 sunlight, vec3 skyLight, vec3 bounce) {
    float t0 = (FLOCK_LOW - eye.y) / dir.y, reach = float(FLOCK / 2 - 8) * BRICK_WIDE / max(length(dir.xz), 1e-4);
    if (t0 <= 0.0 || t0 > reach) return vec4(0.0);
    float cover = exp(-sqr(t0 * CLOUD_FADE / (2300.0 * SPREAD))) * smoothstep(1.0, 0.72, t0 / reach) * min(0.92 * HIGH_CLOUDS * DAY_HIGH, 0.97);
    if (cover < 0.01) return vec4(0.0);
    cloudFirst = t0;
    vec2 home = (eye.xz + flockDrift()) / BRICK_WIDE;
    ivec2 base = ivec2(floor(home));                                                          // 人在哪一格单独记着，下面都从这一格数起：离原点几十万格远也不丢精度
    vec3 grid = vec3(BRICK_WIDE, BRICK, BRICK_WIDE), way = vec3(dir.x < 0.0 ? -1.0 : 1.0, 1.0, dir.z < 0.0 ? -1.0 : 1.0), slope = way * max(abs(dir), vec3(1e-5)) / grid;
    vec3 from = vec3(home.x - float(base.x), (eye.y - FLOCK_LOW) / BRICK, home.y - float(base.y)) + dir * (t0 + 0.02) / grid, k = floor(from), pace = 1.0 / abs(slope), next = (way * (k - from) + way * 0.5 + 0.5) * pace;
    float f = flockSeen(base + ivec2(k.xz));
    for (int i = 0; i < 40; i++) {
        if (f <= 0.0) {                                                                       // 这一列是空的，直接走到隔壁
            float t = min(next.x, next.z), y = from.y + slope.y * t;
            if (y >= FLOCK_TIERS) break;
            k.y = floor(y);
            next.y = (k.y + 1.0 - from.y) * pace.y;
        } else {
            float size = min(smoothstep(0.0, 0.16, f - flockNeed(k.y)) * 1.05, 1.0);
            if (size > 0.22) {
                float half_ = 0.5 * size + 0.002;
                vec3 a = (k + 0.5 - half_ - from) / slope, b = (k + 0.5 + half_ - from) / slope, enter = min(a, b), leave = max(a, b);
                float in_ = max(enter.x, max(enter.y, enter.z));
                if (in_ < min(leave.x, min(leave.y, leave.z))) {
                    vec3 face = in_ <= 0.0 || enter.y >= max(enter.x, enter.z) ? vec3(0.0, -1.0, 0.0) : enter.x >= enter.z ? vec3(-way.x, 0.0, 0.0) : vec3(0.0, 0.0, -way.z), light, top, low;
                    cloudLight(dir, sunDir, lightDir, sunlight, skyLight, bounce, light, top, low);
                    float tone_ = face.y < -0.5 ? 0.80 : abs(face.x) > 0.5 ? 0.84 : 0.93;                                                                  // 云薄，底面也透亮，明暗差得比低云少
                    float under = face.y < -0.5 && k.y > 0.5 ? 1.0 - 0.30 * smoothstep(-0.22, 0.0, f - flockNeed(k.y - 1.0)) : 1.0;                       // 底面挨着往下鼓的那一块的，暗一点
                    float block = 0.30 * saturate(flockSeen(base + ivec2(floor(k.xz + 0.5 + lightDir.xz * 2.0))) * 1.5) + 0.55 * saturate(f * 1.3) * (1.0 - k.y / (FLOCK_TIERS - 1.0));
                    float glow = min(0.24 * phaseMie(dot(dir, lightDir), 0.6) * 12.566, 1.3) * CLOUD_GLOW;
                    vec3 lit = light * ((0.10 + 1.05 * max(dot(face, lightDir), 0.0)) * exp(-block * 0.80) + (0.50 + glow) * tone_ * exp(-block * 0.42)) * (0.5 + 0.5 * under)
                        + (mix(low, top, 0.45 + 0.35 * face.y) * 2.05 + duskGlow(dir, sunDir) * 0.5) * tone_ * under;
                    return vec4(lit * CLOUD_BRIGHTNESS * DAY_LIGHT * HIGH_LIGHT, cover);
                }
            }
        }
        if (f > 0.0 && next.y < min(next.x, next.z)) { k.y += 1.0; next.y += pace.y; if (k.y >= FLOCK_TIERS) break; continue; }
        if (next.x < next.z) { k.x += way.x; next.x += pace.x; } else { k.z += way.z; next.z += pace.z; }
        f = flockSeen(base + ivec2(k.xz));
    }
    return vec4(0.0);
}
#endif
#endif

/** 高处的薄云有多亮。 */
vec3 thinLight(vec3 dir, vec3 sunDir, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
    if (SKY_BRIGHTNESS != 1.0 || NIGHT_SKY != 1.0) skyLight *= skyOnClouds(sunDir.y);
    vec3 c = lightColor * (0.17 + 0.8 * mix(0.08, phaseMie(dot(dir, lightDir), 0.6), 0.25 + 0.75 * CLOUD_GLOW)) + mix(vec3(luma(skyLight)), skyLight, 0.35) * 0.5 + duskGlow(dir, sunDir);
    return (CLOUD_TINT != 0.0 ? c * CLOUD_HUE : c) * HIGH_LIGHT;
}

/** 夜光云：天刚黑、天快亮的时候，高得还晒得到太阳的地方有一层发着蓝光的细纹。只在太阳落下去的那半边，离地平线不远。 */
vec3 nightShine(vec3 dir, vec3 sunDir) {
    float side = dot(normalize(dir.xz + 1e-4), normalize(sunDir.xz + 1e-4)), much = smoothstep(-0.07, -0.17, sunDir.y) * smoothstep(-0.64, -0.36, sunDir.y) * smoothstep(0.03, 0.13, dir.y) * smoothstep(0.62, 0.16, dir.y - 0.20 * side) * smoothstep(-0.60, 0.50, side);
    if (much <= 0.0) return vec3(0.0);
    vec2 p = dir.xz / (dir.y + 0.12);
    vec2 bend = textureLod(cloud_noise, vec3(p.x * 0.085, 0.37, p.y * 0.085) + blown(vec3(3.0, 5.0, 2.0)), 0.0).rg;               // 大处的浓淡，也拿来把波纹扭弯
    p += (bend.yx - 0.5) * 1.1;
    float wide = textureLod(underside, vec2(p.y, p.x) * 0.24 + blown(vec3(9.0, 0.0, 4.0) * GALE).xz, 0.0).g, fine = textureLod(underside, vec2(p.y * 0.90 + p.x * 0.42, p.x * 0.90 - p.y * 0.42) * 0.83 + blown(vec3(31.0, 0.0, 17.0) * GALE).xz, 0.0).g;
    float shine = smoothstep(0.30, 0.72, bend.r) * (0.10 + 0.55 * wide + 0.85 * fine * (0.30 + wide));
    return mix(vec3(0.10, 0.36, 1.00), vec3(0.46, 0.80, 1.00), saturate(shine)) * shine * much * 0.95 * NIGHT_SHINE;
}

/** 日晕：薄云里的冰晶把光折成一圈，离太阳 22 度，里圈锐利偏红，外圈柔和发白。 */
vec3 iceHalo(vec3 dir, vec3 lightDir, Weather w) {
    float a = degrees(acos(clamp(dot(dir, lightDir), -1.0, 1.0)));
    vec3 ring = smoothstep(vec3(19.0, 19.6, 20.2), vec3(22.4, 22.7, 23.0), vec3(a)) * exp(-max(vec3(a) - vec3(22.2, 22.5, 22.8), 0.0) * 0.30);
    return ring * w.veil * smoothstep(0.02, 0.2, dir.y) * HALO_STRENGTH;
}
