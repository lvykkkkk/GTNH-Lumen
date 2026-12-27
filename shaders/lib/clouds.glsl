// 云。低处的云是一层立体的积云，形状全部来自立体噪声：大团决定哪里鼓起来，小疙瘩雕边。荚状云和雷雨云一朵一朵单独画。
// 平面的噪声只能拿来调“这一片云多还是云少”，拿来做形状会从上到下拉出竖条纹
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif
#include "/lib/skyhue.glsl"
#include "/lib/times.glsl"
#include "/lib/wind.glsl"
uniform sampler3D cloud_noise;          // 红是大团，绿是小疙瘩，都是越大越实
#define CLOUD_NOISE_READY
uniform sampler2D underside;            // 厚云的底面，红是往下鼓的圆包，绿是一道道的波，都是越大越往下伸

// DAY_ 开头的来自选中的天空预设，和菜单里调的乘在一起
const float PUFF = CLOUD_SIZE * DAY_SIZE, THICK = CLOUD_THICKNESS * DAY_THICK;
const float CLOUD_LOW = CLOUD_HEIGHT + DAY_LOW, CLOUD_HIGH = CLOUD_LOW + THICK * 1.6;                // 最高的云山能到平常的一倍半高
float cloudTop(float kind) { return mix(0.26, 1.5, kind * kind * 0.55 + kind * 0.45); }              // 这种云的顶有多高：平铺的薄，云山高

// ---------- 风 ----------
/** 这张噪声到现在走了几圈。k 是一小时走几圈，取整数：frameTimeCounter 每小时归零一次，正好走完整圈，归零那一下才看不出来。 */
vec3 blown(vec3 k) { return fract(frameTimeCounter * (floor(k + 0.5) / 3600.0)); }
#ifdef BLOCK_CLOUDS
const float CHANGE = CLOUD_CHANGE * 0.40;                         // 方块云的格子是固定的，云在里面变形就是一块块地长、一块块地缩，太快了满眼都在动
#else
const float CHANGE = CLOUD_CHANGE;
#endif
const vec3 GALE = vec3(1.0, 0.0, 1.0) * CLOUD_SPEED, GROW = vec3(0.0, 1.0, 0.0) * CHANGE;                // 横着吹，和竖着翻（云自己鼓起来、散开）
const float SPAN = 760.0 * PUFF, CELL = SPAN / 48.0;                                                           // 大团的噪声一圈多大，云场（见下面）一格多大
// 方块云一块多宽、一共几层。标准是云场的一格一块；小的把一格分成两半，形状由显卡从相邻几格之间匀出来；大的两格并一块
const float BRICK_WIDE = CELL * (BRICK_SIZE == 0 ? 0.5 : BRICK_SIZE == 2 ? 2.0 : 1.0), TIERS = BRICK_SIZE == 0 ? 48.0 : BRICK_SIZE == 2 ? 12.0 : 24.0;
const float LOW_FAR = 28.6 * CLOUD_SPEED * SPAN;                                                                // 低处的云一小时走多少格
#if WIND_SHIFT > 0
/** 云整个被带走了多远。加上它，就是跟着云一起走的坐标。 */
vec2 carried() { return WIND_LOW * LOW_FAR; }
/** 一圈是 size 格的花纹，跟着云一起走，到现在走了几圈。 */
vec3 along(float size) { vec2 g = fract(WIND_LOW * (LOW_FAR / size)); return vec3(g.x, 0.0, g.y); }
/** 云现在每秒走几格，往负的方向。 */
vec2 cloudRun() { return DOWNWIND * (-WIND_PACE * LOW_FAR / 3600.0); }
#else
const vec2 RUN = 2.0 * floor(vec2(14.0, 3.0) * CLOUD_SPEED + 0.5);                                             // 云一小时走过几圈。取偶数，每小时归零的那一下才接得上
vec2 carried() { return RUN * SPAN * (frameTimeCounter / 3600.0); }
vec3 along(float size) { return blown(vec3(RUN.x, 0.0, RUN.y) * (SPAN / size)); }
vec2 cloudRun() { return RUN * SPAN / 3600.0; }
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
    return blend(w, Weather(0.70, 0.30, 0.3, 0.0, 0.4, 0.0, 0.0, 0.10, 0.0, -0.40, -8.0, 0.2, 0.0, 0.0, 0.0, 0.30), r.dry);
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
/** 人比云底高的话，云会挡在地面前面，盖住地面的那些也要算。 */
bool aboveClouds(Weather w) { return eyeHigh(w) > CLOUD_LOW - 2.0; }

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
vec2 turnSpot = vec2(0.0);                    // 云从哪里裂开、最后在哪里合上，离人多远。画之前填好，没填就是头顶
/** 那个地方就在太阳（夜里是月亮）前面，太阳很低时不能跑得太远。 */
vec2 spotOf(vec3 light) {
    vec2 v = light.xz / max(light.y, 0.25) * max(CLOUD_LOW + 40.0 - cameraPosition.y, 60.0);
    return v * min(1.0, 700.0 / max(length(v), 1.0));
}
/** 正在变天吗，0 是没有，变到一半时是 1。 */
float turning(Weather w) { float f = mod(w.front, 2.0); return saturate(6.0 * f * (1.0 - f)); }
/** 雨云盖到这个地方没有，0 到 1。
    追着太阳开合：放晴时云从太阳那里化开一个口子，越开越大，一直退到天边；要下雨时从天边合拢，最后把太阳吞掉。
    风推过来：像一道锋面，从上风头推过来，走的时候也是上风头先放晴。 */
float frontAt(vec2 xz, Weather w, float uneven) {
#if CLOUD_TURN == 0
    float r = distance(xz, cameraPosition.xz + turnSpot), g = min(r / (r + 320.0) * 1.14, 1.0), f_ = mod(w.front, 2.0);
    return smoothstep(0.0, 1.0, f_ * 11.4 - 10.4 + 6.4 * g + ((uneven - 0.5) * 2.6 + (textureLod(cloud_noise, vec3(xz.x, 110.0, xz.y) / 820.0 + along(820.0), 0.0).r - 0.5) * 2.6) * saturate(8.0 * f_ * (1.0 - f_)));          // 破口一开始就有，看上去是匀着张开的：近处走得慢，远处走得快
#endif
    float f = mod(w.front, 2.0), side = w.front >= 2.0 && w.front < 4.0 ? -1.0 : 1.0, sweep = w.front >= 4.0 ? 0.25 : 0.80;
    return smoothstep(0.0, 1.0, f * (1.0 + 2.0 * sweep) - sweep - side * sweep * clamp(dot(xz - cameraPosition.xz, DOWNWIND) / 1300.0, -1.0, 1.0) + (uneven - 0.5) * 2.4 * f * (1.0 - f));
}
/** 变天时整片天一起动，不分原来的云和雨云：要下雨，原来的云往太阳那边聚，后面的压过来；放晴，都往外退。风推过来的，就都顺着风走。
    over 是雨云盖到这里没有。返回这里的云离它本来的位置挪了多远，变完天正好是 0。 */
