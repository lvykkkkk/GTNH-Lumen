// 写实的云。整片云当成一座会算距离的云山：立体图里每一格记着离云面还有多远，视线在外面一大步一大步迈，到了云面才细走。
// 大样子（哪里堆起来、堆多高、最大的鼓包）由 heaps.csh 算进立体图，dusk.csh 再算每一格晒不晒得到太阳；画的时候再雕上两组小鼓包。鼓包鼓多高跟着它自己多宽走，所以远看近看都是一团套一团。
// 长度都是格，跟着云朵大小 PUFF 一起放大缩小。高度从云底 CLOUD_LOW 量起
uniform sampler3D lumps;               // 三层圆鼓包，越靠近鼓包尖越大，一圈里最大的有 4 个
const float RING = 33600.0 * PUFF;                                                                   // 花纹一圈多大，别的花纹都是它的几分之一：风向固定时，一小时正好吹过整圈，计时归零那一下才接得上
const float PUFFY = RING / (4.0 * floor(8.0 / HEAP_SCALE + 0.5)), PUFFY2 = RING / (4.0 * floor(32.0 / HEAP_SCALE + 0.5)), PUFFY3 = RING / (4.0 * floor(256.0 / HEAP_SCALE + 0.5));                          // 三组鼓包里最大的各有多宽。平常是一圈的 32、128、1024 分之一；调了鼓包大小，也得凑成整数份
const ivec3 HEAPS = ivec3(256, 32, 256);
const float HEAP_CELL = 96.0 * sqrt(PUFF) * (CLOUD_RANGE == 0 ? 0.6 : CLOUD_RANGE == 2 ? 1.5 : 1.0), HEAP_FAR = HEAP_CELL * 118.0;            // 立体图横着一格多宽；最远画到哪
const float HEAP_THICK = PUFF * CLOUD_THICKNESS / 140.0 * DAY_THICK / DAY_SIZE;
const float LEAST_SUN = 0.30;                                                                         // 算云挡云的时候，太阳最低只算到这么高：真按贴着地平线算，满天的云互相挡住，谁也染不上金色
uniform sampler3D cloud_at;            // 红：离云面还有多远，云里面是正的；绿：鼓包往哪边歪
uniform sampler3D dusk_at;             // 红：朝太阳还隔着多厚的云；绿：头顶上还压着多厚的云

/** 这种云能堆多高。 */
float heapTall(float kind, Weather w) { return mix(620.0, 2750.0, kind) * HEAP_THICK * mix(1.0, 0.36, smoothstep(0.20, 0.95, cloudCover(w))); }
const float STORM_TALL = 3800.0 * HEAP_THICK * STORM_HEIGHT, LENS_TALL = 1900.0 * HEAP_THICK;                         // 雷雨云多高；荚状云最高到哪
/** 立体图竖着一层多高：跟着这会儿最高的云走，薄的云才也分得出层次。 */
float heapStep(Weather w) {
    float top = max(heapTall(min(w.kind + 0.25, 1.0), w), 230.0);
    return max(max(top, mix(top, STORM_TALL, smoothstep(0.0, 0.15, w.storm))), mix(top, LENS_TALL, smoothstep(0.0, 0.15, w.lens))) * 0.0390;
}
/** 立体图里的位置。q 是跟着云走的坐标，up 是离云底多高。 */
vec3 heapSpot(vec2 q, float up, float step_) {
    q = fract(q / (HEAP_CELL * 256.0)) * 256.0 + 1.0;
    return vec3(q.x / 258.0, (up / step_ + 1.5) / 32.0, q.y / 258.0);                                 // 最下面留一层半在云底以下
}
vec3 shadeWay(vec3 L) { return normalize(vec3(L.x, max(L.y, LEAST_SUN), L.z)); }
/** 离云面 d，这一点前后 s 格有几成在云里。 */
float part(float d, float s) { return clamp(d / (s * 0.75) + 0.42, 0.0, 1.0); }
/** 挡在这个地方和太阳之间的云有多厚。 */
float heapOver(vec3 p, vec3 lightDir, Weather w) {
    float step_ = heapStep(w), least = CLOUD_LOW + 0.5 * step_;
    p.y += w.drop;
    if (p.y < least) p += lightDir * ((least - p.y) / max(lightDir.y, 0.05));
    if (p.y > CLOUD_LOW + step_ * 30.0) return 0.0;
    return textureLod(dusk_at, heapSpot(p.xz + carried(), p.y - CLOUD_LOW, step_), 0.0).r;
}

