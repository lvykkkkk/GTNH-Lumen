// 现在的天气。游戏自己只有“下雨”和“打雷”两个开关，几秒钟就到头；慢慢聚拢、慢慢散开、雨有多大，在 shaders.properties 的“天气”那一段里算好。
// 配套模组再补上光影自己看不到的：周围每一处下的是雨还是雪，还有单机时快要下雨了。没装它就只按脚下这一格来
#ifndef WEATHER_READY
#define WEATHER_READY
#include "/lib/toplight.glsl"
uniform float thunderStrength, rain_gather, rain_size, rain_storm, rain_after, rain_wet, rain_white, rain_snow, rain_dry;
uniform sampler2D weather_map;          // 配套模组给的。64×64 格，一格管地上 4×4，红是下雨，绿是下雪，蓝是玻璃屋顶有多高（没有就是 0）；最底下多出来的一行放别的数
/** 第 n 段时间的第 k 个随机数，0 到 1。用整数算，各家显卡结果才一样。 */
float chance(int n, int k) { uint h = uint(n) * 2654435769u + uint(k) * 1597334677u; h ^= h >> 15; h *= 2246822519u; h ^= h >> 13; h *= 3266489917u; h ^= h >> 16; return float(h >> 8) / 16777216.0; }
struct Rain {
    float gather;           // 头顶被雨云盖住了多少。天色、阳光、远处的雾都看它，和云一起变
    float falling;          // 看得见的雨有多实。云还没盖过来时没有
    float size;             // 这场雨有多大，0 是毛毛雨，1 是倾盆大雨。下雪也用它
    float storm;            // 雷打得多凶
    float snow;             // 这里下的是不是雪
    float dry;              // 这里是不是不下，像沙漠
    float front;            // 雨云推进到哪了，0 还没来，1 全盖住。随时间匀速走，天才不会一下子变。再加 2 是正在散开，再加 4 是雨来得突然、云只好就地变厚
};
bool helped() { return textureSize(weather_map, 0) == ivec2(64, 65); }          // 装了配套模组没有。没装的话读到的是游戏自己的一张小图
/** 雨云推进到这一步，天色暗了多少。来的时候天先暗，走的时候天先亮。 */
float shaded(float front) {
#if CLOUD_TURN == 0
    return smoothstep(0.62, 0.985, mod(front, 2.0));                              // 破口开在太阳那里：散的时候太阳先露出来，聚的时候太阳最后才被吞掉
#else
    return front >= 2.0 && front < 4.0 ? smoothstep(0.24, 0.62, front - 2.0) : smoothstep(0.16, 0.50, mod(front, 2.0));
#endif
}
Rain rainNow() {
    float soon = helped() ? dot(texelFetch(weather_map, ivec2(0, 64), 0).rg, vec2(256.0, 1.0) / 257.0) : 0.0;           // 快要下了，云先过来。拆成两个字节：红是高的，绿是低的
    Rain r;
    r.size = rain_size;
    r.storm = rain_storm * (1.0 - rain_snow) * (1.0 - rain_dry);
    r.size = max(r.size, r.storm * 0.9);
    r.snow = rain_snow;
    r.dry = rain_dry;
    if (rainStrength < rain_gather - 0.0005) r.front = 2.0 + min(max(max(1.0 + log2(max(rain_gather, 1e-3)) / 6.0, 0.0), soon), 0.9999);              // rain_gather 每过一会儿减半，取对数就是匀速的
    else r.front = soon >= rain_gather ? soon : 4.0 + min(-log2(max(1.0 - rain_gather, 1e-3)) / 4.0, 1.0);
    r.gather = shaded(r.front);
    r.falling = min(rainStrength, smoothstep(0.35, 0.90, r.gather)) * mix(0.35, 1.0, smoothstep(0.0, 0.55, rain_wet));               // 先是稀稀拉拉几滴，十几秒后才下大
#if defined NETHER || defined END
    r.gather = r.falling = r.front = 0.0;         // 这两个地方不下雨，可服务器有时会一直报“正在下”
#endif
    return r;
}
/** 1 是在雨云下面，0 是飞到了上面：上面是大晴天。 */
float underRain() {
#ifdef CLOUDS
    return 1.0 - smoothstep(CLOUD_BASE, CLOUD_BASE + 0.7 * CLOUD_THICKNESS * DAY_THICK, cameraPosition.y + 30.0);
#else
    return 1.0;
#endif
}

