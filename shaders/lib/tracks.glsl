// 踩过、趟过的地方：脚印、水里的波纹、草给谁让路。都是配套模组记在一张图上的，没装它就什么也没有
#ifndef TRACKS_READY
#define TRACKS_READY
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
    return snow ? mix(vec3(1.0), vec3(0.54, 0.66, 0.81), some) * mix(vec3(1.0), vec3(0.86, 0.90, 0.95), more) : mix(vec3(1.0), vec3(0.54, 0.46, 0.36), some) * mix(vec3(1.0), vec3(0.90, 0.86, 0.79), more);
}

#if FOOTPRINTS > 0
/** 这一小格踩得多深，从 0 到 1。刚踩的那一下是由浅到深压下去的；放久了从四个角往里塌，一圈圈缩小，最后剩中间一小块。 */
float trodden(ivec2 px, float y, int now) {
    ivec4 t = ivec4(texelFetch(tracks, px & 1023, 0) * 255.0 + 0.5);
    if (t.a < 128 || abs(mod(y * 2.0 - float(t.b) + 128.0, 256.0) - 128.0) > 1.3) return 0.0;               // 高低对不上的，是楼上、洞里踩的
    float age = float(now - (t.r << 8 | t.g) & 65535), old = age / TRACK_LIFE, first = 0.34 + 0.19 * float(t.a & 3);
    return float(t.a >> 2 & 31) / 31.0 * (1.0 - 0.45 * old) * (1.0 - smoothstep(first, first + 0.08, old)) * min(0.35 + age * 0.22, 1.0);
}
/** 脚印。eye 往眼睛去，light 往太阳去，most 是踩得最重时陷下去几小格，glow 是这种地面有多透光：雪的坑壁里会透出光来，影子不会全黑。
    深的坑照真的高低算坑壁和影子；浅的地方按每一小格的坡度给明暗，朝太阳的一边亮，背着的一边暗，像素画里的凹痕就是这么画的，远看也清楚。 */
Pit pitAt(vec3 place, vec3 eye, vec3 light, float most, float glow) {
    Pit pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
#ifdef TRACKS_GIVEN
    if (tracksAt.z < 0) return pit;
    int now = tracksAt.z;
    ivec2 base = tracksAt.xy;
#else
    if (!tracked()) return pit;
    int now = trackInfo(0).r << 8 | trackInfo(0).g;
    ivec2 base = trackBase() * 16;
#endif
    vec2 at = (place.xz + fract(cameraPosition.xz)) * 16.0;
    ivec2 c = ivec2(floor(at));
    float y = place.y + cameraPosition.y, low = trodden(c + base, y, now) * most;
    if (low < 0.04) return pit;
    // 一小格一小格地走，每一格是一个方坑，坑壁是直的
    vec2 go = -eye.xz / max(eye.y, 0.12), ray = light.xz / max(light.y, 0.06);                    // 视线每深入一小格、阳光每升高一小格，横着走几小格
    go = mix(go, vec2(1e-4), vec2(lessThan(abs(go), vec2(1e-4))));
    ray = mix(ray, vec2(1e-4), vec2(lessThan(abs(ray), vec2(1e-4))));
    vec2 dirs = sign(go), next = (vec2(c) + max(dirs, 0.0) - at) / go, more = abs(1.0 / go);
    float z = low, step_ = 0.0;                                                                 // step_ 是碰到的坑壁有多高
    vec3 wall = vec3(0.0);
    for (int i = 0; i < 12; i++) {
        float leave = min(next.x, next.y);
        if (low <= leave) { z = low; break; }                                                  // 碰到坑底
        bool side = next.x < next.y;
        ivec2 to = c + (side ? ivec2(dirs.x, 0) : ivec2(0, dirs.y));
        float deeper = trodden(to + base, y, now) * most;
        z = leave;
        if (deeper < z) { wall = side ? vec3(-dirs.x, 0.0, 0.0) : vec3(0.0, 0.0, -dirs.y); step_ = low - deeper; break; }              // 碰到坑壁
        c = to;
        low = deeper;
        if (side) next.x += more.x; else next.y += more.y;
    }
    vec2 here = clamp(at + go * z, vec2(c) + 0.001, vec2(c) + 0.999);
    pit.deep = low;
    pit.shift = (here - at) / 16.0;
    vec4 round_ = vec4(trodden(c + base + ivec2(1, 0), y, now), trodden(c + base - ivec2(1, 0), y, now), trodden(c + base + ivec2(0, 1), y, now), trodden(c + base - ivec2(0, 1), y, now)) * most;                 // 四邻有多深
    vec3 slope = normalize(vec3(round_.x - round_.y, 1.7, round_.z - round_.w));
    float steep = smoothstep(0.7, 1.7, step_);                                                  // 矮矮一级台阶不当墙看，不然是一圈圈的细黑线
    pit.n = normalize(mix(slope, wall, steep));
    if (dot(light, pit.n) <= 0.0) pit.lit = 0.0;
    else if (light.y > 0.02) {                                                               // 往太阳走，还没出坑就碰到坑壁的，晒不到
        dirs = sign(ray); next = (vec2(c) + max(dirs, 0.0) - here) / ray; more = abs(1.0 / ray);
        ivec2 to = c;
        for (int i = 0; i < 8; i++) {
            float up = min(next.x, next.y);
            if (up >= z) break;
            if (next.x < next.y) { to.x += int(dirs.x); next.x += more.x; } else { to.y += int(dirs.y); next.y += more.y; }
            pit.lit = min(pit.lit, 1.0 - smoothstep(0.25, 1.0, z - up - trodden(to + base, y, now) * most));                       // 只高出一点点的，挡不了多少光
            if (pit.lit <= 0.0) break;
        }
    }
    vec4 shut = clamp((vec4(z) - round_) * 0.5, 0.0, 1.0);                                       // 挨着坑壁的格子暗，角上最暗
    pit.open = 1.0 - 0.12 * dot(shut, vec4(1.0)) - 0.06 * min(z, 3.0) - 0.16 * steep * saturate(z / max(low, 0.5));
    pit.lit = max(pit.lit, glow);
    pit.n = normalize(pit.n + vec3(0.0, glow * 0.8, 0.0));
    return pit;
}
#endif