vec2 flowAt(vec2 xz, Weather w, float over) {
    float f = mod(w.front, 2.0);
    if (f <= 0.0) return vec2(0.0);
#if CLOUD_TURN == 0
    vec2 out_ = xz - cameraPosition.xz - turnSpot;
    return out_ / max(length(out_), 260.0) * mix(-95.0 * f, 190.0 * (1.0 - f), over);
#else
    return DOWNWIND * (w.front >= 2.0 && w.front < 4.0 ? 1.0 : -1.0) * mix(-150.0 * f, 260.0 * (1.0 - f), over);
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
/** 云底比平常高多少格。只有厚云、雨云的底面才起伏：圆包跟着风走；波浪是两层花纹错开着走，叠出来的样子一直在变。 */
float cloudLift(vec2 xz, Weather w) {
#ifdef BLOCK_CLOUDS
    return 0.0;                                      // 方块云的底是平的
#endif
    if (max(max(w.bags, w.waves), w.scud) <= 0.01) return 0.0;
    float up = 0.0;
    vec2 map = cloudMap(xz), bend = (map.rg - 0.5) * 0.30;                                           // 花纹弯一弯，不然一排排直着伸到天边，像扇子骨
    if (w.bags > 0.01) up += w.bags * 27.0 * (0.45 + 0.55 * smoothstep(0.10, 0.60, map.g)) * (1.0 - textureLod(underside, xz / 1520.0 + along(1520.0).xz, 0.0).r);
    if (w.waves > 0.01) up += w.waves * 40.0 * (1.0 - 0.62 * textureLod(underside, xz / 1250.0 + bend + windborne(WIND_LOW, 15.3 * CLOUD_SPEED), 0.0).g - 0.38 * textureLod(underside, (xz.yx * vec2(0.4, 1.0) + xz * vec2(1.0, 0.25)) / 1150.0 - bend.yx + windborne(WIND_LOW, mat2(1.0, 1.0, 0.4, 0.25) * (9.5 * CLOUD_SPEED)), 0.0).g);
    if (w.scud > 0.01) {                                                          // 大雨的云底：一条条云堤，边上撕开，低的地方更黑。整片跟着风走，但是排成的方向不变：跟着风转的话，离世界中心远的地方会整片横扫过去
        const vec2 ROW = vec2(-0.978, -0.210), GAP = vec2(0.210, -0.978);
        vec2 q = vec2(dot(xz, ROW) / 1050.0, dot(xz, GAP) / 430.0) + windborne(WIND_LOW, mat2(ROW.x / 1050.0, GAP.x / 430.0, ROW.y / 1050.0, GAP.y / 430.0) * LOW_FAR);
        vec2 rag = textureLod(cloud_noise, vec3(q.x, 0.61, q.y) + blown(14.0 * GROW), 0.0).rg;
        up += w.scud * 26.0 * (1.0 - smoothstep(0.34, 0.72, rag.r + (rag.g - 0.5) * 0.22));
    }
    return min(up, 0.50 * THICK * cloudTop(cloudKind(map, w)));                   // 云调得很薄的时候，底面别把云顶穿了
}

/** 厚云底面上更细的皱纹，加在 cloudLift 上，只给头顶上的。大的起伏图一个点有两格多宽，抬头看时就是二十来个像素，光靠它，头顶像一块绷着的布。 */
float cloudWrinkles(vec2 xz, Weather w) {
    vec2 a = 1.0 - textureLod(underside, xz / 231.0 + along(231.0).xz, 0.0).rg, b = 1.0 - textureLod(underside, xz.yx / 83.0 + windborne(WIND_LOW, mat2(0.0, 1.0, 1.0, 0.0) * (0.8 * LOW_FAR / 83.0)), 0.0).rg;
    return w.waves * (a.g * 6.0 + b.g * 2.2) + w.bags * (a.r * 3.0 + b.g * 1.8) + w.scud * (a.g * 4.0 + b.g * 2.0);
}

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
    xz = (floor((xz + carried()) / BRICK_WIDE) + 0.5) * BRICK_WIDE - carried();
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

float cloudCrease = 0.45;                    // 上一次雕的那一点在鼓包之间的褶皱里（接近 1）还是在鼓包尖上（接近 0）
/** 把一团光滑的云雕出细节。照着真的云来：身上是一个个鼓包，边上被扯成一丝一丝，还不停掉下碎片。
    鼓包从里往外、往上长：把“离云边多深”加进取样的位置，同一个鼓包就会从深处慢慢挪到边上，像菜花那样一直往外翻。
    up 是在这朵云里多高，0 到 1；rough 是要雕多碎；close 是离得有多近，近处的多雕一层更细的。 */
vec2 cloudSwirl = vec2(0.0);
bool cloudNext = false;                      // 这一步紧挨着上一步：位置怎么搅，照用上一步查到的，那张花纹很大，隔几格看不出差别
float carveCloud(float d, vec3 p, float up, float rough, float close) {
    float grow = d * 1.6 * min(CHANGE, 1.0);
    if (!cloudNext) cloudSwirl = textureLod(cloud_noise, p / 208.0 + along(208.0) - blown(35.0 * GROW), 0.0).rg - 0.5;           // 先把位置搅一搅，边才是扯开的，不是一粒粒的
    vec2 swirl = cloudSwirl;
    p += vec3(swirl.x, 0.4 * swirl.y, swirl.y) * mix(24.0, 8.0, smoothstep(0.0, 0.16, up));                  // 搅得太厉害，鼓包会被拉成一道道笔触
    d += swirl.y * 0.55 * smoothstep(0.05, 0.35, up) * rough;                                             // 中等大小的鼓包，云山靠它才不像柱子
    // 三种大小的鼓包。每一种凸出来的高度都和它自己的宽度差不多，才是一团团的；凸得比宽度多几倍，就拉成一根根的毛了。
    // 云的外面有一层会被雕空，一多半的步子都花在那里：雕到一半就知道剩不下的，后面更细的不用查了
    float much = CLOUD_DETAIL * DAY_DETAIL * rough * saturate(1.10 - d * 1.35), turn = smoothstep(0.0, 0.16, up);
    if (d <= 0.034 * much) return 0.0;
    vec3 lump = vec3(textureLod(cloud_noise, p / 84.0 - vec3(0.0, grow, 0.0) + along(84.0) - blown(116.0 * GROW), 0.0).g, 0.5, 0.5);
    if (d <= (0.034 + 0.250 * mix(lump.x, 0.92 - lump.x, turn)) * much) return 0.0;
#if CLOUD_STEPS >= 16
    lump.y = textureLod(cloud_noise, p.zxy / 30.0 - vec3(0.0, 0.0, grow * 2.2) + along(30.0).zxy - blown(vec3(0.0, 0.0, 378.0) * CHANGE), 0.0).g;
    if (close > 0.01) lump.z = mix(0.5, textureLod(cloud_noise, p.yzx / 11.0 + along(11.0).yzx - blown(vec3(420.0, 0.0, 0.0) * CHANGE), 0.0).g, close);
#endif
    lump = mix(lump, 0.92 - lump, turn);                          // 底下扯成丝，上面鼓成包
    cloudCrease = mix(0.45, dot(lump, vec3(0.42, 0.36, 0.22)), rough);
    return d - (0.030 + dot(lump, vec3(0.250, 0.115, 0.050))) * much;
}

float cloudBulk = 0.0;                       // 上一次查的那一点，没雕细节以前有多实。小于等于 0 就是在云外面
/** 这一点的云有多浓。soft 大的云（圆包、波浪、下雪的）身上是光滑的。 */
float cloudDensity(vec3 p, float lift, Weather w, float soft, bool fine, float close) {
    float h = (p.y - CLOUD_LOW - lift) / THICK;
    cloudBulk = 0.0;
    if (h < 0.0 || h > TALL) return 0.0;
    vec4 f = cloudField(p.xz, h, w);
    float d = cloudShape(f, h, lift);
    cloudBulk = d;
    if (d <= 0.0) return 0.0;
    float up = saturate(h / cloudTop(f.y)), faint = mix(smoothstep(0.0, 0.08, d), 1.0, soft);             // 刚冒头的、快散完的都是淡淡的一小团，不会一下子蹦出来
    if (fine) d = carveCloud(d, vec3(p.x - f.z, p.y, p.z - f.w), up, 1.0 - 0.62 * soft, close);
    d = saturate(d * (fine ? mix(mix(20.0, 48.0, up), mix(9.0, 28.0, up), soft) : mix(3.6, 9.0, up)));                      // 边缘收得多紧。松了从底下看像没对上焦；只用来看挡了多少光的，要慢慢变，不然云底有一道笔直的明暗分界
    return (fine ? d * d * (1.7 - 0.7 * d) : d) * faint;                         // 边上淡淡的一层，往里才实
}

// ---------- 又大又少的：荚状云、雷雨云 ----------
// 它们一朵一朵隔得很远，用格子来放，一格最多一朵，视线穿过哪几格就看哪几格
const float LENS_CELL = 1500.0, STORM_CELL = 2600.0, STORM_TALL = 430.0;
float pick(vec2 c, int k) { ivec2 i = ivec2(c) & 1023; return chance(i.x * 1024 + i.y, k + 20); }

/** 荚状云：一片光滑的透镜，上面鼓、下面微微往下凸，有的两片叠着。它不跟着风走：风从里面穿过去，迎风的一头一直在长，背风的一头一直被吹散。
    q 是离这朵云中间多远，c 是哪一格。返回有多实、在里面多高、要雕多碎。 */
float lensPiece(vec3 q, float R, float turn, float steps) {
    float along = dot(q.xz, DOWNWIND) / R, side = dot(q.xz, CROSSWIND) / (R * 1.45), y = (q.y - R * 0.05 * along) / R;                             // 顺风的一头翘起来一点
    side += 0.16 * sin(along * 2.6 + turn);                                                                  // 弯一点，不是正圆
    float flat_ = along * along * (along < 0.0 ? 1.20 : 0.80) + side * side;
    return 1.0 - flat_ - (y > 0.0 ? pow(y / 0.36, 1.5) : sqr(y / (0.15 + 0.034 * steps * cos(sqrt(flat_) * 17.0))));             // 底下一圈一圈的台阶
}
vec3 lensBody(vec3 q, vec2 c) {
    float R = mix(210.0, 370.0, pick(c, 2)), turn = pick(c, 4) * 6.28, d = lensPiece(q, R, turn, 1.0);
    if (pick(c, 3) > 0.45) d = max(d, lensPiece(q - vec3(0.0, R * 0.30, 0.0) + vec3(DOWNWIND.x, 0.0, DOWNWIND.y) * R * 0.18, R * 0.70, turn + 1.0, 0.0));
    return vec3(d * 0.62, saturate(0.35 + q.y / R), 0.10 + 0.90 * smoothstep(0.05, 0.95, dot(q.xz, DOWNWIND) / R + 0.5 * q.y / R));
}
/** 雷雨云：一根粗壮的云柱，长到顶上撞到“天花板”，往四周摊平，顺风的一边摊得更远。 */
vec3 stormBody(vec3 q, vec2 c) {
    float h = q.y / STORM_TALL;
    if (h < 0.0 || h > 1.12) return vec3(-1.0, 0.0, 1.0);
    float trunk = mix(190.0, 270.0, pick(c, 2)), flare = smoothstep(0.44, 0.84, h);
    vec3 at = (q + vec3(c.x, 0.0, c.y) * 977.0) / 640.0;                                                    // 身上的鼓包一直在往上翻
    q.xz -= DOWNWIND * (60.0 * h + 170.0 * flare);
    float along = dot(q.xz, DOWNWIND), r = length(vec2(along * (along > 0.0 ? 0.74 : 1.15), dot(q.xz, CROSSWIND))), wide = trunk * (1.08 - 0.32 * h) + (trunk * 1.9 + 90.0) * flare * flare;
    float n = textureLod(cloud_noise, at - blown(26.0 * min(GROW, vec3(1.0))), 0.0).r, top = 0.93 + 0.12 * exp(-r * r / (trunk * trunk * 0.7)) + (n - 0.5) * 0.10;
    float d = (wide - r) / mix(150.0, 230.0, flare) + (n - 0.5) * mix(1.7, 0.9, flare) + (textureLod(cloud_noise, at.zyx * 2.7 + 0.31 - blown(70.0 * min(GROW, vec3(1.0))), 0.0).g - 0.55) * mix(0.75, 0.25, flare);
    return vec3(min(d, (top - h) * 7.0) * 0.55, smoothstep(0.0, 0.25, h), mix(1.0, 0.55, smoothstep(0.75, 0.95, h)));
}
/** 雷雨云和低处的云一起走；荚状云不动。 */
#if WIND_SHIFT > 0
vec2 giantDrift(bool storm) { return storm ? carried() : vec2(0.0); }
vec2 giantId(vec2 c, bool storm) { return c; }
#else
// 一小时正好走整数格，走完一圈又是同样的几朵
const vec2 STORM_RUN = floor(vec2(8.0, 2.0) * CLOUD_SPEED + 0.5), STORM_LOOP = CLOUD_SPEED > 0.0 && CLOUD_SPEED < 1.0 ? STORM_RUN : vec2(8.0, 2.0);
vec2 giantDrift(bool storm) { return storm ? frameTimeCounter / 3600.0 * STORM_RUN * STORM_CELL : vec2(0.0); }
vec2 giantId(vec2 c, bool storm) { return storm ? mod(c, STORM_LOOP) : c; }
#endif
/** 这一格里的云在哪，最后一个数是长出来多少：0 没有，1 长全了。 */
vec4 giantAt(vec2 c, bool storm, float amount) {
    vec2 id = giantId(c, storm), mid = (c + 0.5 + (vec2(pick(id, 5), pick(id, 6)) - 0.5) * (storm ? 0.22 : 0.30)) * (storm ? STORM_CELL : LENS_CELL);
    return vec4(mid.x, storm ? CLOUD_LOW - 6.0 : CLOUD_LOW + 62.0 + 70.0 * pick(id, 7), mid.y, saturate((amount * (storm ? 0.70 : 0.80) - pick(id, 1)) * 10.0));
}
vec3 giantBody(vec3 q, vec2 id, bool storm, float grown) {
    vec3 b = storm ? stormBody(q, id) : lensBody(q, id);
    b.x -= (1.0 - grown) * (storm ? 1.7 : 0.65);                                                          // 没长全的，只剩中间一点
    return b;
}
/** p 是跟着云走的位置，drift 是它比世界里多走了多少。 */
float giantDensity(vec3 p, vec4 g, vec2 id, vec2 drift, bool storm, bool fine) {
    vec3 b = giantBody(p - g.xyz, id, storm, g.w);
    if (b.x <= 0.0) return 0.0;
    if (fine) b.x = carveCloud(b.x, p - vec3(drift.x, 0.0, drift.y), b.y, b.z, 0.0);
    float d = saturate(b.x * (storm ? fine ? 14.0 : 3.0 : 9.0));
    return fine ? d * d * (1.7 - 0.7 * d) : d;
}

// ---------- 照亮 ----------
const vec3 CLOUD_HUE = mix(vec3(1.0), CLOUD_TINT > 0.0 ? vec3(1.16, 1.00, 0.64) : vec3(0.74, 0.98, 1.32), abs(CLOUD_TINT));             // 菜单里调的冷暖
/** 照在云上的阳光，和云顶、云底四周的光。 */
void cloudLight(vec3 dir, vec3 sunDir, vec3 lightDir, vec3 sunlight, vec3 skyLight, vec3 bounce, out vec3 light, out vec3 top, out vec3 low) {
    if (SKY_BRIGHTNESS != 1.0 || NIGHT_SKY != 1.0) { float g = skyOnClouds(sunDir.y); skyLight *= g; bounce *= g; }
    // 太阳贴着地平线的那一阵，光从下面照上来，云底发红
    vec3 dusk = DUSK_CLOUD * CLOUD_DUSK * 0.30 * smoothstep(-0.17, -0.03, sunDir.y) * smoothstep(0.14, 0.0, sunDir.y) * (0.30 + 0.70 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * (1.0 - shaded(weatherNow().front)) * DUSK;
    light = mix(sunlight, vec3(luma(sunlight)), 0.60 * smoothstep(0.1, 0.45, lightDir.y)) * mix(0.58, 0.46, smoothstep(0.15, 0.6, lightDir.y));            // 太阳高的时候压一点，不然晒到的一面全是死白，看不出层次
    float late = smoothstep(0.04, -0.12, sunDir.y);
    light *= 1.0 - 0.34 * late;                                                                               // 月光照着的那面别白得发亮
    vec3 night = mix(vec3(1.0), vec3(1.42, 1.80, 2.22), late);                  // 夜里天是蓝的，云底映着它。不然云底比天还黑，像一团黑烟
    top = skyLight * vec3(0.17, 0.20, 0.25) * night + dusk * 0.45;
    low = (skyLight * vec3(0.07, 0.08, 0.105) + bounce * 0.07) * night * night + dusk;
    if (CLOUD_DUSK < 1.0) light = mix(light, vec3(luma(light)), (1.0 - CLOUD_DUSK) * 0.90 * smoothstep(0.45, 0.12, sunDir.y) * smoothstep(-0.08, 0.0, sunDir.y));          // 不想让云变红的，低低的阳光照在云上也是白的
    if (CLOUD_TINT != 0.0) { light *= CLOUD_HUE; top *= CLOUD_HUE; low *= CLOUD_HUE; }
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

/** 视线上又大又少的云，最远看到 limit。返回颜色和还能透过来多少光。 */
vec4 giantMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise, bool storm, float amount) {
    float cell = storm ? STORM_CELL : LENS_CELL, tall = storm ? STORM_TALL * 1.10 : 235.0, wide = storm ? 900.0 : 560.0;
    vec2 drift = giantDrift(storm), way = vec2(dir.x < 0.0 ? -1.0 : 1.0, dir.z < 0.0 ? -1.0 : 1.0), from = (eye.xz + drift) / cell, c = floor(from), pace = cell / max(abs(dir.xz), vec2(1e-5)), next = (way * (c - from) + max(way, 0.0)) * pace;                                 // 走多远碰到下一格
    vec3 sum = vec3(0.0), phase = cloudPhase(dot(dir, lightDir)), start = eye + vec3(drift.x, 0.0, drift.y);
    vec3 far = storm ? vec3(18.0, 62.0, 170.0) : vec3(8.0, 22.0, 48.0), much = storm ? vec3(13.0, 30.0, 52.0) : vec3(10.0, 20.0, 26.0);
    float through = 1.0, enter = 0.0;
    int coarse = storm ? 16 : 10;
    for (int i = 0; i < 7 && enter < 4600.0 && through > 0.03; i++) {
        vec2 here = c;
        enter = min(next.x, next.y);
        if (next.x < next.y) { c.x += way.x; next.x += pace.x; } else { c.y += way.y; next.y += pace.y; }
        vec4 g = giantAt(here, storm, amount);
        if (g.w <= 0.0) continue;
        // 视线在这朵云的圆柱外壳里的那一段
        vec2 q = start.xz - g.xz, id = giantId(here, storm);
        float a = max(dot(dir.xz, dir.xz), 1e-6), b = dot(q, dir.xz), w = b * b - a * (dot(q, q) - wide * wide);
        if (w <= 0.0) continue;
        float y0 = (g.y - 66.0 - eye.y) / dir.y, y1 = (g.y + tall - eye.y) / dir.y, t0 = max(max((-b - sqrt(w)) / a, min(y0, y1)), 0.0), t1 = min(min((-b + sqrt(w)) / a, max(y0, y1)), limit);
        if (t1 <= t0) continue;
        // 先大步找，碰到了退回去改成小步
        float big = (t1 - t0) / float(coarse), little = min(big, storm ? 15.0 : 9.0), t = t0 + noise * big, clear = 1.0, miss = 0.0;
        bool found = false;
        vec3 lit = vec3(0.0);
        for (int j = 0; j < coarse + CLOUD_STEPS * 2 && t < t1; j++) {
            vec3 p = start + dir * t;
            float d = giantDensity(p, g, id, drift, storm, found);
            if (!found) {
                if (d > 0.0) { found = true; t = max(t - big + noise * little, t0); miss = 0.0; } else t += big;
                continue;
            }
            t += little;
            if (d <= 0.0) { miss += little; if (miss > big * 1.3) found = false; continue; }
            miss = 0.0;
            float block = d * 3.0 + giantDensity(p + lightDir * far.x, g, id, drift, storm, storm && CLOUD_STEPS >= 16) * much.x + giantDensity(p + lightDir * far.y, g, id, drift, storm, false) * much.y + giantDensity(p + lightDir * far.z, g, id, drift, storm, false) * much.z;
            float pass = exp(-d * little * CLOUD_STOPS);
            // 荚状云身上有顺着风的条纹，云停着，条纹一直在往下风头流。从这朵云的正中间量起，风转向的时候条纹只在原地慢慢转
            vec2 off = p.xz - g.xz;
            float grain = storm ? 1.0 : 0.70 + 0.62 * textureLod(cloud_noise, vec3(dot(off, DOWNWIND) * 0.0009 + pick(id, 8), p.y * 0.0040, dot(off, CROSSWIND) * 0.0062) - blown(vec3(19.0, 0.0, 0.0) * GALE), 0.0).r;
            lit += grain * cloudLit(d, block, saturate(storm ? 0.06 + (p.y - g.y) / tall : 0.42 + (p.y - g.y) * 0.0062), phase, light, ambientTop, ambientLow) * clear * (1.0 - pass);
            clear *= pass;
            if (clear < 0.03) { clear = 0.0; break; }
        }
        float fade = exp(-sqr(t0 / 3800.0));
        sum += lit * fade * through;
        through *= mix(1.0, clear, fade);
    }
    return vec4(sum, through);
}
/** 荚状云和雷雨云一起。much 是各有多少。 */
vec4 giants(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise, vec2 much) {
    vec4 sum = vec4(0.0, 0.0, 0.0, 1.0);
    if (much.x > 0.01) sum = giantMarch(eye, dir, limit, lightDir, light, ambientTop, ambientLow, noise, false, much.x);
    if (much.y > 0.01 && sum.a > 0.0) { vec4 g = giantMarch(eye, dir, limit, lightDir, light, ambientTop, ambientLow, noise, true, much.y); sum = vec4(sum.rgb + g.rgb * sum.a, sum.a * g.a); }
    return vec4(sum.rgb * CLOUD_BRIGHTNESS * DAY_LIGHT, sum.a);
}

/** 云在地上的影子，0 是完全挡住。 */
float cloudShadow(vec3 worldPos, vec3 lightDir) {
#ifdef CLOUD_SHADOWS
    Weather w = weatherNow();
    worldPos.y += w.drop;
    if (lightDir.y < 0.06 || worldPos.y > CLOUD_LOW + 0.14 * THICK) return 1.0;
    vec3 up = lightDir / lightDir.y, at = worldPos + up * (CLOUD_LOW + 0.14 * THICK - worldPos.y);
    float dark = smoothstep(-0.02, 0.16, cloudShape(cloudField(at.xz, 0.14, w), 0.14, cloudLift(at.xz, w)));
    if (w.lens > 0.01) {
        vec3 p = worldPos + up * (CLOUD_LOW + 105.0 - worldPos.y);
        vec2 c = floor(p.xz / LENS_CELL);
        vec4 g = giantAt(c, false, w.lens);
        if (g.w > 0.0) dark = max(dark, smoothstep(0.0, 0.25, giantBody(vec3(p.x - g.x, 12.0, p.z - g.z), c, false, g.w).x));
    }
    if (w.storm > 0.01) for (int i = 0; i < 2; i++) {                                                    // 云柱一层，摊开的顶一层
        vec3 p = worldPos + up * (CLOUD_LOW + (i == 0 ? 40.0 : STORM_TALL * 0.86) - worldPos.y);
        p.xz += giantDrift(true);
        vec2 c = floor(p.xz / STORM_CELL);
        vec4 g = giantAt(c, true, w.storm);
        if (g.w > 0.0) dark = max(dark, smoothstep(0.0, 0.25, giantBody(p - g.xyz, giantId(c, true), true, g.w).x));
    }
    return 1.0 - min(mix(0.72, 0.96, overcast(w)) * CLOUD_SHADOW_DARK, 0.97) * dark * smoothstep(0.06, 0.2, lightDir.y);
#else
    return 1.0;
#endif
}

#ifdef BLOCK_CLOUDS
// ---------- 像素风格的云：一块块方块堆起来的 ----------
// 整片跟着风走；哪一格有、哪一格没有，和真实风格的云是同一份，所以一样会长大、散开
const float PUFFED = 0.62, BRICK = THICK * TALL * PUFFED / TIERS;              // 一块是扁的，像原版的云：堆得太高、太方的话，天上是一坨一坨的
// 每一格有没有方块、多大、多实，由 bricks.csh 每帧算好一部分，存进立体图 brick_at，画的时候只查一次。以前是每个像素一路走一路现算，一个像素要查上百次噪声。
// 图是首尾相接的：格子的编号除以边长取余数，就是它在图里的位置，云飘走了、人走开了都不用搬
#if CLOUD_RANGE == 0
const int WALL = BRICK_SIZE == 0 ? 320 : BRICK_SIZE == 2 ? 80 : 160;
#elif CLOUD_RANGE == 2
const int WALL = BRICK_SIZE == 0 ? 1280 : BRICK_SIZE == 2 ? 320 : 640;
#else
const int WALL = BRICK_SIZE == 0 ? 704 : BRICK_SIZE == 2 ? 176 : 352;                                          // 横着有多少格。shaders.properties 里照这个建图
#endif
const int STOREYS = int(TIERS), PILE = STOREYS / 6;                                                             // 竖着有多少层；四格见方、PILE 层高的一堆算一个大格，大格空着的话一步跨过去。图的最上面多两层：第一层记这一列的底抬高了几层，第二层记这一片从下到上六个大格里各有没有方块，一位一个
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
    float low = TIERS / 24.0 * 2.4 * smoothstep(0.34, 0.76, textureLod(cloud_noise, vec3(c.x, 0.0, c.y) * (BRICK_WIDE / (CELL * 12.0)) + vec3(0.0, 0.17, 0.0) + blown(14.0 * GROW), 0.0).g);           // 平时底面也有高有低，不是刀切的一片
    if (ceiling_ < 0.01) return low;
    float n = textureLod(cloud_noise, vec3(c.x, 0.0, c.y) * (BRICK_WIDE / (CELL * 48.0)) + vec3(0.0, 0.41, 0.0) + blown(9.0 * GROW), 0.0).g;
    return low + ceiling_ * TIERS / 24.0 * (2.6 * smoothstep(0.30, 0.74, n) + 0.24 * hash12(mod(c, 48.0)));                // 都是 48 格一轮：每小时归零的那一下，格子的编号正好跳过整数轮，看不出来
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
float popping = 0.0;
/** 查一格。返回的数：0 是空的，到 0.5 是从小长到占满一格，再往上是有多实。 */
float brick(ivec3 k) { return uint(k.y) >= uint(STOREYS) ? 0.0 : texelFetch(brick_at, ivec3(around(k.x, WALL), k.y, around(k.z, WALL)), 0).r; }
float sized(float v) { return min(v * 2.0, 1.0); }
/** 有多实，和 bulk 一样的数。 */
float solid(vec3 at) { float v = brick(ivec3(floor(at))); return v <= 0.0 ? 0.0 : v < 0.5 ? 0.04 + 0.15 * v : mix(0.115, 0.250, v * 2.0 - 1.0); }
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
    if (t1 <= 0.0 || t0 >= min(2600.0 * SPREAD, t1)) return vec4(0.0, 0.0, 0.0, 1.0);
    vec3 grid = vec3(BRICK_WIDE, BRICK, BRICK_WIDE), way = vec3(dir.x < 0.0 ? -1.0 : 1.0, dir.y < 0.0 ? -1.0 : 1.0, dir.z < 0.0 ? -1.0 : 1.0), slope = way * max(abs(dir), vec3(1e-5)) / grid;
    vec3 from = (eye + dir * (t0 + 0.02) + vec3(carried().x, -CLOUD_LOW, carried().y)) / grid, k = floor(from), pace = 1.0 / abs(slope), next = (way * (k - from) + way * 0.5 + 0.5) * pace;            // next 是往三个方向各走多远碰到下一格
    vec3 sum = vec3(0.0), came = vec3(0.0, -way.y, 0.0);                              // came 是从哪一面走进这一格的
    float through = 1.0, first = -1.0, gone = 0.0;
    const vec3 HEAP = vec3(4.0, float(PILE), 4.0);
    const int MOST = WALL / 2 + 64;                                                                  // 走到图的边上为止，斜着走步数最多；平常一二十步就结束了
    for (int i = 0; i < MOST; i++) {
        ivec3 h = ivec3(k), c = ivec3(around(h.x, WALL), h.y, around(h.z, WALL));
        uint filled = uint(texelFetch(brick_at, ivec3(c.x, STOREYS + 1, c.z), 0).r * 255.0 + 0.5);
        if (uint(h.y) >= uint(STOREYS) || (filled >> (h.y / PILE) & 1u) == 0u) {                 // 这一大格是空的，直接走到它的对面。整根柱子都空的，上下也不用管
            vec3 heap = floor(k / HEAP), edge = (heap + way * 0.5 + 0.5) * HEAP, far_ = (edge - from) / slope;
            if (filled == 0u) far_.y = 1e9;
            gone = min(far_.x, min(far_.y, far_.z));
            if (t0 + gone > t1) break;
            vec3 out_ = step(far_, min(far_.yzx, far_.zxy)), spot = from + slope * gone;
            k = mix(clamp(floor(spot), vec3(heap.x * HEAP.x, filled == 0u ? -1.0 : heap.y * HEAP.y, heap.z * HEAP.z), vec3(heap.x * HEAP.x + 3.0, filled == 0u ? TIERS : heap.y * HEAP.y + HEAP.y - 1.0, heap.z * HEAP.z + 3.0)), edge + way * 0.5 - 0.5, out_);
            next = (way * (k - from) + way * 0.5 + 0.5) * pace;
            came = dot(out_, vec3(1.0)) > 1.5 ? vec3(0.0, -way.y, 0.0) : -way * out_;
            continue;
        }
        float v = texelFetch(brick_at, c, 0).r;
        if (v > 0.0) {
            float size = sized(v), lift = k.y < 0.45 * TIERS ? saturate(texelFetch(brick_at, ivec3(c.x, STOREYS, c.z), 0).r * 0.5 * TIERS - k.y) : 0.0, in_ = gone, out_ = 1e9;
            vec3 face = came;
            if (size < 1.0 || lift > 0.0) {
                // 没长满的：这一格里放一个按 size 缩小的方块，左右居中、贴着底，像站在下面那一块上，云底始终是平的。看视线碰不碰得到它
                float half_ = 0.5 * size + 0.002;                                                  // 多出一丝丝，挨着的两块之间才不会漏出针眼
                vec3 lo = vec3(k.x + 0.5 - half_, k.y + lift - 0.002, k.z + 0.5 - half_), hi = vec3(k.x + 0.5 + half_, k.y + max(size, lift + 0.05) + 0.002, k.z + 0.5 + half_);
                vec3 a = (lo - from) / slope, b = (hi - from) / slope, enter = min(a, b), leave = max(a, b);
                in_ = max(enter.x, max(enter.y, enter.z)); out_ = min(leave.x, min(leave.y, leave.z));
                face = in_ <= 0.0 || enter.y >= max(enter.x, enter.z) ? vec3(0.0, -way.y, 0.0) : enter.x >= enter.z ? vec3(-way.x, 0.0, 0.0) : vec3(0.0, 0.0, -way.z);           // 一开始就在里面的，是从云底、云顶进来的
            }
            if (in_ < out_ && out_ > 0.0 && t0 + in_ < t1) {
                float t = t0 + max(in_, 0.0), d = smoothstep(2.0, 16.0, t) * smoothstep(1.0, 0.9, t / reach);                 // 贴着脸的让开，不然飞进去满屏是白的；图的边上慢慢淡掉
                // 每个朝向一个底色，和游戏里方块的画法一样：顶上最亮，两对侧面一深一浅，底下最暗。没有太阳的夜里，全靠它看得出一块一块
                float tone_ = face.y > 0.5 ? 1.0 : face.y < -0.5 ? 0.46 : abs(face.x) > 0.5 ? 0.66 : 0.84;
                // 凹角、贴着墙根和被上面压住的地方暗下去：看这个面前方最近的几格。正前方也有一块的，是两块之间的窄缝，更暗
                vec3 at = from + slope * max(in_, 0.0) - k - 0.5, u = abs(face.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), w = abs(face.z) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0), front = k + face;
                float p = dot(at, u) * 2.0, q = dot(at, w) * 2.0, pp = p * p, qq = q * q;
                u *= p < 0.0 ? -1.0 : 1.0; w *= q < 0.0 ? -1.0 : 1.0;
                float ao = (1.0 - 0.44 * max(max(sized(brick(ivec3(front + u))) * pp, sized(brick(ivec3(front + w))) * qq), sized(brick(ivec3(front + u + w))) * pp * qq)) * (1.0 - 0.70 * sized(brick(ivec3(front))));
                // 朝太阳那边还隔着多厚的云。看的是有多实，不是有没有，所以整朵云从向阳的一头到背阳的一头慢慢暗下去，才有体积
                vec3 o = k + 0.5 + face * 0.55, to = lightDir / grid * BRICK_WIDE;
                float block = saturate(solid(o + to * 1.1) * 7.0) + 0.9 * saturate(solid(o + to * 2.7) * 5.0) + 0.8 * saturate(solid(o + to * 5.2) * 4.0);
                float straight = max(dot(face, lightDir), 0.0), tall = saturate((k.y + 0.5) / TIERS * TALL / (0.75 * peak)), glow = min(0.24 * phaseMie(dot(dir, lightDir), 0.6) * 12.566, 1.3) * CLOUD_GLOW;
                vec3 lit = light * ((0.14 + 1.18 * straight) * exp(-block * 0.80) + (0.26 + glow * exp(-block * 0.4)) * tone_ * exp(-block * 0.30)) * (0.35 + 0.65 * ao)
                    + mix(ambientLow, ambientTop, 0.15 + 0.35 * (face.y * 0.5 + 0.5) + 0.50 * tall) * tone_ * ao * 2.05;
                if (first < 0.0) first = t;
                sum += lit * through * d;
                through *= 1.0 - d;
                if (through < 0.03) { through = 0.0; break; }
            }
        }
        vec3 near_ = step(next, min(next.yzx, next.zxy));
        gone = min(next.x, min(next.y, next.z));
        if (t0 + gone > t1) break;
        k += way * near_;
        next += pace * near_;
        came = dot(near_, vec3(1.0)) > 1.5 ? vec3(0.0, -way.y, 0.0) : -way * near_;
    }
    float fade = first < 0.0 ? 1.0 : exp(-sqr(first / mix(2300.0 * SPREAD, 950.0, sky.murk)));
    return vec4(sum * fade * CLOUD_BRIGHTNESS * DAY_LIGHT, mix(1.0, through, fade));
}
#endif
#endif

