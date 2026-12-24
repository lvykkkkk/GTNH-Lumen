// 云。低处的云是一层立体的积云，形状全部来自立体噪声：大团决定哪里鼓起来，小疙瘩雕边。荚状云和雷雨云一朵一朵单独画。
// 平面的噪声只能拿来调“这一片云多还是云少”，拿来做形状会从上到下拉出竖条纹
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif
#include "/lib/weather.glsl"
uniform sampler3D cloud_noise;          // 红是大团，绿是小疙瘩，都是越大越实
uniform sampler2D underside;            // 厚云的底面，红是往下鼓的圆包，绿是一道道的波，都是越大越往下伸

// DAY_ 开头的来自选中的天空预设，和菜单里调的乘在一起
const float PUFF = CLOUD_SIZE * DAY_SIZE, THICK = CLOUD_THICKNESS * DAY_THICK;
const float CLOUD_LOW = CLOUD_HEIGHT + DAY_LOW, CLOUD_HIGH = CLOUD_LOW + THICK * 1.6;                // 最高的云山能到平常的一倍半高
float cloudTop(float kind) { return mix(0.26, 1.5, kind * kind * 0.55 + kind * 0.45); }              // 这种云的顶有多高：平铺的薄，云山高

uniform int worldDay, worldTime;