/** 镜头在模组那张图上的什么位置（xy，一格管 4×4，绕着用），z 是 0 没装模组、1 装了、2 这会儿图上有东西。整个画面都一样，一个点查好几次的程序在顶点里算好传进来。 */
vec3 mapFrom() {
    if (!helped()) return vec3(0.0);
    // 光影拿到的坐标在很远的地方会整块挪开，挪的都是 16 的倍数，和模组报的真坐标一比就知道挪了多少
    vec3 told = floor(texelFetch(weather_map, ivec2(1, 64), 0).rgb * 255.0 + 0.5);
    vec2 moved = floor((told.xy - mod(floor(cameraPosition.xz), 256.0)) / 16.0 + 0.5) * 16.0;
    return vec3(mod(cameraPosition.xz + moved, 256.0) / 4.0 - 0.5, told.z > 0.0 ? 2.0 : 1.0);
}
#ifdef MAP_GIVEN
flat in vec3 mapHere;
#define MAP_FROM mapHere
#else
#define MAP_FROM mapFrom()
#endif
/** 晴天也要用的“积不积得住雪”。模组只在下雨前后和冬天画那张图；图是空的，就按脚下这一处的算。falls 是 fallsAt 查到的。 */
float holdsSnow(vec2 falls) { return MAP_FROM.z > 1.5 ? min(falls.x + falls.y, 1.0) : 1.0 - rain_dry; }
/** 空旷的地方雪积了多少，0 到 1。falls 是 fallsAt 查到的，winter 是冬天那层薄雪有多白：树冠的侧面没有，沙漠、玻璃屋顶下面也没有。 */
float fallen(vec2 falls, float winter) { return max(rain_white * falls.y * SNOW_COVER, winter * holdsSnow(falls)); }
/** 这里的雪积了多少，0 到 1。 */
float whiteAt(vec2 falls, vec2 lm, float winter) { return fallen(falls, winter) * keeps(lm); }
/** 这个地方下的是雨（x）还是雪（y），0 到 1。place 是以人为原点的位置。 */
vec2 fallsAt(vec3 place) {
    vec3 from = MAP_FROM;
    if (from.z < 0.5) return vec2((1.0 - rain_snow) * (1.0 - rain_dry), rain_snow);
    vec2 p = place.xz / 4.0 + from.xy, f = fract(p);
    ivec2 c = ivec2(floor(p));
    f = f * f * (3.0 - 2.0 * f);
    // 四格一格一格地加：雨、雪，和是不是在玻璃屋顶下面（天光一样亮，可是淋不到）。一起取出来再混的话占的寄存器多一倍
    float high = (place.y + cameraPosition.y + 1.5) / 255.0;
    vec3 sum = vec3(0.0), a = texelFetch(weather_map, c & 63, 0).rgb;
    sum += vec3(a.rg, step(high, a.b)) * ((1.0 - f.x) * (1.0 - f.y));
    a = texelFetch(weather_map, (c + ivec2(1, 0)) & 63, 0).rgb;
    sum += vec3(a.rg, step(high, a.b)) * (f.x * (1.0 - f.y));
    a = texelFetch(weather_map, (c + ivec2(0, 1)) & 63, 0).rgb;
    sum += vec3(a.rg, step(high, a.b)) * ((1.0 - f.x) * f.y);
    a = texelFetch(weather_map, (c + ivec2(1, 1)) & 63, 0).rgb;
    sum += vec3(a.rg, step(high, a.b)) * (f.x * f.y);
    float close = 1.0 - smoothstep(104.0, 124.0, max(abs(place.x), abs(place.z)));              // 图只有 256 格宽，再远就按脚下的
    return mix(vec2((1.0 - rain_snow) * (1.0 - rain_dry), rain_snow), sum.xy * (1.0 - smoothstep(0.35, 0.65, sum.z)), close);
}