/** 返回云的颜色和背后还能透过来多少光。eye 是人在哪，limit 是最远看到哪（前面有地面时）。 */
vec4 cloudMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise) {
#if defined BLOCK_CLOUDS && !defined BRICK_MAKER
    return brickMarch(eye, dir, limit, lightDir, light, ambientTop, ambientLow);
#endif
    Weather sky = weatherNow();
    eye.y += sky.drop;
    float soft = saturate(sky.bags + sky.waves + sky.calm + 0.45 * sky.scud), sleek = saturate(sky.bags + mix(1.0, 0.45, sky.scud) * sky.waves + sky.calm);           // 看明暗用的，和身上有多光滑：大雨的云边上是碎的
    vec3 gloom = exp(-vec3(0.49, 0.43, 0.32) * sky.dark);
    light *= gloom.x; ambientTop *= gloom.y; ambientLow *= gloom.z;
    float high = CLOUD_LOW + THICK * min(cloudTop(min(sky.kind + 0.24, 1.0)) * 1.04, 1.6);          // 只在有云的高度里走，步子才密
    float t0 = (CLOUD_LOW - eye.y) / dir.y, t1 = (high - eye.y) / dir.y;
    if (t0 > t1) { float t = t0; t0 = t1; t1 = t; }
    t0 = max(t0, 18.0);                                                                      // 贴脸的本来就淡掉了
    vec3 sum = vec3(0.0);
    float through = 1.0;
    if (t1 > t0 && t0 < min(4200.0 * SPREAD, limit)) {
        float within = 1.0 - smoothstep(0.0, 500.0, t0), most = mix(660.0, 1600.0, within);              // 人和云一样高时，平着看过去整条视线都在云层里，走 660 格就停的话，远处的云会被齐齐切断
        t1 = min(min(t1, t0 + most), limit);
        float range = max(t1 - t0, 0.01), grow = max(range / 660.0, 1.0);                                             // 路长的，近处步子不变，越远越大
        vec3 phase = cloudPhase(dot(dir, lightDir));
        // 先大步找，碰到云就退回去改成小步：一直大步走的话，表面在哪都说不准，鼓包全抹平了
        const float SEEK = float(CLOUD_STEPS * 3 / 4);                                              // 大步找的时候整段路分几步
        float x = noise / SEEK, t = 0.0, len = 0.0, seen = t0, enter = 0.0;                    // seen：到这里为止都细看过了；enter：大步找的时候在哪碰到的
        bool walking = false;
        int miss = 0, hits = 0;                              // hits：这一团里已经走了几步
        float lift = 0.0, folds = 0.0, fold = 0.0, block = 0.0, thin = 1.0, base = 1.0, melt = 0.0;
        vec3 side = vec3(0.0);
        for (int i = 0; i < CLOUD_STEPS * 6 / 5; i++) {
            if (!walking) {
                if (x >= 1.0) break;
                float under = mix(grow, 1.0, x);
                t = t0 + range * x / under;
                vec3 q = eye + dir * t;
                if (cloudDensity(q, cloudLift(q.xz, sky), sky, sleek, false, 0.0) <= 0.0) { x += 1.0 / SEEK; continue; }
                float back = max(x - 1.0 / SEEK, 0.0), big = t - (t0 + range * back / mix(grow, 1.0, back));
                len = clamp(t * 0.0140, 5.4, max(big, 5.4)) * (1.0 + 0.8 * soft);                              // 满天厚云的样子在底面的起伏里，不在边上，走粗一点看不出来
                enter = t;
                t = max(t - big, seen) + noise * len;
                walking = true;
                miss = 0;
                hits = 0;
            }
            if (t >= t1) break;
            vec3 p = eye + dir * t;
            // 看得见的是最外面那一层：头两步样样都算细，再往里隔一步算一次光，步子也越来越大。云里面本来就看不清，省下的时间占一半
            bool renew = soft > 0.5 ? hits == 0 || (hits & 3) == 2 : hits < 2 || (i & 1) == 0;                   // 满天厚云时只看得见底面，算得更少
            if (renew) {
                folds = soft > 0.01 && hits < 2 ? 1.0 - smoothstep(320.0, 900.0, t) : 0.0;
                fold = folds > 0.0 ? cloudWrinkles(p.xz, sky) * folds : hits == 0 ? 0.0 : fold;
                lift = cloudLift(p.xz, sky) + fold;
            }
            float go = len * (1.0 + 3.0 * (1.0 - through));
            cloudNext = !renew;
            float d = cloudDensity(p, lift, sky, sleek, t < 3200.0 && through > 0.25, through > 0.6 ? 1.0 - smoothstep(260.0, 620.0, t) : 0.0) * smoothstep(20.0, 150.0, t) * (1.0 - within * smoothstep(0.6 * most, most, t - t0));                 // 人在云层里时，贴脸的云淡掉，太远的也慢慢淡掉
            float crease = cloudCrease;
            cloudNext = false;
            miss = cloudBulk > 0.0 ? 0 : miss + 1;
            t += go;
            if (d <= 0.0) {
                if (miss > 1 && t > enter) {
                    seen = t;
                    float u = (t - t0) / range; x = u * grow / (1.0 + u * (grow - 1.0)) + 1e-3; walking = false; }                 // 走出来了，接着大步找
                continue;
            }
            if (renew) block = d * 3.0 + cloudDensity(p + lightDir * 10.0, lift, sky, sleek, CLOUD_STEPS >= 16 && hits == 0 && t < 1100.0, 0.0) * 13.0 + cloudDensity(p + lightDir * 38.0, lift, sky, sleek, false, 0.0) * 34.0 + cloudDensity(p + lightDir * 95.0, lift, sky, sleek, false, 0.0) * 58.0;
            if (hits == 0 && soft < 0.9) {                                                       // 云底有深有浅：上面压着的云厚就暗，薄的地方、靠边的地方透亮，再带一点斑驳。不然云底像一块抹平的泥
                float h = (p.y - CLOUD_LOW - lift) / THICK, over = cloudField(p.xz, h + 0.34, sky).r;
                vec2 spots = textureLod(cloud_noise, vec3(p.x, p.y * 0.5, p.z) / 150.0 + along(150.0) + blown(24.0 * GROW), 0.0).rg;
                base = mix(mix(1.55, 0.66, smoothstep(-0.12, 0.30, over)) * (0.70 + 0.60 * spots.g), 1.0, max(soft, smoothstep(0.10, 0.55, h)));
            }
            if (hits == 0 && turning(sky) > 0.0) { float c = frontAt(p.xz, sky, cloudMap(p.xz).g); melt = 4.0 * c * (1.0 - c) * turning(sky); }          // 破口边上的云被太阳照透，镶一圈亮边
            float pass = exp(-d * go * CLOUD_STOPS);
            if (soft > 0.01 && renew && hits < 3) {                                              // 厚云的底面：缝里薄，透下来的光多；太阳低的时候从旁边照过来，圆包朝太阳的那面亮
                float deep = lift / (27.0 * sky.bags + 40.0 * sky.waves + 26.0 * sky.scud + 0.01), rise = cloudLift(p.xz + lightDir.xz * 8.0, sky) - lift + fold;
                thin = mix(1.0, mix(mix(2.60, 6.20, sky.calm), mix(1.55, 4.40, pow(saturate(deep), 1.4)), saturate((sky.bags + sky.waves + 0.5 * sky.scud) * 1.8)), soft);              // 底面起伏得浅的，明暗也浅
                float tilt = folds > 0.0 ? (cloudWrinkles(p.xz + lightDir.xz * 3.0, sky) - fold / max(folds, 0.05)) * folds : 0.0;                      // 皱纹朝着太阳的那面也亮
                side = light * soft * saturate(rise * 0.12 + tilt * 0.16) * (0.10 + 0.50 * smoothstep(0.60, 0.05, lightDir.y));
            }
            vec3 lit = cloudLit(d, block * (1.0 - 0.25 * melt), saturate((p.y - CLOUD_LOW) / THICK), phase, light, ambientTop * (thin * sqrt(base)), ambientLow * (thin * base)) * (1.0 - 0.22 * turning(sky)) + side;
            hits++;
            lit *= mix(1.26, 0.54, smoothstep(0.22, 0.74, crease));                                  // 褶皱里暗，鼓包尖上亮。正面照着太阳的云，全靠它才看得出一团一团的
            sum += lit * through * (1.0 - pass);
            through *= pass;
            if (through < 0.05) { through = 0.0; break; }
        }
        float fade = exp(-sqr(t0 / mix(2900.0 * SPREAD, 950.0, sky.murk)));                               // 远处的云融进天空
        sum *= fade;
        through = mix(1.0, through, fade);
    }
    return vec4(sum * CLOUD_BRIGHTNESS * DAY_LIGHT, through);
}

