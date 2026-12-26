// 踩过、趟过的地方：脚印、水里的波纹、草给谁让路。都是配套模组记在一张图上的，没装它就什么也没有
#ifndef TRACKS_READY
#define TRACKS_READY
#ifdef COLORED_LIGHT
#define SNOW_EDGES                      // 雪在边上怎么收：要靠彩色灯光记下的格子，才知道旁边哪里有雪、有方块
#endif
uniform sampler2D tracks;               // 1024×1025。上面一格管十六分之一块，绕着用，记脚印：红绿是什么时候踩的，蓝是地面多高，透明度是踩得多深；最底下多出来的一行放别的数
bool tracked() { return textureSize(tracks, 0) == ivec2(1024, 1025); }
ivec4 trackInfo(int i) { return ivec4(texelFetch(tracks, ivec2(i, 1024), 0) * 255.0 + 0.5); }
/** 镜头那一格的真坐标，除以 256 的余数。光影拿到的坐标在很远的地方会整块挪开，挪的都是 16 的倍数，和模组报的真坐标一比就知道挪了多少。 */
ivec2 trackBase() {
    ivec2 cam = ivec2(floor(cameraPosition.xz)), off = trackInfo(1).rg - (cam & 255);
    return (cam & 255) + ivec2(floor(vec2(off) / 16.0 + 0.5)) * 16 & 255;
}
/** 从 b（图上记的位置：透明度、红是东西，绿、蓝是南北）到 a 有多远，256 格一轮。 */
vec2 trackAway(vec2 a, ivec4 b) { vec2 o = a - vec2(b.a * 256 + b.r, b.g * 256 + b.b) / 256.0; return o - 256.0 * floor(o / 256.0 + 0.5); }

const float TRACK_LIFE = 12000.0;        // 脚印留多久，和模组的 Tracks 一样

/** 从地面上这一点往脚印里、雪里看，视线最后碰到的那一小格。 */
struct Pit {
    float deep;                         // 脚印把它踩下去几小格，0 是没有脚印
    vec3 n;                             // 碰到的那一面朝哪边
    float lit, open;                    // 太阳照不照得到；抬头看得见多少天
    vec2 shift;                         // 视线在坑里又往前走了多远（格），颜色要从那里取
};
/** 踩过的地方是什么颜色：刚陷下去一点的淡，越深越重。沙子自己花，浅的也得重一点才看得出。 */
vec3 troddenTint(float deep, bool snow) {
    float some = smoothstep(0.0, snow ? 0.9 : 0.6, deep), more = smoothstep(0.6, 2.8, deep);
    return snow ? mix(vec3(1.0), vec3(0.59, 0.655, 0.755), some) * mix(vec3(1.0), vec3(0.875, 0.90, 0.93), more) : mix(vec3(1.0), vec3(0.54, 0.46, 0.36), some) * mix(vec3(1.0), vec3(0.90, 0.86, 0.79), more);
}