// ---------- 雪面 ----------

uniform sampler2D snow_map;             // 雪面，一个像素管一小格，32 格一轮，tools/textures.py 画的。红是雪先盖哪里、后盖哪里，绿蓝是往东往南斜多少，透明度是深浅
vec4 flakes(ivec2 cell) { return texelFetch(snow_map, cell & 511, 0); }
ivec2 snowCell(vec3 place) { return ivec2(floor((place.xz + fract(cameraPosition.xz)) * 16.0)) + (ivec2(floor(cameraPosition.xz)) & 31) * 16; }
/** 雪面往哪边斜：往东、往南走一小格低几小格。 */
vec2 rollAt(vec4 f) { return (f.gb * 2.55 - 1.28) * SNOW_RELIEF; }
/** 雪有没有盖到这一小格：大于 0 是盖着的，越大离雪边越远。level 是雪盖到了哪，每一小格有自己的门槛。 */
float overAt(float own, float level) { return level - 0.76 * own + 0.012; }
/** 雪边上这一小格比雪面低几小格。露出来的地面低一整层；最边上的雪薄，往里先高出一截，再厚起来。 */
float edgeAt(float over, float thick) { return over < 0.0 ? thick : thick * (0.35 * smoothstep(0.17, 0.03, over) + 0.30 * step(over, 0.02)); }