/** 从这个地方朝太阳看过去，有没有云挡着，1 是没有。 */
float cloudGap(vec3 p, vec3 lightDir) {
    Weather w = weatherNow();
    p.y += w.drop;
    if (p.y > CLOUD_HIGH) return 1.0;
    vec2 at = p.xz + lightDir.xz * max(CLOUD_LOW + 0.14 * THICK - p.y, 0.0) / max(lightDir.y, 0.05);
    return smoothstep(0.14, -0.02, cloudShape(cloudField(at, 0.14, w), 0.14, cloudLift(at, w)));
}

const vec2 SHEET = vec2(1.80, 2.60);
/** 方块风格的高积云整片挪了多远，按方片的大小算。 */
vec2 sheetDrift() { return windborne(WIND_HIGH, mat2(SHEET.x, 0.0, 0.0, SHEET.y) * (21.8 * CLOUD_SPEED)); }
/** 高积云里的一粒粒。at 是头顶那张平面上的位置，inside 是在这一片的多里面，0 是边上、1 是正中。返回 x 有多厚，y 朝着光的那面亮多少。 */
vec2 fleece(vec2 at, float inside, vec3 lightDir) {
    const vec2 LEAN = vec2(0.37, 0.23);                                  // 斜着切过立体噪声：往前走一整格就换了一层，不会一遍遍看到同一朵云
#ifdef BLOCK_CLOUDS
    return vec2(smoothstep(0.10, 0.16, (textureLod(cloud_noise, vec3(at.x, dot(at - sheetDrift(), LEAN), at.y) + blown(30.0 * GROW), 0.0).g - mix(0.80, 0.34, inside)) / 0.30), 1.06);              // 方块云：高处也是一片一片的方块。有就是有，没有就是没有
#endif
    const vec2 GUST = vec2(0.94, 0.35), SIDE = vec2(-0.35, 0.94);        // 往一个方向压扁一些，排成一道道。方向不跟着风转，不然满天的云会绕着头顶打转
    const mat2 GO = mat2(GUST.x * 3.9, SIDE.x * 2.1, GUST.y * 3.9, SIDE.y * 2.1) * (11.8 * CLOUD_SPEED);          // 往东、往南吹一小时，各挪几圈
    at = vec2(dot(at, GUST) * 3.9, dot(at, SIDE) * 2.1);
    vec2 to = vec2(dot(lightDir.xz, GUST) * 1.8, dot(lightDir.xz, SIDE));
    vec3 q = vec3(at.x, dot(at, LEAN), at.y), sun = vec3(to.x, dot(to, LEAN), to.y);
    vec3 base = q + vec3(windborne(WIND_HIGH, GO), 0.0).xzy + blown(62.0 * GROW), mid = q * 3.7 + 0.31 + vec3(windborne(WIND_HIGH, GO * 3.7), 0.0).xzy + blown(154.0 * GROW);              // 再叠一层细的，头顶上才不糊
    float d = textureLod(cloud_noise, base, 0.0).g, lit = textureLod(cloud_noise, base + sun * 0.030, 0.0).g, a = textureLod(cloud_noise, mid, 0.0).g, a2 = textureLod(cloud_noise, mid + sun * 0.050, 0.0).g;
    float x = (d - mix(0.66, 0.30, inside)) / 0.40, thick = smoothstep(-0.20, 1.15, x - max((1.0 - a) * 0.50 - 0.23, -0.04) * mix(0.35, 0.90, saturate(1.0 - x)));
    return vec2(thick, clamp(1.0 + (d - lit) * 1.5 + (a - a2) * 0.6, 0.72, 1.30) * mix(1.04, 0.90, thick));
}