#if FOOTPRINTS > 0
/** 这一小格踩得多深，从 0 到 1。刚踩的那一下是由浅到深压下去的；放久了从四个角往里塌，一圈圈缩小，最后剩中间一小块。 */
float trodden(ivec2 px, float y, int now) {
    ivec4 t = ivec4(texelFetch(tracks, px & 1023, 0) * 255.0 + 0.5);
    if (t.a < 128 || abs(mod(y * 2.0 - float(t.b) + 128.0, 256.0) - 128.0) > 1.3) return 0.0;               // 高低对不上的，是楼上、洞里踩的
    float age = float(now - (t.r << 8 | t.g) & 65535), old = age / TRACK_LIFE, first = 0.34 + 0.19 * float(t.a & 3);
    return float(t.a >> 2 & 31) / 31.0 * (1.0 - 0.45 * old) * (1.0 - smoothstep(first, first + 0.08, old)) * min(0.35 + age * 0.22, 1.0);
}
/** 视线在脚印里碰到了哪里。分成两半算：先往坑里看，再看照不照得到太阳。两半各用各的数，不会挤在一起，显卡才放得开。 */
struct Hole {
    ivec2 px;                           // 碰到的那一小格，图上的位置
    vec2 go, next;                      // 往东西、往南北走一小格，视线深入多少（带正负）；深入多少时，碰到这两个方向上的下一格
    float low, z, step_;                // 那一格有多深，0 是没有脚印；碰到的地方有多深；碰到的坑壁有多高
    int side;                           // 碰到的是坑底（0），还是往东西走碰到的坑壁（1）、往南北走碰到的（2）
};
/** 往坑里看。base 是图上的零点，now 是现在几点，most 是踩得最重时陷下去几小格。一小格一小格地走，每一格是一个方坑，坑壁是直的。 */
Hole holeAt(vec3 place, vec3 eye, float most, ivec2 base, int now) {
    vec2 at = (place.xz + fract(cameraPosition.xz)) * 16.0;
    float y = place.y + cameraPosition.y;
    Hole h = Hole(ivec2(floor(at)) + base, vec2(1.0), vec2(0.0), 0.0, 0.0, 0.0, 0);
    h.low = trodden(h.px, y, now) * most;
    if (h.low < 0.04) h.low = 0.0;
    else {
        h.go = -eye.xz / max(eye.y, 0.12);
        h.go = 1.0 / mix(h.go, vec2(1e-4), vec2(lessThan(abs(h.go), vec2(1e-4))));
        at -= floor(at);
        h.next = abs(h.go) * mix(at, 1.0 - at, vec2(greaterThan(h.go, vec2(0.0))));
        for (int i = 0; i < 12; i++) {
            h.z = min(h.next.x, h.next.y);
            if (h.low <= h.z) { h.z = h.low; break; }                                          // 碰到坑底
            h.side = h.next.x < h.next.y ? 1 : 2;
            ivec2 to = h.px;
            if (h.side == 1) to.x += h.go.x > 0.0 ? 1 : -1; else to.y += h.go.y > 0.0 ? 1 : -1;
            float deeper = trodden(to, y, now) * most;
            if (deeper < h.z) { h.step_ = h.low - deeper; break; }                              // 碰到坑壁
            h.px = to;
            h.low = deeper;
            if (h.side == 1) h.next.x += abs(h.go.x); else h.next.y += abs(h.go.y);
            h.side = 0;
        }
    }
    return h;
}
#ifndef PIT_SUN
#define PIT_SUN sun                     // 太阳在哪边。现算得出来的程序（地形）自己定义它，免得前面一直留着
#endif
/** 坑里的那一处是什么样子。y 是地面多高，sun 往太阳去，glow 是这种地面有多透光：雪的坑壁里会透出光来，影子不会全黑。
    深的坑照真的高低算坑壁和影子；浅的地方按每一小格的坡度给明暗，朝太阳的一边亮，背着的一边暗，像素画里的凹痕就是这么画的，远看也清楚。 */