#ifdef NOISE_READY
/** 雪盖到了哪，见 overAt。white 是积了多少；大片大片的有先有后。 */
float levelAt(vec2 p, float white) { return white * 1.15 - textureLod(noisetex, p / 97.0, 0.0).b * 0.24; }
/** 光影盖上去的雪，边上看得出厚度：露出一截侧面，在旁边的地上投下影子。p 是这一小格在世界里的位置，thick 是雪比地面高出几小格。on 返回这里有没有雪，grain 是这一小格的深浅。 */
Pit snowAt(vec3 place, vec3 eye, vec3 light, vec2 p, float white, float thick, out float on, out float grain) {
    Pit pit = Pit(0.0, vec3(0.0, 1.0, 0.0), 1.0, 1.0, vec2(0.0));
    ivec2 c = snowCell(place);
    vec4 f = flakes(c);
    vec2 roll = rollAt(f);
    float level = levelAt(p, white), over = overAt(f.r, level);
    on = 1.0;
    grain = f.a;
    if (over > 0.20) {                                                                          // 雪地中间，绝大多数地方到这里就算完了
        pit.n = normalize(vec3(roll.x, 0.8, roll.y));
        return pit;
    }
    vec2 lift = vec2(levelAt(p + vec2(0.25, 0.0), white), levelAt(p + vec2(0.0, 0.25), white)) * 0.25 - level * 0.25;               // 往旁边走一格，level 变多少。不算这个，相邻两格对不上，雪边会碎成一条条的
    vec2 at = fract((place.xz + fract(cameraPosition.xz)) * 16.0), go = -eye.xz / max(eye.y, 0.12), ray = light.xz / max(light.y, 0.06);
    go = mix(go, vec2(1e-4), vec2(lessThan(abs(go), vec2(1e-4))));
    ray = mix(ray, vec2(1e-4), vec2(lessThan(abs(ray), vec2(1e-4))));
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
        f = flakes(c + to);
        float own = overAt(f.r, level + dot(lift, vec2(to))) + (on > 0.5 ? 0.002 : -0.002), deeper = edgeAt(own, thick);              // 正好压在界线上的，跟着眼前这一格算，不然两格各说各的，碎成一片小点
        z = leave;
        grain = f.a;
        if (deeper < z) { if (on < 0.5) wall = side ? vec3(-dirs.x, 0.0, 0.0) : vec3(0.0, 0.0, -dirs.y); on = max(on, step(0.0, own)); break; }              // 碰到的是雪的侧面
        on = step(0.0, own);
        d = to;
        low = deeper;
        if (side) next.x += more.x; else next.y += more.y;
    }
    level += dot(lift, vec2(d));
    vec4 round_ = vec4(edgeAt(overAt(flakes(c + d + ivec2(1, 0)).r, level + lift.x), thick), edgeAt(overAt(flakes(c + d - ivec2(1, 0)).r, level - lift.x), thick), edgeAt(overAt(flakes(c + d + ivec2(0, 1)).r, level + lift.y), thick), edgeAt(overAt(flakes(c + d - ivec2(0, 1)).r, level - lift.y), thick));                 // 四邻有多低
    bool upright = dot(wall, wall) > 0.5;
    pit.n = upright ? wall : normalize(vec3((round_.x - round_.y) / 1.3 + roll.x / 0.8, 1.0, (round_.z - round_.w) / 1.3 + roll.y / 0.8));
    if (on > 0.5 && dot(light, pit.n) <= 0.0) pit.lit = 0.0;
    else if (light.y > 0.02) {                                                                  // 往太阳走，被旁边的雪挡住的晒不到
        vec2 here = clamp(at + go * z, vec2(d) + 0.001, vec2(d) + 0.999);
        dirs = sign(ray); next = (vec2(d) + max(dirs, 0.0) - here) / ray; more = abs(1.0 / ray);
        for (int i = 0; i < 6; i++) {
            float up = min(next.x, next.y);
            if (up >= z) break;
            if (next.x < next.y) { d.x += int(dirs.x); next.x += more.x; level += lift.x * dirs.x; } else { d.y += int(dirs.y); next.y += more.y; level += lift.y * dirs.y; }
            pit.lit = min(pit.lit, 1.0 - smoothstep(0.25, 1.0, z - up - edgeAt(overAt(flakes(c + d).r, level), thick)));
            if (pit.lit <= 0.0) break;
        }
    }
    pit.open = 1.0 - 0.12 * dot(clamp((vec4(z) - round_) * 0.5, 0.0, 1.0), vec4(1.0)) - 0.06 * z - (upright ? 0.16 * saturate(z / thick) : 0.0);
    pit.lit = max(pit.lit, 0.20 * on);                                                          // 雪透光，影子里不会全黑
    if (on > 0.5) pit.n = normalize(pit.n + vec3(0.0, 0.16, 0.0));
    return pit;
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
