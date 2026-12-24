// 现在的天气。游戏自己只有“下雨”和“打雷”两个开关，几秒钟就到头；慢慢聚拢、慢慢散开、雨有多大，在 shaders.properties 的“天气”那一段里算好。
// 配套模组再补上光影自己看不到的：周围每一处下的是雨还是雪，还有单机时快要下雨了。没装它就只按脚下这一格来
#ifndef WEATHER_READY
#define WEATHER_READY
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
float shaded(float front) { return front >= 2.0 && front < 4.0 ? smoothstep(0.24, 0.62, front - 2.0) : smoothstep(0.16, 0.50, mod(front, 2.0)); }
Rain rainNow() {
    float soon = helped() ? texelFetch(weather_map, ivec2(0, 64), 0).r : 0.0;           // 快要下了，云先过来
    Rain r;
    r.size = rain_size;
    r.storm = rain_storm * (1.0 - rain_snow) * (1.0 - rain_dry);
    r.size = max(r.size, r.storm * 0.9);
    r.snow = rain_snow;
    r.dry = rain_dry;
    if (rainStrength < rain_gather && soon < 0.01) r.front = 2.0 + max(1.0 + log2(max(rain_gather, 1e-3)) / 6.0, 0.0);              // rain_gather 每过一会儿减半，取对数就是匀速的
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
    const float LOW = CLOUD_HEIGHT + DAY_LOW;
    return 1.0 - smoothstep(LOW, LOW + 0.7 * CLOUD_THICKNESS * DAY_THICK, cameraPosition.y + 30.0);
#else
    return 1.0;
#endif
}

/** 这个地方下的是雨（x）还是雪（y），0 到 1。place 是以人为原点的位置。 */
vec2 fallsAt(vec3 place) {
    if (!helped()) return vec2((1.0 - rain_snow) * (1.0 - rain_dry), rain_snow);
    // 光影拿到的坐标在很远的地方会整块挪开，挪的都是 16 的倍数，和模组报的真坐标一比就知道挪了多少
    vec2 told = floor(texelFetch(weather_map, ivec2(1, 64), 0).rg * 255.0 + 0.5), moved = floor((told - mod(floor(cameraPosition.xz), 256.0)) / 16.0 + 0.5) * 16.0;
    vec2 p = (place.xz + cameraPosition.xz + moved) / 4.0 - 0.5, f = fract(p);
    ivec2 c = ivec2(floor(p));
    f = f * f * (3.0 - 2.0 * f);
    vec3 a = texelFetch(weather_map, c & 63, 0).rgb, b = texelFetch(weather_map, (c + ivec2(1, 0)) & 63, 0).rgb, d = texelFetch(weather_map, (c + ivec2(0, 1)) & 63, 0).rgb, e = texelFetch(weather_map, (c + ivec2(1, 1)) & 63, 0).rgb;
    vec4 roof = step(vec4(place.y + cameraPosition.y + 1.5), vec4(a.b, b.b, d.b, e.b) * 255.0);            // 在玻璃屋顶下面：天光一样亮，可是淋不到
    float dry = smoothstep(0.35, 0.65, mix(mix(roof.x, roof.y, f.x), mix(roof.z, roof.w, f.x), f.y));
    float close = 1.0 - smoothstep(104.0, 124.0, max(abs(place.x), abs(place.z)));              // 图只有 256 格宽，再远就按脚下的
    return mix(vec2((1.0 - rain_snow) * (1.0 - rain_dry), rain_snow), mix(mix(a.rg, b.rg, f.x), mix(d.rg, e.rg, f.x), f.y) * (1.0 - dry), close);
}

/** 雨点在水面上打出的一圈圈涟漪：水面往哪边歪，和圈上有多亮。much 是雨有多密。 */
vec3 drips(vec2 p, float much) {
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        vec2 q = p * (i == 0 ? 1.1 : 1.9) + float(i) * 13.7, c = floor(q), f = q - c;
        float when = frameTimeCounter * (i == 0 ? 1.1 : 1.6) + hash12(c + 3.1) * 7.0, n = floor(when), t = when - n;
        if (hash12(c + n * 17.0) > much) continue;                                             // 这一格这一次没有雨点
        vec2 to = f - 0.25 - 0.5 * vec2(hash12(c + n * 5.0 + 0.7), hash12(c + n * 9.0 + 4.3));
        float d = length(to), far = d - t * 0.42;
        float ring = sin(far * 44.0) * smoothstep(0.12, 0.0, abs(far)) * (1.0 - t) * smoothstep(0.50, 0.38, d);
        sum += vec3(to / max(d, 1e-3) * ring, max(ring, 0.0));
    }
    return sum;
}

/** 雨雪让空气多浑浊，给 fogAt 用。大雨、大雪天远处白茫茫的；雨停了，水汽还要过一会儿才散。 */
float rainHaze(Rain r) { return (r.falling * 0.72 + r.gather * r.gather * 0.28) * mix(mix(0.40, 2.30, r.size * r.size), mix(1.10, 3.20, r.size), r.snow) * (1.0 - r.dry) + r.gather * r.dry * 0.30; }
#endif