Pit pitIn(Hole h, float y, vec3 sun, float most, float glow, int now) {
    Pit pit = Pit(h.low, vec3(0.0, 1.0, 0.0), 1.0, 1.0, (h.z / h.go - 0.002 * vec2(h.side == 1, h.side == 2) * sign(h.go)) / 16.0);              // 碰到坑壁的，退回来一丝，别取到坑外面那一格
    vec4 round_ = vec4(trodden(h.px + ivec2(1, 0), y, now), trodden(h.px - ivec2(1, 0), y, now), trodden(h.px + ivec2(0, 1), y, now), trodden(h.px - ivec2(0, 1), y, now)) * most;                 // 四邻有多深
    float steep = smoothstep(0.7, 1.7, h.step_);                                                // 矮矮一级台阶不当墙看，不然是一圈圈的细黑线
    pit.n = normalize(vec3(round_.x - round_.y, 1.7, round_.z - round_.w));
    if (h.side > 0) pit.n = normalize(mix(pit.n, h.side == 1 ? vec3(h.go.x > 0.0 ? -1.0 : 1.0, 0.0, 0.0) : vec3(0.0, 0.0, h.go.y > 0.0 ? -1.0 : 1.0), steep));
    pit.open = 1.0 - 0.12 * dot(clamp((vec4(h.z) - round_) * 0.5, 0.0, 1.0), vec4(1.0)) - 0.06 * min(h.z, 3.0) - 0.16 * steep * saturate(h.z / max(h.low, 0.5));                 // 挨着坑壁的格子暗，角上最暗
    vec3 light = PIT_SUN;
    if (dot(light, pit.n) <= 0.0) pit.lit = 0.0;
    else if (light.y > 0.02) {                                                               // 往太阳走，还没出坑就碰到坑壁的，晒不到
        vec2 ray = light.xz / max(light.y, 0.06), at = clamp((h.next - h.z) / abs(h.go), 0.001, 0.999);                 // 阳光每升高一小格，横着走几小格；离前面的边还有多远
        ray = 1.0 / mix(ray, vec2(1e-4), vec2(lessThan(abs(ray), vec2(1e-4))));
        h.next = abs(ray) * mix(1.0 - at, at, vec2(greaterThan(h.go * ray, vec2(0.0))));
        for (int i = 0; i < 8; i++) {
            float up = min(h.next.x, h.next.y);
            if (up >= h.z) break;
            if (h.next.x < h.next.y) { h.px.x += ray.x > 0.0 ? 1 : -1; h.next.x += abs(ray.x); } else { h.px.y += ray.y > 0.0 ? 1 : -1; h.next.y += abs(ray.y); }
            pit.lit = min(pit.lit, 1.0 - smoothstep(0.25, 1.0, h.z - up - trodden(h.px, y, now) * most));                       // 只高出一点点的，挡不了多少光
            if (pit.lit <= 0.0) break;
        }
    }
    pit.lit = max(pit.lit, glow);
    pit.n = normalize(pit.n + vec3(0.0, glow * 0.8, 0.0));
    return pit;
}
/** 图上的零点（xy）和现在几点（z），没装配套模组就是 -1。 */
ivec3 tracksNow() {
#ifdef TRACKS_GIVEN
    return tracksAt;
#else
    return tracked() ? ivec3(trackBase() * 16, trackInfo(0).r << 8 | trackInfo(0).g) : ivec3(0, 0, -1);
#endif
}
/** 脚印。eye 往眼睛去，其他的见 holeAt、pitIn。 */
Pit pitAt(vec3 place, vec3 eye, vec3 light, float most, float glow) {
    ivec3 now = tracksNow();
    if (now.z >= 0) {
        Hole h = holeAt(place, eye, most, now.xy, now.z);
        if (h.low > 0.0) return pitIn(h, place.y + cameraPosition.y, light, most, glow, now.z);
    }
    return Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
}
#endif

// ---------- 雪面 ----------

uniform sampler2D snow_map;             // 雪面，一个像素管一小格，32 格一轮，tools/textures.py 画的。红是挂着的、堆着的一团团有多厚，绿蓝是往东往南斜多少，透明度是深浅
uniform sampler2D snow_cover;           // 雪先盖哪里、后盖哪里，小的先盖。64 格一轮，里面没有小岛、小洞，所以雪边上不会有脱离出来的碎块
vec4 flakes(ivec2 cell) { return texelFetch(snow_map, cell & 511, 0); }
float ownAt(ivec2 cell) { return texelFetch(snow_cover, cell & 1023, 0).r; }
ivec2 snowCell(vec3 place) { return ivec2(floor((place.xz + fract(cameraPosition.xz)) * 16.0)) + (ivec2(floor(cameraPosition.xz)) & 127) * 16; }
/** 雪面往哪边斜：往东、往南走一小格低几小格。 */
vec2 rollAt(vec4 f) { return (f.gb * 2.55 - 1.28) * SNOW_RELIEF; }
/** 雪有没有盖到这一小格：大于 0 是盖着的，越大离雪边越远。level 是雪盖到了哪，每一小格有自己的门槛。 */
float overAt(float own, float level) { return level - own + 0.012; }
/** 雪边上这一小格比雪面低几小格。露出来的地面低一整层；最边上的雪薄，往里先高出一截，再厚起来。 */
float edgeAt(float over, float thick) { return over < 0.0 ? thick : thick * (0.35 * smoothstep(0.090, 0.016, over) + 0.30 * step(over, 0.011)); }

#ifdef NOISE_READY
/** 雪盖到了哪，见 overAt。white 是积了多少。几百格远近稍微有点先后，那张图 64 格一轮才看不出来；不能更急，不然两张花纹会切出小碎块。 */
float levelAt(vec2 p, float white) { return white * 1.15 - (textureLod(noisetex, p / 409.0, 0.0).b - 0.45) * 0.04; }
#endif