/** 高空的三种薄云，都不用一步步走，直接查图。返回 x 有多浓，y 朝着光的那面亮多少（1 是平均）。 */
vec2 highClouds(sampler2D feather, vec3 dir, vec3 lightDir, Weather w) {
    if (dir.y <= 0.02) return vec2(0.0, 1.0);                                // 地平线以下没有，往下算还会除以零
    float low = smoothstep(0.02, 0.28, dir.y), thin = 0.0, shine = 1.0;
    vec2 p = dir.xz / (dir.y + 0.16) * 0.34;
    // 这一片有没有，跟着时间慢慢换地方
    vec2 where = textureLod(cloud_noise, vec3(p * 0.23 + windborne(WIND_HIGH, 5.8 * CLOUD_SPEED), 0.0).xzy + blown(11.0 * GROW), 0.0).rg;
    if (w.wisps > 0.01) {                                                  // 卷云：一片片羽毛。整片跟着高空的风走，被慢慢扯弯；里面的丝顺着自己的方向往前流，所以一直在变
        vec2 at = cameraPosition.xz + dir.xz / (dir.y + 0.16) * 640.0, off = abs(at - cameraPosition.xz) / (CELL * 128.0), bent = vec2(0.0);
#ifdef FIELD_READY
        if (max(off.x, off.y) < 1.0) { vec2 q = fract((at + carried()) / (CELL * 256.0)) * 256.0 + 1.0; bent = textureLod(cloud_at, vec3(q.x / 258.0, 0.96, q.y / 258.0), 0.0).ba * smoothstep(1.0, 0.7, max(off.x, off.y)) * 0.00030; }
#endif
        vec2 a = p * vec2(0.86, 0.70) + bent;
        const mat2 GO = mat2(0.86, 0.0, 0.0, 0.70) * (15.3 * CLOUD_SPEED);
        float plume = textureLod(feather, a + windborne(WIND_HIGH, GO), 0.0).r, silk = textureLod(feather, a * vec2(3.0, 1.5) + bent + 0.37 + windborne(WIND_HIGH, mat2(3.0, 0.0, 0.0, 1.5) * GO) + blown(vec3(27.0, 0.0, 48.0) * GALE).xz, 0.0).r;
        thin = plume * (0.62 + 0.95 * silk) * smoothstep(0.46, 0.80, where.r + 0.34 * max(w.wisps - 0.3, 0.0)) * min(w.wisps, 1.3);
    }
    if (w.scales > 0.01) {                                                 // 高积云：只占一块天，里面挨得紧，缝里也蒙着淡淡一层，到边上才一粒粒散开、化掉。要是满天均匀地撒，就像爆米花
        vec2 flat_ = dir.xz / (dir.y + 0.10);
#ifdef BLOCK_CLOUDS
        // 高空的方片跟着风整片挪。一片里处处用正中那一点来算：在不在这一片云里也是，不然云边会把方片切掉一角
        vec2 drift = sheetDrift(), mid = (floor((flat_ * SHEET + drift) * 11.0) + 0.5) / 11.0;
        p = (mid - drift) / SHEET * 0.32;
        flat_ = mid;
#endif
        float big = textureLod(cloud_noise, vec3(p * 0.38 + vec2(0.4, 0.2) + windborne(WIND_HIGH, 9.5 * CLOUD_SPEED), 0.3).xzy + blown(13.0 * GROW), 0.0).r + 0.10 * (where.g - 0.45);
        big += 0.34 * (textureLod(cloud_noise, vec3(p * 1.25 + windborne(WIND_HIGH, 31.0 * CLOUD_SPEED), 0.7).xzy + blown(41.0 * GROW), 0.0).g - 0.45);              // 边上碎一些
        float inside = smoothstep(0.0, 0.36, big - 0.90 + 0.52 * w.scales), high = smoothstep(0.05, 0.25, dir.y);
        if (inside > 0.0 && high > 0.0) {
            vec2 puff = fleece(flat_, inside, lightDir);
#ifdef BLOCK_CLOUDS
            thin = max(thin, puff.x * high * 1.20);
#else
            thin = max(thin, pow(inside, 0.8) * high * (0.28 + 0.88 * puff.x));
#endif
            shine = mix(1.0, puff.y, saturate(puff.x * 1.4));
        }
    }
    if (w.veil > 0.01) thin = max(thin, w.veil * (0.20 + 0.42 * where.r + 0.26 * textureLod(feather, p * 0.5 + 0.21 + windborne(WIND_HIGH, 7.8 * CLOUD_SPEED), 0.0).r));              // 薄幕：有浓有淡，带一点丝
    return vec2(thin * HIGH_CLOUDS * DAY_HIGH * low, shine * (1.0 + 0.55 * w.veil));
}

/** 太阳贴着地平线的那一阵，高处的云还晒得到太阳，从下面被染成橙红。 */
vec3 duskGlow(vec3 dir, vec3 sunDir) { return (SUNSET_COLOR == 0 ? vec3(1.00, 0.40, 0.23) : DUSK_CLOUD) * CLOUD_DUSK * 0.62 * smoothstep(-0.16, -0.01, sunDir.y) * smoothstep(0.17, 0.02, sunDir.y) * (0.22 + 0.78 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * DUSK; }

/** 高处的薄云有多亮。 */
vec3 thinLight(vec3 dir, vec3 sunDir, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
    if (SKY_BRIGHTNESS != 1.0 || NIGHT_SKY != 1.0) skyLight *= skyOnClouds(sunDir.y);
    vec3 c = lightColor * (0.17 + 0.8 * mix(0.08, phaseMie(dot(dir, lightDir), 0.6), 0.25 + 0.75 * CLOUD_GLOW)) + mix(vec3(luma(skyLight)), skyLight, 0.35) * 0.5 + duskGlow(dir, sunDir);
    return CLOUD_TINT != 0.0 ? c * CLOUD_HUE : c;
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
    return ring * w.veil * smoothstep(0.02, 0.2, dir.y);
}