/** 雨雪天的天色要调亮多少倍，菜单里“雨天变暗”是 100% 时不变。地面、云、雾的亮度都从天色来，只改天色就全跟着变。早晚少调一些；夜里下雨本来就不比平时暗，不管。 */
float rainBright(Rain r, float sunHigh) { return RAIN_DARK == 1.0 ? 1.0 : pow(mix(mix(mix(1.8, 2.5, r.size), 2.9, r.storm), 1.75, max(r.snow, r.dry)), (1.0 - RAIN_DARK) * smoothstep(-0.12, 0.35, sunHigh)); }
/** 刮沙尘时天发黄。tone 是这种天气天空的颜色。 */
vec3 sandSky(vec3 tone, Rain r) { return SANDSTORM > 0.0 ? mix(tone, vec3(1.30, 0.955, 0.56), min(SANDSTORM * 0.8, 1.0) * r.dry) : tone; }

/** 雨点打在水面和地上的样子。照着方块贴图的像素画，一格是十六分之一块，一步一步地跳；每一滴溅多大、多快、缺哪几格都不一样。
    much 是雨有多密，most 是最多溅开几格（水面上散得开，硬地上只有一小点）。返回 xy 水面往哪边歪，z 这一格溅起多少水花。 */
vec3 drips(vec2 p, float much, float most) {
    if (RAIN_RIPPLES <= 0.0) return vec3(0.0);
    const float STEPS = 9.0;
    vec3 sum = vec3(0.0);
    vec2 at = floor(p * 16.0);
    for (int i = 0; i < 3; i++) {
        float room = i == 0 ? 19.0 : i == 1 ? 13.0 : 8.0;                                        // 隔这么多格最多一滴。三层大小不同、互相错开，看不出排列
        vec2 q = at + float(i) * vec2(7.0, 11.0), c = floor(q / room);
        float h = hash12(c + float(i) * 31.7 + 3.1), when = frameTimeCounter * mix(1.0, 2.6, h) + h * 61.0, n = floor(when), age = floor((when - n) * STEPS) / STEPS;
        vec2 seed = c + vec2(n * 17.0, n * 5.0 + float(i) * 23.0);
        if (hash12(seed) > much) continue;                                                      // 这一格这一次没有雨点
        float big = hash12(seed + 1.7), reach = min(mix(1.4, room * 0.5 - 1.0, big * big), most);            // 小的多，大的少
        vec2 o = q - floor((c + 0.5) * room + (vec2(hash12(seed + 4.1), hash12(seed + 8.3)) - 0.5) * (room - 2.0 * reach - 1.0));
        float d = length(o);
        if (abs(d - reach * sqrt(age + 0.04)) > 0.60) continue;
        if (hash12(o + seed + 0.5) < age * mix(0.55, 1.25, hash12(seed + 2.9))) continue;               // 越往外散，断得越多
        float power = (1.0 - age) * mix(0.50, 1.0, big);
        sum += vec3(d > 0.5 ? o / d * power : vec2(0.0), power);
    }
    return sum * RAIN_RIPPLES;
}

/** 雨雪让空气多浑浊，给 fogAt 用。大雨、大雪天远处白茫茫的；雨停了，水汽还要过一会儿才散。 */
float rainHaze(Rain r) { return (r.falling * 0.72 + r.gather * r.gather * 0.28) * mix(mix(0.40, 2.30, r.size * r.size), mix(1.10, 3.20, r.size), r.snow) * (1.0 - r.dry) + r.gather * r.dry * 0.30; }
#endif