#if defined SNOW_EDGES && defined NOISE_READY
// 雪的边。这个面旁边哪里有雪，terrain.vsh 每个面查一次，记成几位数 hint，像素里照着画就行：
//   侧面：1 是顶上盖着原版的薄雪，2 是跟前的地上有，4 是跟前的铺在树叶上、厚两小格；顶上没有时，8 是往西（北）那格顶上有，16 是往东（南）那格有；32 是跟前有地面，64 是顶上露天，光影画的积雪用
//   没盖薄雪的树叶顶面：从西北角起一行行数，周围九格哪几格有
//   薄雪自己的顶面：1 西、2 东、4 北、8 南，哪几边是悬空的
/** 雪从方块边上挂下来几小格，一团一团的，长的短的慢慢接过去。一格长一格短的话像梳子齿。 */
float hangOf(vec4 f) { return 1.0 + floor(4.4 * smoothstep(0.62, 0.27, f.r) + 0.4 * f.a); }
/** 雪在墙脚堆了几小格高。连成一条，断断续续的像撒了一地碎渣。 */
float heapOf(vec4 f) { return 1.0 + floor(2.0 * smoothstep(0.56, 0.28, f.r) + 0.2 * f.a); }
const int LUMP = 5;                     // 挂着的、堆着的，花纹比雪地上的密这么多倍：一团五六格宽
/** 一团团的雪往两边圆过去：顺着边走，雪往哪边变薄，就往哪边斜。 */
float plump(ivec2 c, ivec2 along) { return clamp((flakes(c + along * LUMP).r - flakes(c - along * LUMP).r) * 3.0, -0.5, 0.5); }
/** 光影画的积雪在这一小格有多厚，小于 0 就是没有。和 light.fsh 算的一样，顶上盖到哪，边上才挂到哪。 */
float coverAt(vec3 place, ivec2 cell, float white, float level) { return overAt(ownAt(cell), white > 0.0 ? max(level, levelAt((floor((place + cameraPosition).xz * 16.0) + 0.5) / 16.0, white)) : level); }
/** 侧面的这一小格在从下往上数第几行（0 到 15）。往下挪一丝，正好在最上沿的才不会算到楼上去。 */
float rowAt(vec3 place) { return floor(fract(place.y + fract(cameraPosition.y) - 3e-5) * 16.0); }
/** 侧面的这一小格有没有雪。x：1 有；-1 没有，但紧挨着雪的下沿，在雪的影子里；0 没有。有的话，y、z 是雪面往上、顺着边各斜多少。
    place 以人为原点，n 是这个面朝哪边，white 是这里积了多少光影画的雪，thick 是顶上那层薄雪自己就有厚度（树叶上的）。 */