// ---------- 风 ----------
/** 这张噪声到现在走了几圈。k 是一小时走几圈，取整数：frameTimeCounter 每小时归零一次，正好走完整圈，归零那一下才看不出来。 */
vec3 blown(vec3 k) { return fract(frameTimeCounter * (floor(k + 0.5) / 3600.0)); }
const vec3 GALE = vec3(1.0, 0.0, 1.0) * CLOUD_SPEED, GROW = vec3(0.0, 1.0, 0.0) * CLOUD_CHANGE;                // 横着吹，和竖着翻（云自己鼓起来、散开）
const vec2 CLOUD_WIND = vec2(28.0, 6.0) * 760.0 * PUFF * CLOUD_SPEED / 3600.0;                                 // 云每秒走几格，往负的方向
const vec2 DOWNWIND = vec2(-0.978, -0.210), CROSSWIND = vec2(0.210, -0.978);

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
/** 随机配一种天：低处的云、卷云、鱼鳞云、薄云各抽各的，再偶尔来一种少见的。 */
Weather wildSky(int n) {
    float low = chance(n, 1), c = chance(n, 2), odd = chance(n, 6);
    Weather w = Weather(mix(-0.11, 0.045, chance(n, 7)), low < 0.32 ? mix(0.20, 0.38, c) : low < 0.72 ? mix(0.42, 0.62, c) : mix(0.75, 1.0, c), max(chance(n, 3) - 0.42, 0.0) * 1.9, max(chance(n, 4) - 0.64, 0.0) * 2.8, max(chance(n, 5) - 0.80, 0.0) * 5.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    if (low < 0.10) { w.cover = 0.25; w.kind = 0.05; }                                            // 一大片碎云
    if (odd < 0.08) { w.lens = 1.0; w.cover = -0.13; w.kind = 0.28; }                              // 少见的几种，底子要跟着换
    else if (odd < 0.14) { w.bags = 1.0; w.cover = 0.80; w.kind = 0.38; w.dark = 0.15; }
    else if (odd < 0.21) { w.waves = 1.0; w.cover = 0.82; w.kind = 0.42; w.dark = 0.10; }
    else if (odd < 0.27) { w.storm = 1.0; w.cover = -0.05; w.kind = 0.55; }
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
/** 不下雨时的天。每三分之一天换一种，最后那一小段慢慢过渡。按世界时间定，所以同一个服务器里大家看到的一样。 */
Weather fairSky() {
#if CLOUD_TYPE > 0
    Weather w = DAY_NOW;
#else
    int n = worldDay * 3 + worldTime / 8000;
    Weather w = blend(wildSky(n), wildSky(n + 1), smoothstep(0.55, 1.0, float(worldTime % 8000) / 8000.0));
#endif
    w.kind = own(CLOUD_KIND, w.kind); w.wisps = own(CLOUD_WISPS, w.wisps); w.scales = own(CLOUD_SCALES, w.scales); w.veil = own(CLOUD_VEIL, w.veil);
    w.lens = own(CLOUD_LENS, w.lens); w.bags = own(CLOUD_BAGS, w.bags); w.waves = own(CLOUD_WAVES, w.waves);
    w.storm = own(CLOUD_STORM, max(w.storm, rain_after * 0.85));                                    // 雷雨来的时候天边先长出云柱，过后也要好一阵才散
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
Weather weatherNow() {
    Weather w = fairSky();
    Rain r = rainNow();
    if (max(r.gather, mod(r.front, 2.0)) <= 0.002) return w;
    Weather rainy = rainSky(r);
    rainy.drop = min(rainy.drop, max(CLOUD_LOW - 112.0, 0.0));               // 云本来就低的，别再压到地面上
    float fair = w.cover, f = mod(r.front, 2.0);
    w = blend(w, rainy, f);
    w.cover = fair;                                                       // 云量不能整片天一起变，那样像原地充气。从上风头推过来，也从上风头先散，见 cloudNeed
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
/** 雨云盖到这个地方没有，0 到 1。像一道锋面：从上风头推过来，走的时候也是上风头先放晴。 */
float frontAt(vec2 xz, Weather w, float uneven) {
    float f = mod(w.front, 2.0), side = w.front >= 2.0 && w.front < 4.0 ? -1.0 : 1.0, sweep = w.front >= 4.0 ? 0.25 : 0.80;
    return smoothstep(0.0, 1.0, f * (1.0 + 2.0 * sweep) - sweep - side * sweep * clamp(dot(xz - cameraPosition.xz, DOWNWIND) / 1300.0, -1.0, 1.0) + (uneven - 0.5) * 2.4 * f * (1.0 - f));
}
/** 大团要多实才算云（这一片云少的时候要求高），这一片是哪种云，和云底比平常高多少格。 */
vec3 cloudNeed(vec2 xz, Weather w) {
    vec2 map = textureLod(cloud_noise, vec3(xz / (3300.0 * PUFF), 0.37).xzy + blown(vec3(6.0, 0.0, 1.0) * GALE + 3.0 * GROW), 0.0).rg;
    float kind = saturate(w.kind + (map.g - 0.55) * 0.50 * (1.0 - max(max(w.bags, w.waves), w.calm))), up = 0.0;
    float roll = sin(dot(xz, vec2(0.93, 0.37)) / (24.0 * PUFF) + map.g * 16.0) * saturate(1.0 - kind * 2.4) * 0.080 * (1.0 - w.calm);              // 平铺的云排成一道一道的滚轴
    // 厚云的底面。圆包跟着风走；波浪是两层花纹错开着走，叠出来的样子一直在变
    vec2 bend = (map.rg - 0.5) * 0.30;                                           // 花纹弯一弯，不然一排排直着伸到天边，像扇子骨
    if (w.bags > 0.01) up += w.bags * 27.0 * (0.45 + 0.55 * smoothstep(0.10, 0.60, map.g)) * (1.0 - textureLod(underside, xz / 1520.0 + blown(vec3(14.0, 0.0, 3.0) * GALE).xz, 0.0).r);
    if (w.waves > 0.01) up += w.waves * 40.0 * (1.0 - 0.62 * textureLod(underside, xz / 1250.0 + bend + blown(vec3(15.0, 0.0, 4.0) * GALE).xz, 0.0).g - 0.38 * textureLod(underside, (xz.yx * vec2(0.4, 1.0) + xz * vec2(1.0, 0.25)) / 1150.0 - bend.yx + blown(vec3(9.0, 0.0, 11.0) * GALE).xz, 0.0).g);
    if (w.scud > 0.01) {                                                          // 大雨的云底：顺着风的一条条云堤，边上撕开，低的地方更黑
        vec2 rag = textureLod(cloud_noise, vec3(dot(xz, DOWNWIND) / 1050.0, 0.61, dot(xz, CROSSWIND) / 430.0) + blown(vec3(-24.0, 0.0, 0.0) * PUFF * GALE + 14.0 * GROW), 0.0).rg;
        up += w.scud * 26.0 * (1.0 - smoothstep(0.34, 0.72, rag.r + (rag.g - 0.5) * 0.22));
    }
    up = min(up, 0.50 * THICK * cloudTop(kind));                                  // 云调得很薄的时候，底面别把云顶穿了
    float cover = w.front > 0.0 ? cloudCover(w) + w.gain * (frontAt(xz, w, map.g) - mod(w.front, 2.0)) : cloudCover(w);
    return vec3(mix(0.80, 0.47, map.r) + roll - cover, kind, up);
}

/** 没修边的云有多实，小于 0 就是没有云。云底是平的、比上面宽：最下面两成照着同一层往下拉直，往上才一个个鼓起来；云顶被风吹得往前倾。 */
float cloudShape(vec3 p, vec3 need) {
    float over = p.y - CLOUD_LOW - need.z, h = over / THICK, top = cloudTop(need.y);
    if (h < 0.0 || h > 1.6) return -1.0;
    p.xz += vec2(0.97, 0.23) * h * 46.0 * min(CLOUD_SPEED, 1.0);
    p.y = CLOUD_LOW + THICK * mix(max(h, 0.22 * top), h, 0.35);
    vec3 drift = blown(vec3(28.0, 0.0, 6.0) * GALE - 10.0 * GROW);
    float n = textureLod(cloud_noise, p * vec3(1.0, mix(1.8, 1.15, need.y) * 140.0 / THICK * PUFF, 1.0) / (760.0 * PUFF) + drift, 0.0).r, sheet = saturate(1.0 - need.y * 2.6);
    if (sheet > 0.0) n = mix(n, textureLod(cloud_noise, p.zyx * vec3(1.0, 1.4, 1.0) / (330.0 * PUFF) + blown(vec3(14.0, 0.0, 64.0) * GALE - 24.0 * GROW), 0.0).r, 0.55 * sheet);                // 平铺的云是一块块碎的
    float x = over / max(THICK * top - need.z, 18.0);
    return n - need.x + (1.0 - sheet) * 0.075 * (1.0 - smoothstep(0.0, 0.62, x)) - x * x * 0.34 - smoothstep(0.07, 0.0, x) * 0.30;
}

/** 把一团光滑的云雕出细节。照着真的云来：身上是一个个鼓包，边上被扯成一丝一丝，还不停掉下碎片。
    鼓包和大团横着走得一样快（不一样的话，花纹会在云身上滑），只是往上翻得快一点，所以边缘一直在慢慢变。
    up 是在这朵云里多高，0 到 1；rough 是要雕多碎。 */
float carveCloud(float d, vec3 p, float up, float rough) {
    vec2 swirl = textureLod(cloud_noise, p / 208.0 + blown(vec3(102.0, 0.0, 22.0) * PUFF * GALE - 35.0 * GROW), 0.0).rg - 0.5;                  // 先把位置搅一搅，边才是扯开的，不是一粒粒的
    p += vec3(swirl.x, 0.4 * swirl.y, swirl.y) * 44.0;
    d += swirl.y * 0.24 * smoothstep(0.05, 0.35, up) * rough;                                             // 中等大小的鼓包，云山靠它才不像柱子
    float lump = textureLod(cloud_noise, p / 84.0 + blown(vec3(253.0, 0.0, 54.0) * PUFF * GALE - 112.0 * GROW), 0.0).g;
#if CLOUD_STEPS >= 16
    lump = lump * 0.58 + textureLod(cloud_noise, p.zxy / 30.0 + blown(vec3(152.0, 709.0, 0.0) * PUFF * CLOUD_SPEED - vec3(0.0, 0.0, 380.0) * CLOUD_CHANGE), 0.0).g * 0.42;
#endif
    return d - mix(lump, 0.92 - lump, smoothstep(0.02, 0.30, up)) * 0.36 * CLOUD_DETAIL * DAY_DETAIL * rough * saturate(1.05 - d * 1.35);          // 底下扯成丝，上面鼓成包
}

/** 这一点的云有多浓。soft 大的云（圆包、波浪、下雪的）身上是光滑的。 */
float cloudDensity(vec3 p, vec3 need, float soft, bool fine) {
    float d = cloudShape(p, need);
    if (d <= 0.0) return 0.0;
    float up = saturate((p.y - CLOUD_LOW - need.z) / (THICK * cloudTop(need.y)));
    if (fine) d = carveCloud(d, p, up, 1.0 - 0.8 * soft);
    d = saturate(d * mix(9.0, 28.0, up));
    return fine ? d * d * (1.7 - 0.7 * d) : d;                                  // 边上淡淡的一层，往里才实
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
/** 雷雨云自己慢慢走，一小时正好走整数格，走完一圈又是同样的几朵；荚状云不动。 */
const vec2 STORM_RUN = floor(vec2(8.0, 2.0) * CLOUD_SPEED + 0.5), STORM_LOOP = CLOUD_SPEED > 0.0 && CLOUD_SPEED < 1.0 ? STORM_RUN : vec2(8.0, 2.0);
vec2 giantDrift(bool storm) { return storm ? frameTimeCounter / 3600.0 * STORM_RUN * STORM_CELL : vec2(0.0); }
vec2 giantId(vec2 c, bool storm) { return storm ? mod(c, STORM_LOOP) : c; }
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
    if (fine) b.x = carveCloud(b.x, p - vec3(drift.x, 0.0, drift.y), b.y, b.z);
    float d = saturate(b.x * (storm ? fine ? 14.0 : 3.0 : 9.0));
    return fine ? d * d * (1.7 - 0.7 * d) : d;
}

// ---------- 照亮 ----------
/** 照在云上的阳光，和云顶、云底四周的光。 */
void cloudLight(vec3 dir, vec3 sunDir, vec3 lightDir, vec3 sunlight, vec3 skyLight, vec3 bounce, out vec3 light, out vec3 top, out vec3 low) {
    // 太阳贴着地平线的那一阵，光从下面照上来，云底发红
    vec3 dusk = vec3(1.0, 0.36, 0.20) * 0.30 * smoothstep(-0.17, -0.03, sunDir.y) * smoothstep(0.14, 0.0, sunDir.y) * (0.30 + 0.70 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * (1.0 - shaded(weatherNow().front)) * DUSK;
    light = mix(sunlight, vec3(luma(sunlight)), 0.60 * smoothstep(0.1, 0.45, lightDir.y)) * 0.60;
    top = skyLight * vec3(0.17, 0.20, 0.25) + dusk * 0.45;
    low = skyLight * vec3(0.07, 0.08, 0.105) + bounce * 0.07 + dusk;
}
/** 光在云里会撞很多次。撞得越多，越不挑方向、越能钻到里面，这里算三档加起来。 */
vec3 cloudPhase(float mu) { return vec3(mix(phaseMie(mu, 0.75), phaseMie(mu, -0.2), 0.3) + 0.10 * phaseMie(mu, 0.92), mix(phaseMie(mu, 0.38), phaseMie(mu, -0.1), 0.3), 0.0796) * 12.566 * vec3(0.98, 0.62, 0.145); }
/** d 是这一点有多浓，block 是朝太阳那边还隔着多厚的云，h 是多高。 */
vec3 cloudLit(float d, float block, float h, vec3 phase, vec3 light, vec3 ambientTop, vec3 ambientLow) {
    return light * dot(exp(-block * CLOUD_SHADE * DAY_SHADE * vec3(0.115, 0.045, 0.014)), phase) * (1.0 - 0.35 * exp(-d * 5.0)) + mix(ambientLow, ambientTop, sqrt(h));
}
const float CLOUD_STOPS = 0.085 * CLOUD_DENSITY * CLOUD_DENSITY * DAY_DENSE;             // 走一格挡住多少光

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
            // 荚状云身上有顺着风的条纹，云停着，条纹一直在往下风头流
            float grain = storm ? 1.0 : 0.70 + 0.62 * textureLod(cloud_noise, vec3(dot(p.xz, DOWNWIND) * 0.0009, p.y * 0.0040, dot(p.xz, CROSSWIND) * 0.0062) - blown(vec3(19.0, 0.0, 0.0) * GALE), 0.0).r;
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
    vec3 up = lightDir / lightDir.y, at = worldPos + up * (CLOUD_LOW + 0.14 * THICK - worldPos.y), need = cloudNeed(at.xz, w);
    at.y += need.z;
    float dark = smoothstep(-0.02, 0.16, cloudShape(at, need));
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

/** 返回云的颜色和背后还能透过来多少光。eye 是人在哪，limit 是最远看到哪（前面有地面时）。 */
vec4 cloudMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise) {
    Weather sky = weatherNow();
    eye.y += sky.drop;
    float soft = saturate(sky.bags + sky.waves + sky.calm + 0.45 * sky.scud), sleek = saturate(sky.bags + mix(1.0, 0.45, sky.scud) * sky.waves + sky.calm);           // 看明暗用的，和身上有多光滑：大雨的云边上是碎的
    vec3 gloom = exp(-vec3(0.49, 0.43, 0.32) * sky.dark);
    light *= gloom.x; ambientTop *= gloom.y; ambientLow *= gloom.z;
    float high = CLOUD_LOW + THICK * min(cloudTop(min(sky.kind + 0.24, 1.0)) * 1.04, 1.6);          // 只在有云的高度里走，步子才密
    float t0 = (CLOUD_LOW - eye.y) / dir.y, t1 = (high - eye.y) / dir.y;
    if (t0 > t1) { float t = t0; t0 = t1; t1 = t; }
    t0 = max(t0, 0.0);
    vec3 sum = vec3(0.0);
    float through = 1.0;
    if (t1 > 0.0 && t0 < min(4200.0, limit)) {
        float within = 1.0 - smoothstep(0.0, 500.0, t0), most = mix(660.0, 1600.0, within);              // 人和云一样高时，平着看过去整条视线都在云层里，走 660 格就停的话，远处的云会被齐齐切断
        t1 = min(min(t1, t0 + most), limit);
        float range = t1 - t0, grow = max(range / 660.0, 1.0);                                             // 路长的，近处步子不变，越远越大
        vec3 phase = cloudPhase(dot(dir, lightDir));
        for (int i = 0; i < CLOUD_STEPS; i++) {
            float x = (float(i) + noise) / float(CLOUD_STEPS), under = mix(grow, 1.0, x), t = t0 + range * x / under, len = range * grow / (under * under * float(CLOUD_STEPS));
            vec3 p = eye + dir * t, need = cloudNeed(p.xz, sky);
            float d = cloudDensity(p, need, sleek, t < 3200.0) * smoothstep(20.0, 150.0, t) * (1.0 - within * smoothstep(0.6 * most, most, t - t0));                 // 人在云层里时，贴脸的云淡掉，太远的也慢慢淡掉
            if (d <= 0.0) continue;
            float block = d * 3.0 + cloudDensity(p + lightDir * 10.0, need, sleek, CLOUD_STEPS >= 16 && t < 1100.0) * 13.0 + cloudDensity(p + lightDir * 38.0, need, sleek, false) * 34.0 + cloudDensity(p + lightDir * 95.0, need, sleek, false) * 58.0;
            float pass = exp(-d * len * CLOUD_STOPS);
            float thin = 1.0;
            vec3 side = vec3(0.0);
            if (soft > 0.01) {                                              // 厚云的底面：缝里薄，透下来的光多；太阳低的时候从旁边照过来，圆包朝太阳的那面亮
                float deep = need.z / (27.0 * sky.bags + 40.0 * sky.waves + 26.0 * sky.scud + 0.01), rise = cloudNeed(p.xz + lightDir.xz * 8.0, sky).z - need.z;
                thin = mix(1.0, mix(mix(2.60, 6.20, sky.calm), mix(1.55, 4.40, pow(saturate(deep), 1.4)), saturate((sky.bags + sky.waves + 0.5 * sky.scud) * 1.8)), soft);              // 底面起伏得浅的，明暗也浅
                side = light * soft * saturate(rise * 0.12) * (0.10 + 0.50 * smoothstep(0.60, 0.05, lightDir.y));
            }
            vec3 lit = cloudLit(d, block, saturate((p.y - CLOUD_LOW) / THICK), phase, light, ambientTop * thin, ambientLow * thin) + side;
            sum += lit * through * (1.0 - pass);
            through *= pass;
            if (through < 0.03) { through = 0.0; break; }
        }
        float fade = exp(-sqr(t0 / mix(2900.0, 950.0, sky.murk)));                               // 远处的云融进天空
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
    vec3 at = p + lightDir * max(CLOUD_LOW + 0.14 * THICK - p.y, 0.0) / max(lightDir.y, 0.05), need = cloudNeed(at.xz, w);
    at.y += need.z;
    return smoothstep(0.14, -0.02, cloudShape(at, need));
}

/** 高空的三种薄云，都不用一步步走，直接查图。返回 x 有多浓，y 朝着光的那面亮多少（1 是平均）。 */
vec2 highClouds(sampler2D feather, vec3 dir, vec3 lightDir, Weather w) {
    float low = smoothstep(0.02, 0.28, dir.y), thin = 0.0, shine = 1.0;
    vec2 p = dir.xz / (dir.y + 0.16) * 0.34;
    // 这一片有没有，跟着时间慢慢换地方
    vec2 where = textureLod(cloud_noise, vec3(p * 0.23, 0.0).xzy + blown(vec3(5.0, 0.0, 3.0) * GALE + 11.0 * GROW), 0.0).rg;
    if (w.wisps > 0.01) {                                                  // 卷云：一大一小两层叠着、方向错开，看不出重复
        p.x += 0.17 * sin(p.y * 1.7 + 0.9 * p.x + frameTimeCounter * 0.0017453) + 0.085 * sin(p.y * 4.1 - 1.6 * p.x + 2.0 - frameTimeCounter * 0.0034907);             // 丝要弯。全是平行的，远看会汇聚成一把扇子，像假的光束
        vec2 a = p * vec2(1.70, 0.33), b = mat2(0.94, 0.34, -0.34, 0.94) * p * vec2(0.95, 0.62) + 0.37 + blown(vec3(13.0, 0.0, 9.0) * GALE).xz;
        float fibre = textureLod(feather, a + blown(vec3(9.0, 0.0, 4.0) * GALE).xz, 0.0).r * 0.52 + textureLod(feather, a * vec2(2.7, 2.1) + 0.13 + blown(vec3(24.0, 0.0, 8.0) * GALE + vec3(0.0, 0.0, 9.0) * CLOUD_CHANGE).xz, 0.0).r * 0.48;                                // 一根根拉得很长的细丝
        thin = max(fibre * 1.25, 0.55 * textureLod(feather, b, 0.0).r) * smoothstep(0.30, 0.72, where.r + 0.18 * w.wisps) * min(w.wisps, 1.3);
    }
    if (w.scales > 0.01) {                                                 // 高积云：一小块一小块排成片，有明暗
        vec3 q = vec3(dir.xz / (dir.y + 0.10) * vec2(1.80, 2.60), 0.0).xzy + blown(vec3(38.0, 0.0, 14.0) * GALE + 62.0 * GROW);
        float band = sin(dot(p, vec2(9.0, 21.0)) + where.r * 11.0), gate = mix(0.70, 0.26, smoothstep(0.18, 0.72, where.g)) - 0.07 * band - 0.05 * w.scales, d = textureLod(cloud_noise, q, 0.0).g, lit = textureLod(cloud_noise, q + vec3(lightDir.x, 0.0, lightDir.z) * 0.030, 0.0).g;
        float flock = smoothstep(gate, gate + 0.30, d) * min(w.scales, 1.0) * smoothstep(0.05, 0.25, dir.y);
        shine = mix(1.0, clamp(1.0 + (d - lit) * 3.4, 0.55, 1.7), flock);
        thin = max(thin, flock * 1.25);
    }
    if (w.veil > 0.01) thin = max(thin, w.veil * (0.20 + 0.42 * where.r + 0.26 * textureLod(feather, p * 0.5 + 0.21 + blown(vec3(6.0, 0.0, 5.0) * GALE).xz, 0.0).r));              // 薄幕：有浓有淡，带一点丝
    return vec2(thin * HIGH_CLOUDS * DAY_HIGH * low, shine * (1.0 + 0.55 * w.veil));
}

/** 太阳贴着地平线的那一阵，高处的云还晒得到太阳，从下面被染成橙红。 */
vec3 duskGlow(vec3 dir, vec3 sunDir) { return vec3(1.00, 0.40, 0.23) * 0.62 * smoothstep(-0.16, -0.01, sunDir.y) * smoothstep(0.17, 0.02, sunDir.y) * (0.22 + 0.78 * sqr(saturate(dot(dir, sunDir) * 0.5 + 0.5))) * DUSK; }

/** 日晕：薄云里的冰晶把光折成一圈，离太阳 22 度，里圈锐利偏红，外圈柔和发白。 */
vec3 iceHalo(vec3 dir, vec3 lightDir, Weather w) {
    float a = degrees(acos(clamp(dot(dir, lightDir), -1.0, 1.0)));
    vec3 ring = smoothstep(vec3(21.2, 21.5, 21.8), vec3(22.2, 22.5, 22.8), vec3(a)) * exp(-max(vec3(a) - vec3(22.2, 22.5, 22.8), 0.0) * 0.30);
    return ring * w.veil * smoothstep(0.02, 0.2, dir.y);
}