/** 云在地上的影子，0 是完全挡住。太阳低的时候慢慢淡掉：四周都是大云，真照着算，早晚就一直晒不到太阳了。 */
float cloudShadow(vec3 worldPos, vec3 lightDir) {
#ifdef CLOUD_SHADOWS
    if (lightDir.y < 0.08) return 1.0;
    Weather w = weatherNow();
    return 1.0 - min(mix(0.72, 0.96, overcast(w)) * CLOUD_SHADOW_DARK, 0.97) * (1.0 - exp(-heapOver(worldPos, lightDir, w) / (150.0 * PUFF * CLOUD_SHADOW_SOFT))) * smoothstep(0.08, 0.42, lightDir.y);
#else
    return 1.0;
#endif
}
/** 从这个地方朝太阳看过去，有没有云挡着，1 是没有。 */
float cloudGap(vec3 p, vec3 lightDir) { return exp(-heapOver(p, lightDir, weatherNow()) / (90.0 * PUFF)); }
/** 从人这里看太阳，有没有云挡着，1 是没有（dusk.csh 每帧算一次）。 */
#include "/lib/notes.glsl"
float sunSeen() { return uintBitsToFloat(texelFetch(notes_at, ivec2(SUN_NOTE, 0), 0).r); }

float heapPit;                         // 刚才那一点在鼓包之间的缝里（0）还是在鼓包上（1）
// 鼓包在云身上往哪边翻：自动是往上、略微顺风。鼓多高也能调
const float CLIMB = BILLOW_WAY == 0 ? 0.9 : BILLOW_WAY == 1 ? 1.0 : BILLOW_WAY == 2 ? -1.0 : 0.0, SLIP = BILLOW_WAY == 0 ? 0.30 : BILLOW_WAY == 3 ? 1.0 : BILLOW_WAY == 4 ? -1.0 : 0.0, SWELLING = (0.40 + 0.60 * CLOUD_BILLOW) * HEAP_MIDDLE;
/** 一圈有 size 格的鼓包，一小时翻 turns 圈，到现在挪到了哪。 */
vec3 billowed(float turns) { vec2 w = windborne(WIND_LOW, SLIP * turns * CHANGE); return vec3(w.x, blown(vec3(0.0, abs(CLIMB) * turns, 0.0) * CHANGE).y * -sign(CLIMB), w.y); }
vec3 rolled0, rolled1, rolled2;                       // 三组鼓包这会儿各翻到了哪，cloudMarch 开头算一次，不用每一步都算
/** 在大样子上雕鼓包，返回离云面多远。at 是跟着云走的位置，y 从云底量起；f 是立体图里这一点的两个数；close 是要雕多细：0 只雕大的，1 加上小的，近处的到 2，再加一层最碎的；lift 是云底抬高了多少。 */
float heapSkin(vec3 at, vec2 f, float close, float rough, float lift) {
    float up = at.y - lift, sleek = saturate(-(f.g + 0.7) / 3.3);                                     // 荚状云、雷雨云摊开的顶是光滑的，立体图里第二个数减了 4 当记号
    f.g = max(f.g, -0.7) * (1.0 - sleek); rough *= 1.0 - sleek;
    at += vec3(230.0, 110.0, -210.0) * PUFF * f.g;                                                    // 先把位置搅一搅，鼓包才不是一颗颗一样的珠子
    float b = textureLod(lumps, (at / (4.0 * PUFFY2) + rolled0).zxy + 0.3, 0.0).r;
    heapPit = mix(b, 0.60, sleek);
    float d = f.r + (b - 0.56) * mix(0.45, 1.0, smoothstep(0.0, 300.0 * PUFF, up)) * (0.80 + 0.70 * f.g) * PUFFY2 * 1.05 * SWELLING * mix(0.55, 1.0, rough) * (1.0 - 0.92 * sleek);
    if (close > 0.0 && d > -20.0 * PUFF) {
        float c = textureLod(lumps, (at / (4.0 * PUFFY3) + rolled1).yzx, 0.0).r;
        d += (c - 0.55) * PUFFY3 * 1.15 * rough;
        if (close > 1.0 && d > -6.0 * PUFF) {
            float e = textureLod(lumps, (at / (0.8 * PUFFY3) + rolled2).xzy + 0.6, 0.0).r;
            d += (e - 0.55) * PUFFY3 * 0.26 * rough * (close - 1.0);
            heapPit = mix(heapPit, c * 0.65 + e * 0.35, 0.42 * (close - 1.0) * rough);                      // 离得近，小鼓包之间的缝也要看得见
        }
    }
    float level_ = up * 0.9 + (b - 0.5) * 40.0 * PUFF * HEAP_FLOOR * min(rough * rough, 2.56), k = clamp(0.5 + 0.5 * (level_ - d) / (60.0 * PUFF), 0.0, 1.0);                     // 云底是平的
    return mix(level_, d, k) - 60.0 * PUFF * k * (1.0 - k) * 0.5;
}