vec3 drapeAt(vec3 place, vec3 n, int hint, float white, bool thick) {
    float row = rowAt(place);
    bool hang = row > 8.5;                                                                     // 上半截看挂下来的，下半截看堆起来的；中间几行挂不到也堆不到
    if (row > 4.5 && !hang || (hint & (hang ? 25 : 2)) == 0 && (white <= 0.0 || (hint & (hang ? 64 : 32)) == 0)) return vec3(0.0);
    ivec2 along = abs(n.x) > 0.5 ? ivec2(0, 1) : ivec2(1, 0), c = snowCell(hang ? place - n * 0.03 : place + n * 0.03);          // 顶上取边上那一格，墙脚取墙跟前那一格，拐角两边才接得上
    ivec2 lump = c * LUMP + int(floor(place.y + fract(cameraPosition.y) - 3e-5) + floor(cameraPosition.y)) * (hang ? ivec2(37, 91) : ivec2(53, 17));
    vec4 f = flakes(lump);
    float own = hang ? hangOf(f) : heapOf(f), over = -1.0;
    if ((hint & (hang ? 1 : 2)) == 0) {                                                        // 没有挨着薄雪：旁边那格的漫过来多少、光影画的积了多厚，就挂多少、堆多少，越薄越短
        if ((hint & 24) != 0 && hang) {
            float at = (float((along.x > 0 ? c.x : c.y) & 15) + 0.5) / 16.0;
            over = 0.73 - 0.58 * min((hint & 8) != 0 ? at : 1.0, (hint & 16) != 0 ? 1.0 - at : 1.0);
        }
        over = coverAt(place - n * (hang ? 0.03 : -0.03), c, !hang || (hint & 64) != 0 ? white : 0.0, over);
        own = over < 0.0 ? 0.0 : min(own, floor(over * 26.0) + (hang ? 1.0 : 0.0));
    }
    own *= smoothstep(62.0, 46.0, length(place));                                              // 太远的地方没有记下哪里有雪，慢慢收短，走近时不会一下子冒出来
    float up;
    if (hang) {
        float down = 15.0 - row;
        if (down >= own) return vec3(down < own + 1.0 && own > 1.0 ? -1.0 : 0.0, 0.0, 0.0);
        up = thick && (hint & 1) != 0 ? 0.12 : down < 0.5 ? 1.1 : down < 1.5 ? 0.55 : 0.12;     // 上沿往上弯，和顶面接得圆
        if (down > max(own - 1.5, 0.5)) up = min(up, -0.30);                                   // 下沿往里收，看得出是一团团挂着的
    } else {
        float base = (hint & 4) != 0 ? 2.0 : 0.0;
        if (own <= 0.0 || row >= own + base) return vec3(0.0);
        up = row > own + base - 1.5 ? 1.3 : 0.8;
    }
    return vec3(1.0, up, plump(lump, along));
}
/** 没盖薄雪的树叶顶面：旁边的雪漫过来一点，和地上的一样（light.fsh 的 spillAt）；光影画的积雪也在这里画，树叶的洞才补得实。 */
bool strayAt(vec3 place, int hint, float white) {
    float away = 1.0;
    if ((hint & 511) != 0) {
        vec2 f = (floor(fract(place.xz + fract(cameraPosition.xz)) * 16.0) + 0.5) / 16.0;
        for (int i = 0; i < 9; i++) {
            if ((hint >> i & 1) == 0) continue;
            vec2 o = vec2(float(i % 3), float(i / 3)) - 1.0;
            away = min(away, length(abs(o) * mix(f, 1.0 - f, step(0.5, o))));                  // 离那一格的雪还有多远
        }
    }
    return coverAt(place, snowCell(place), white, away < 1.0 ? 0.73 - 0.58 * away : -1.0) >= 0.0;
}
/** 雪悬空的边往下弯，不是直角。返回往东、往南斜多少。 */
vec2 rimAt(vec3 place, int hint) {
    vec2 f = floor(fract(place.xz + fract(cameraPosition.xz)) * 16.0) + 0.5;
    float wide = 1.8 + 4.0 * smoothstep(0.25, 0.65, flakes(snowCell(place)).r);                // 弯的地方有宽有窄，不是笔直一条
    vec4 bend = clamp(1.0 - vec4(f.x, 16.0 - f.x, f.y, 16.0 - f.y) / wide, 0.0, 1.0);
    bend *= bend * 1.1 * vec4(ivec4(hint, hint >> 1, hint >> 2, hint >> 3) & 1);
    return vec2(bend.y - bend.x, bend.w - bend.z);
}
#endif

/** 人、动物、船在水里动，荡开的一圈圈波纹。返回 xy 水面往哪边歪，z 浪有多高。place 以人为原点。 */
vec3 wakes(vec3 place) {
    if (WAKE <= 0.0 || !tracked()) return vec3(0.0);
    int count = trackInfo(0).b;
    if (count == 0) return vec3(0.0);
    vec2 here = vec2(trackBase()) + fract(cameraPosition.xz) + place.xz;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < min(count, 24); i++) {
        vec2 o = trackAway(here, trackInfo(64 + 2 * i));
        float far_ = dot(o, o);
        if (far_ > 34.0) continue;
        ivec4 b = trackInfo(65 + 2 * i);
        if (abs(mod(place.y + cameraPosition.y - float(b.a) + 128.0, 256.0) - 128.6) > 1.0) continue;             // 别的高度上的水
        float age = frameTimeCounter - float(b.r << 8 | b.g) / 16.0;
        if (age < -1800.0) age += 3600.0;
        if (age <= 0.0 || age > 3.2) continue;
        float d = sqrt(far_), x = (d - 0.15 - age * 1.45) / (0.15 + age * 0.085);
        if (abs(x) > 3.2) continue;
        float power = float(b.b) / 255.0 * smoothstep(0.0, 0.12, age) * exp(-age * 0.95) * smoothstep(3.2, 2.2, age) / (1.0 + d * 0.22), wrap = exp(-0.5 * x * x) * power;
        sum += vec3(o / max(d, 0.05) * (2.1 * sin(2.1 * x) + x * cos(2.1 * x)) * wrap, cos(2.1 * x) * wrap);
    }
    return sum * WAKE;
}
#endif