float cloudSeen = -1.0;                 // 上一次画的那条视线，看见的云大约在多远；-1 是没有云
/** 返回云的颜色和背后还能透过来多少光。eye 是人在哪，limit 是最远看到哪（前面有地面时）。 */
vec4 cloudMarch(vec3 eye, vec3 dir, float limit, vec3 lightDir, vec3 light, vec3 ambientTop, vec3 ambientLow, float noise) {
    const float ROUND = 840000.0, BUMP = max(0.45 * PUFFY2 * SWELLING, PUFFY3), PACE = pow(12.0 / float(CLOUD_STEPS), 0.7), SOLID = CLOUD_DENSITY * CLOUD_DENSITY * DAY_DENSE * sqrt(min(DAY_DENSE, 1.0)), STOPS = 0.045 * SOLID / PUFF, THIN = clamp(1.0 / sqrt(SOLID), 1.0, 5.0);             // 地面往下弯，远处的云底才贴得到地平线（两倍的半径）；小鼓包最多往外鼓多少；一步多长；走一格挡住多少光；淡淡的云要走很深才看得出来，步子大一些
    const float DARK = CLOUD_SHADE * DAY_SHADE / PUFF;
    Weather sky = weatherNow();
    float soft = saturate(sky.bags + sky.waves + sky.calm + 0.45 * sky.scud), full_ = min(CLOUD_DETAIL * DAY_DETAIL, max(CLOUD_DETAIL, 1.6)), rough = full_ * (1.0 - 0.62 * (1.0 - turning(sky)) * saturate(sky.bags + mix(1.0, 0.45, sky.scud) * sky.waves + sky.calm));                // 看明暗用的；身上有多碎：大雨的云边上是碎的；正在变天时，露出来的侧面、裂开的云底和晴天的云一样满是鼓包
    float hang = UNDER * UNDERSIDE * (27.0 * sky.bags + SEA * sky.waves + 26.0 * sky.scud), lift = 0.0, fold = 0.0;                                  // 云底的起伏最多有多深；这里抬高了多少，里面多少是细皱纹
    eye.y += sky.drop - CLOUD_LOW;                                                                    // 从云底量起
    vec3 gloom = exp(-vec3(0.49, 0.43, 0.32) * sky.dark);
    light *= gloom.x; ambientTop *= gloom.y; ambientLow *= gloom.z;
    float step_ = heapStep(sky), least_ = -2.0 - 21.0 * PUFF * HEAP_FLOOR * min(rough * rough, 2.56), roof = step_ * 29.5, t = 0.0;
    if (eye.y < least_) t = 2.0 * (least_ - eye.y) / (dir.y + sqrt(max(dir.y * dir.y + 4.0 * (least_ - eye.y) / ROUND, 1e-9)));                            // 走到云底要多远。地面是弯的，平着看过去也够得着
    else if (eye.y > roof) { float s = dir.y * dir.y + 4.0 * (roof - eye.y) / ROUND; if (dir.y >= 0.0 || s <= 0.0) t = 1e9; else t = 2.0 * (roof - eye.y) / (dir.y - sqrt(s)); }
    cloudSeen = -1.0;
    rolled0 = billowed(12.0); rolled1 = billowed(110.0); rolled2 = billowed(500.0);
    float flat_ = max(length(dir.xz), 0.25), end = min(HEAP_FAR / flat_, limit), through = 1.0, near = 0.0, weight = 0.0, mu = dot(dir, lightDir), first = 0.55 + 0.45 * noise;
    vec4 aim_ = aimed(lightDir);
    vec3 sum = vec3(0.0), lit = vec3(0.0), toSun = shadeWay(aim_.xyz);
    vec2 drift = eye.xz + carried();
    // 三种光：直着穿过来的，越靠近太阳越亮；在云里撞过几次的，软一些；撞了很多次的，哪边看都一样
    vec3 phase = vec3(mix(phaseMie(mu, 0.72), phaseMie(mu, -0.15), 0.35), mix(phaseMie(mu, 0.25), 0.0796, 0.5), 0.0796) * 12.566;
    if (CLOUD_GLOW != 1.0) phase.xy += (CLOUD_GLOW - 1.0) * (CLOUD_GLOW < 1.0 ? vec2(1.0) : vec2(1.5, 2.2)) * max(phase.xy - 1.07, 0.0);
    phase *= vec3(1.04, 0.72 * mix(1.0, CLOUD_SCATTER, 0.35), 0.145 * CLOUD_SCATTER);
    int age = 0;                                                                                      // 上一次算的光已经用了几步
    float slope_ = -1e9, jump = 0.0, was = 0.0;                                                                      // 上一步迈了多远，那时离云面多远
    for (int i = 0; i < 160; i++) {
        if (t >= end) break;
        vec3 p = vec3(drift.x + dir.x * t, eye.y + dir.y * t + t * t / ROUND, drift.y + dir.z * t);
        float rise = dir.y + 2.0 * t / ROUND;
        if (rise > 0.0 ? p.y > roof : p.y < least_) break;
        float least = (2.2 * PUFF + t * 0.0032) * PACE;                                               // 最小的一步，近处的走得细才不糊
        vec2 f = textureLod(cloud_at, heapSpot(p.xz, p.y, step_), 0.0).rg;
        if (f.r < -BUMP) { jump = max((-f.r - BUMP) * 1.15 + 12.0 * PUFF, least * 1.5) * mix(0.85, 1.0, noise); was = f.r; t += jump; continue; }
        bool under = hang > 0.1 && p.y < 1.2 * hang + 40.0 && through > 0.6;                          // 满天厚云的底面。钻进去以后就看不见起伏了，接着用刚才的
        if (under) { lift = cloudLift(p.xz - carried(), sky); fold = 0.0; }
        float close = smoothstep(2600.0, 900.0, t), d = heapSkin(p, f, t < 10000.0 ? 1.0 + close : 0.0, rough, lift);
        if (under && t < 1900.0 && d > -12.0 * UNDER) { fold = cloudWrinkles(p.xz - carried(), sky) * (1.0 - smoothstep(500.0, 1900.0, t)); d = min(d, (p.y - lift - fold) * 0.9); }
        if (d <= 0.0) { jump = max(min(-d * 1.20, 45.0 * PUFF + t * 0.008), least) * first; was = d; t += jump; continue; }             // 一步别太大，雷雨云摊开的顶很薄，会一脚迈过去
        if (jump > 1.6 * least) { float back = jump * d / (d - was) * (1.0 - 0.25 * noise); t -= back; jump = d > 4.0 * least + 10.0 * PUFF ? jump - back : 0.0; continue; }                         // 迈过了头，退回到云面上。落得深的（变天时的云墙太陡）一次退不够，接着退，不然看见的是云肚子里一片光面
        first = 1.0;
        float den = smoothstep(0.0, (2.0 * PUFF + 1.3 * least) * HEAP_EDGE, d) * mix(0.12, 1.0, smoothstep(-BUMP, -0.25 * BUMP, f.r)) * smoothstep(12.0, 12.0 + 138.0 * min(PUFF, 1.0), t);              // 离大云远的零碎小块是淡淡的；人在云里时，贴脸的淡掉
        float go = min(least * THIN * mix(1.0, 3.0, 1.0 - through) * mix(0.8, 1.2, noise), end - t + 0.01), stop = 1.0 - exp(-den * go * STOPS * (1.0 + 3000.0 / (t + 250.0)));                 // 近处的云更实，边才清楚
        if (stop > 0.002) {
            if (age == 0) {
                // 朝太阳还隔着多厚的云：近的两步照出小鼓包的亮面和背阴，再远的查立体图里算好的，几千格外的山头投下来的影子也在里面
                float pit = smoothstep(0.05, 0.75, heapPit);
                vec3 p1 = p + toSun * (52.0 * PUFF), p2 = p + toSun * (170.0 * PUFF * aim_.w), s2 = heapSpot(p2.xz, p2.y, step_);
                vec2 f1 = textureLod(cloud_at, heapSpot(p1.xz, p1.y, step_), 0.0).rg, f2 = textureLod(dusk_at, s2, 0.0).rg;
                float a1 = 0.7, a2 = 0.7;                                                             // 满天厚云里晒不到太阳，近处这两步不用查
                if (soft < 0.5) { a1 = part(heapSkin(p + toSun * (mix(17.0, 9.0, close) * PUFF), mix(f, f1, mix(0.33, 0.17, close)), 1.0 + close, rough, lift), mix(17.0, 9.0, close) * PUFF); a2 = part(heapSkin(p1, f1, 0.0, rough, lift), 56.0 * PUFF); }
                float a3 = part(textureLod(cloud_at, s2, 0.0).r, 110.0 * PUFF);
                float small = (a1 * mix(14.0, 22.0, close) + a2 * 46.0 + a3 * 80.0) * PUFF, big = f2.r;
                float dim = mix(mix(mix(0.42, 0.34, close), 1.0, smoothstep(0.0, mix(24.0, 12.0, close) * PUFF + 6.0 * least, d)), 1.0, smoothstep(0.55, 0.98, mu));                 // 稀的地方暗，一团团才分得开；迎着太阳看时正相反，边上最亮
                if (CLOUD_RIM != 1.0) dim = max(mix(1.0, dim, CLOUD_RIM), 0.05);
                lit = light * dot(phase, vec3(exp(-(small + big) * 0.020 * DARK), exp(-(small * 0.0075 + big * 0.0032) * DARK), exp(-(small + big) * 0.0011 * DARK))) * dim;
                float open_ = exp(-f2.g * 0.0016 / PUFF);
                vec3 around_ = (mix(ambientLow, ambientTop, open_) + ambientTop * 0.45) * vec3(0.90, 1.0, 1.14);
                around_ = mix(vec3(luma(around_)), around_, mix(0.45, 1.0, open_));                         // 厚云底下的光来回撞过很多次，不那么蓝
                if (soft > 0.01) {                                                                    // 厚云的底面：缝里薄，透下来的光多；太阳低的时候从旁边照过来，圆包朝太阳的那面亮
                    float deep = saturate(lift / max(hang, 0.1)), base = soft * (1.0 - smoothstep(1.2 * hang + 40.0, 2.0 * hang + 160.0, p.y)), rise = 0.0;
                    vec2 xz = p.xz - carried();
                    if (under && base > 0.01 && slope_ < -1e8) {                                      // 起伏的图要查好几张，一条视线只在头一次碰到云底时算：看得见的就是最外面那层
                        slope_ = 0.0;
                        if (hang > 0.1) slope_ = (cloudLift(xz + lightDir.xz * (8.0 * UNDER), sky) - lift) * 0.12 / UNDER;
                        if (fold > 0.0) slope_ += (cloudWrinkles(xz + lightDir.xz * (3.0 * UNDER), sky) - fold) * 0.07 / UNDER;
                    }
                    rise = max(slope_, 0.0);
                    around_ = mix(around_, mix(ambientLow, ambientTop, 0.40) * mix(mix(2.60, 6.20, sky.calm), mix(1.55, 4.40, pow(deep, 1.4)), saturate((sky.bags + sky.waves + 0.5 * sky.scud) * 1.8)), base);
                    lit += light * base * saturate(rise) * (0.10 + 0.50 * smoothstep(0.60, 0.05, lightDir.y));
                }
                lit += around_ * mix(mix(0.72, 0.61, close), mix(1.12, 1.19, close), pit) * mix(0.82, 1.0 - 0.12 * a1 - 0.24 * a2, aim_.w);
            }
            age = age == 0 && through < 0.75 ? 1 : 0;                                                 // 看得见的主要是最外面那层，再往里隔一步算一次
            sum += lit * (stop * through);
            near += t * stop * through; weight += stop * through;
            through *= 1.0 - stop;
        }
        t += go; jump = 0.0;
        if (through < 0.10) { sum /= 1.0 - through; near /= 1.0 - through; weight /= 1.0 - through; through = 0.0; break; }
    }
    if (weight > 0.001) {
        cloudSeen = near / weight;
        float high = max(cloudSeen * dir.y / (HEAP_FAR * 0.45), 0.001), air = cloudSeen * (1.0 - exp(-high)) / high;                                       // 越往高处空气越干净，云塔的顶比底下清楚
        float fade = exp(-pow(air * CLOUD_FADE / (HEAP_FAR * mix(0.84, 0.22, sky.murk)), 1.6)) * smoothstep(HEAP_FAR, HEAP_FAR * 0.84, cloudSeen * flat_);                        // 远处的云融进天空
        sum *= fade; through = mix(1.0, through, fade);
    }
    return vec4(sum * CLOUD_BRIGHTNESS * DAY_LIGHT, through);
}
