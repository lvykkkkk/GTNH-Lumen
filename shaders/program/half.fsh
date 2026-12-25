#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadow.glsl"
#define WEATHER_GIVEN
#include "/lib/clouds.glsl"
#include "/lib/distant.glsl"
uniform sampler2D depthtex0, colortex1, colortex3, colortex10;
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
uniform vec3 previousCameraPosition;
uniform int isEyeInWater;
uniform float frameTime;
#ifdef CLOUDS
uniform sampler2D colortex12;                    // 上一步画好的荚状云和雷雨云
#endif
#include "/lib/skypast.glsl"
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat in float glassTop, shaftPower, gapHere;
#ifdef LAMP_AIR
flat in float lampPower;
/* RENDERTARGETS: 3,4,10,12 */
layout(location = 3) out vec4 lamps;            // 灯周围发亮的空气。借画大云的那张图放：大云这一步已经读完，用不着了
#else
/* RENDERTARGETS: 3,4,10 */
#endif
layout(location = 0) out vec4 cloud;
layout(location = 1) out vec4 extra;            // 角落变暗、光柱、线性深度
layout(location = 2) out vec4 tint;             // 阳光一路上穿过的染色玻璃

#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
#endif
#ifdef LAMP_AIR
uniform sampler3D glow_at;
/** 灯周围发亮的空气：沿着视线走几步，把路上的彩色灯光加起来。只走到看见的东西为止，墙后面的灯不会透过来。近处步子小，远处大。 */
vec3 lampAir(vec3 dir, float dist, float noise) {
    const float REACH = 36.0;
    float reach = min(dist, REACH);
    int steps = clamp(int(10.0 * sqrt(reach / REACH) + 1.5), 3, 10);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < steps; i++) {
        float x = (float(i) + noise) / float(steps);
        vec3 p = dir * reach * x * sqrt(x);
        if (!nearEnough(p)) break;
        vec3 l = textureLod(glow_at, fract((p + cameraPosition) / vec3(VOX)), 0.0).rgb;
        float m = max(l.r, max(l.g, l.b));
        sum += l * m / ((m + 3.0) * (m + 1.5)) * sqrt(x);                             // 灯跟前太亮的压一压；离灯远了比灯光本身淡得更快，光雾才聚在灯边上，不会满屏发黄
    }
    if (LAMP_SATURATION != 1.0) { float was = luma(sum); sum = pow(sum, vec3(LAMP_SATURATION)); sum *= was / max(luma(sum), 1e-5); }
    sum = mix(sum, vec3(luma(sum)), 0.15) * reach * 1.5 / float(steps) * lampPower;
    return sum / (1.0 + 0.7 * luma(sum));                                              // 一片岩浆、一整排灯也不会糊成一堵墙
}
#endif

#if defined COLORED_LIGHT && defined GLASS_LIGHT
uniform usampler3D voxel_at;
/** 从这一点朝太阳一格一格走过去，把路上的染色玻璃的颜色乘起来。 */
vec3 throughGlass(vec3 world, vec3 to) {
    vec3 p = world + cameraPosition, way = sign(to), pace = 1.0 / max(abs(to), vec3(1e-4)), next = (way * (floor(p) - p) + way * 0.5 + 0.5) * pace, sum = vec3(1.0);
    ivec3 cell = ivec3(floor(p)), hop = ivec3(way), middle = ivec3(floor(cameraPosition));
    uint last = 0u;
    for (int i = 0; i < 36; i++) {
        bvec3 which = lessThanEqual(next, min(next.yzx, next.zxy));
        next += vec3(which) * pace;
        cell += ivec3(which) * hop;
        if (float(cell.y) > glassTop || any(greaterThan(abs(cell - middle), VOX / 2 - 2))) break;          // 已经比所有玻璃都高，后面不会再有了
        uint v = texelFetch(voxel_at, cell & (VOX - 1), 0).r & 0x00FFFFFFu;
        if (v != last && isGlass(v)) sum *= voxelColor(v);           // 连着的同一种玻璃只算一层
        last = v;
    }
    return sum;
}
#endif

float cornerShade(vec3 view, vec3 n, float noise) {
#if AO_SAMPLES > 0
    float reach = 0.85 * AO_RADIUS, radius = reach * gbufferProjection[1].y * 0.5 / max(-view.z, 0.6);
    radius = min(radius, 0.12 * max(AO_RADIUS, 1.0));
    float turn = noise * 6.2831853, sum = 0.0;
    vec2 spin = vec2(cos(turn), sin(turn)), shape = vec2(viewHeight / viewWidth, 1.0);
    int n_ = min(AO_SAMPLES, 4 + int(radius * viewHeight * 0.35));                      // 远处那一圈只有几个像素大，取几次就满了
    for (int i = 0; i < n_; i++) {
        float r = (float(i) + 0.3 + 0.6 * fract(noise * 7.13)) / float(n_);
        vec2 at = uv + spin * shape * r * radius;
        spin = vec2(spin.x * -0.7373689 - spin.y * 0.6754903, spin.x * 0.6754903 + spin.y * -0.7373689);
        vec3 v = viewFromScreen(vec3(at, textureLod(depthtex0, at, 0.0).r)) - view;
        float d2 = dot(v, v);
        sum += max(dot(v, n) - 0.02 - 0.0015 * -view.z, 0.0) / (d2 + 0.03) * saturate(1.0 - d2 / (reach * reach * 1.6));
    }
    return saturate(1.0 - sum * 1.35 * AO_STRENGTH / float(n_));
#else
    return 1.0;
#endif
}

const int CLOSE_STEPS = AO_SAMPLES >= 16 ? 16 : 8;
const float CLOSE_TO = AO_SAMPLES >= 16 ? 80.0 : 40.0, CORNER_TO = AO_SAMPLES >= 16 ? 160.0 : 72.0;            // 做到多远。取样次数调得很高的，也顺便看远一点
/** 从这一点朝太阳走一小段，看画面里有没有东西挡着。影子图里没有生物和箱子，它们的影子靠这个。 */
float nearShadow(vec3 view, vec3 n, float noise) {
#if defined CONTACT_SHADOWS && defined SHADOWS
    vec3 l = mat3(gbufferModelView) * lightDir;
    float z = -view.z;
    if (dot(n, l) < 0.02 || z > CLOSE_TO || dot(lightColor, vec3(1.0)) < 1e-4) return 1.0;
    float reach = 1.5 + z * 0.02, thick = 0.35 + z * 0.025;
    vec3 from = view + n * (0.012 + z * 0.0025);
    for (int i = 0; i < CLOSE_STEPS; i++) {
        float t = (float(i) + noise) / float(CLOSE_STEPS);
        vec3 p = from + l * (reach * t * t + 0.03);
        if (p.z > -0.2) break;
        vec3 s = screenFromView(p);
        if (abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) break;
        float d = textureLod(depthtex0, s.xy, 0.0).r;
        if (d < 0.56) continue;                                         // 手不算
        float gap = viewFromScreen(vec3(s.xy, d)).z - p.z;              // 大于 0：走到东西后面了
        if (gap < 0.02 + z * 0.002 || gap > thick) continue;
        uint what = uint(texelFetch(colortex1, ivec2(s.xy * vec2(viewWidth, viewHeight)), 0).z * 65535.0 + 0.5) & 15u;
        if (what == uint(M_ENTITY)) return max(smoothstep(0.75, 1.0, t), smoothstep(CLOSE_TO * 0.5, CLOSE_TO, z));
    }
#endif
    return 1.0;
}

#ifdef FAR_SHADOWS
/** 影子图管不到的远处，有没有山、树、房子挡着太阳：朝太阳一步步走，步子越来越大，看画面里那个地方是不是有东西挡在前面。画面外的看不到，就当没挡。
    靠近影子图边上的，两种影子慢慢换过来。 */
float farShadow(vec3 view, vec3 world, vec3 n, float noise) {
#ifdef SHADOWS
    vec3 q = shadowSpace(world), l = mat3(gbufferModelView) * lightDir;
    float over = smoothstep(SHADOW_ENDS - 0.10, SHADOW_ENDS, max(abs(q.x), abs(q.y)));
    if (over <= 0.0 || dot(n, l) < 0.0 || dot(lightColor, vec3(1.0)) < 1e-4) return 1.0;
    float z = -view.z, len = 0.6 + z * 0.008, t = len * (0.4 + noise);
    vec3 from = view + n * (0.05 + z * 0.003);
    for (int i = 0; i < 14; i++) {
        vec3 p = from + l * t;
        if (p.z > -near) break;
        vec3 s = screenFromView(p);
        if (abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) break;
        float d = textureLod(depthtex0, s.xy, 0.0).r, front = d < 1.0 ? -viewFromScreen(vec3(s.xy, d)).z : 1e6;
#ifdef DISTANT_HORIZONS
        if (d >= 1.0) front = distantDepth(dhDepthTex0, s.xy);
#endif
        float gap = -p.z - front;                                       // 大于 0：走到东西后面了。隔得太远的不算，多半只是挡住了视线，没挡住太阳
        if (d > 0.56 && gap > 0.05 + z * 0.002 && gap < len * 1.5 + 3.0) return 1.0 - over;
        len *= 1.34;
        t += len;
    }
#endif
    return 1.0;
}
#endif

/** 近处的空气被太阳照亮了多少。查影子图，所以树缝、窗户里照进来的光是一道一道的。 */
float shafts(vec3 dir, float dist, float noise, int steps) {
#if defined LIGHT_SHAFTS && defined SHADOWS
    const float NEAR = 96.0;
    float reach = min(dist, NEAR), sum = 0.0;
    if (lightDir.y > 0.60) steps = min(steps, 4);                                       // 正午的光柱很淡，少取几次
    steps = clamp(int(float(steps) * reach / NEAR + 1.5), 2, steps);                    // 路程短的不用走那么多步，每一步隔多远是一样的
    for (int i = 0; i < steps; i++) {
        float t = reach * pow((float(i) + noise) / float(steps), 1.35);
        vec3 p = shadowSpace(dir * t);
        float lit = max(abs(p.x), abs(p.y)) > 0.97 ? 1.0 : textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5, 0.0);
        sum += lit;
    }
    sum *= (1.0 - exp(-reach * 0.013)) / float(steps);
#ifdef CLOUD_BEAMS
    sum *= gapHere;
#endif
    return sum;
#else
    return 0.0;
#endif
}

#if defined RIPPLE_SHAFTS && defined LIGHT_SHAFTS && defined SHADOWS
#define WATER_BEAMS
/** 水下的光，被水波分成一道一道的。顺着光挪到同一个高度上再查图，同一道光从上到下就是一样亮。平均下来和不分的时候差不多亮。 */
float waterBeams(vec3 dir, float dist, float noise) {
    const int STEPS = SHAFT_STEPS > 8 ? SHAFT_STEPS : 8;
    float reach = min(dist, 30.0), sum = 0.0;                                           // 水下看不远，步子都留给近处
    for (int i = 0; i < STEPS; i++) {
        vec3 p = dir * reach * (float(i) + noise) / float(STEPS), s = shadowSpace(p);
        if (max(abs(s.x), abs(s.y)) < 0.97 && textureLod(shadowtex0HW, shadowDistort(s) * 0.5 + 0.5, 0.0) < 0.5) continue;
        p += cameraPosition;
        vec2 q = p.xz - lightDir.xz / max(lightDir.y, 0.15) * (p.y - 63.0);
        float a = textureLod(noisetex, q / 19.0 + hourly(vec2(150.0, 64.0)), 0.0).b - textureLod(noisetex, q.yx / 23.0 - hourly(vec2(90.0, 128.0)), 0.0).b;
        sum += 0.04 + 5.0 * sqr(1.0 - min(abs(a) * 3.0, 1.0));
    }
    return sum / float(STEPS) * (1.0 - exp(-min(dist, 96.0) * 0.013)) * gapHere;
}
#endif

#ifdef CLOUD_BEAMS
const float NEAR_AIR = 96.0;
/** 远处的空气，从 96 格外一直算到 end 格：看每一段有没有被云挡着太阳。从云缝里漏下来的光，就是这样一道一道的。 */
float farAir(vec3 dir, float end, float noise, int steps) {
    const float HAZE = 0.0010;                                                          // 空气很薄，走上千格才看得出来
    if (dir.y > 0.001) end = min(end, (CLOUD_LOW + 20.0 - eyeHigh(weatherNow())) / dir.y);
    end = min(end, 2600.0);
    if (end <= NEAR_AIR) return 0.0;
    float a = exp(-NEAR_AIR * HAZE), b = exp(-end * HAZE), sum = 0.0;
    for (int i = 0; i < steps; i++) sum += cloudGap(cameraPosition - dir * log(mix(a, b, (float(i) + noise) / float(steps))) / HAZE, lightDir);
    return sum / float(steps) * (a - b);
}
/** 天空那部分的光柱，和云一起叠很多帧，所以每帧几步就够平滑。 */
vec3 beams(vec3 dir, float noise) {
    float mu = dot(dir, lightDir);
    if (mu < -0.25 || dot(lightColor, vec3(1.0)) < 1e-3) return vec3(0.0);                       // 背着太阳的那半边天看不出来，不算
    return lightColor * (shafts(dir, NEAR_AIR, noise, max(SHAFT_STEPS / 4, 2)) + farAir(dir, 1e6, noise, 2)) * dustPhase(mu) * smoothstep(-0.25, 0.15, mu) * shaftPower;
}
#endif

#if AURORA > 0 && !defined OTHER && !defined END && !defined NETHER
/** 极光：很高的地方挂着的一道道光幕。沿着视线走几步，光幕薄，所以下边亮、往上散开。 */
vec3 aurora(vec3 dir, float noise) {
    float amount = auroraNow(sunDir.y) * smoothstep(0.03, 0.22, dir.y);
    if (amount <= 0.0) return vec3(0.0);
    vec3 sum = vec3(0.0);
    const int STEPS = 14;
    float t = frameTimeCounter;                                                          // 每小时归零，所以下面都取整数圈
    for (int i = 0; i < STEPS; i++) {
        float h = (float(i) + noise) / float(STEPS), high = 1.0 + h * 0.62;
        vec2 p = dir.xz / (dir.y + 0.10) * high;
        float bend = textureLod(cloud_noise, vec3(p.x * 0.055 + fract(t * 4.0 / 3600.0), 0.21, p.y * 0.055), 0.0).r;
        float n = textureLod(cloud_noise, vec3(p.x * 0.10 + bend * 0.55, 0.52 + fract(t * 6.0 / 3600.0), p.y * 0.035 + bend * 0.3), 0.0).r;
        float sheet = saturate(1.0 - abs(n - 0.5) * 8.5), ray = 0.30 + 1.05 * smoothstep(0.30, 0.75, textureLod(cloud_noise, vec3(p.x * 1.3 + bend * 2.0, 0.8, p.y * 1.3 + fract(t * 25.0 / 3600.0)), 0.0).g);           // 一根一根竖着的光丝
        float glow = sheet * sheet * sheet * ray * exp(-h * 3.2) * smoothstep(0.0, 0.05, h + 0.02);
#if AURORA_COLOR == 1
        vec3 c = mix(vec3(0.10, 0.95, 0.90), vec3(0.12, 0.30, 1.00), smoothstep(0.0, 0.7, h));
#elif AURORA_COLOR == 2
        vec3 c = mix(vec3(1.00, 0.35, 0.60), vec3(0.62, 0.22, 1.00), smoothstep(0.0, 0.7, h));
#elif AURORA_COLOR == 3
        vec3 c = saturate(abs(fract(bend * 1.8 + h * 0.6 + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0) * 0.9 + 0.1;
#else
        vec3 c = mix(vec3(0.12, 1.00, 0.42), vec3(0.58, 0.20, 0.95), smoothstep(0.05, 0.65, h));
#endif
        sum += c * glow;
    }
    return sum / float(STEPS) * amount * 1.15 * AURORA_BRIGHTNESS;
}
#endif

/** 云、天上的光柱和极光。每帧只补一点，和前面许多帧叠在一起，几步就够干净。被地形挡住的地方不算新的，留着以前的：一露出来就有，水面反射也用得上。
    人飞到云上面时，云会盖住地面，地面上的也算，只算到地面为止（limit）。 */
vec4 clouds(vec2 at, bool open, float limit, float kind) {
    vec4 none = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef SKY_LAYER
    vec3 dir = normalize(worldFromView(viewFromScreen(vec3(at, 1.0))) - gbufferModelViewInverse[3].xyz);
    Weather w = weatherNow();
    if (dir.y < 0.015 && eyeHigh(w) < CLOUD_LOW) return none;
    if (abs(dir.y) < 1e-4) dir.y = 1e-4;                                                  // 站得比云底高，平着看、往下看也有云。正平着看会除以零
    bool seen;
    vec2 was = skyWas(dir, seen);
    vec4 old = seen ? textureLod(colortex3, was, 0.0) : none;
    if (!skySane(old)) { old = none; seen = false; }
#ifdef CLOUDS
    if (seen && aboveClouds(w) && any(greaterThan(abs(textureGather(colortex10, was, 3) - kind), vec4(0.06)))) {                 // 上一帧这里只算到一面墙为止，墙移开了，那份不能接着用
        ivec2 q = ivec2(was * vec2(textureSize(colortex10, 0)));
        if (abs(texelFetch(colortex10, q, 0).a - kind) > 0.06) seen = false;
        else { old = texelFetch(colortex3, q, 0); seen = skySane(old); }                                                        // 在边上：只取对得上的那一格，不和旁边的混
    }
#endif
    bool rest = skyRests();
#ifdef CLOUDS
    if (rest && skyRush()) {                                                               // 变天时，正在化开、合拢的那一圈每帧都算：变得太快，隔格算会看出棋盘一样的印子
        vec2 away_ = (CLOUD_LOW + vec2(10.0, 0.9 * THICK) - eyeHigh(w)) / dir.y;                  // 云有厚度，底和顶各看一眼
        if (away_.x > 0.0 && away_.x < 3000.0) {
            vec2 low = cameraPosition.xz + dir.xz * away_.x, high = cameraPosition.xz + dir.xz * away_.y;
            float even = cloudMap(low).g, a = frontAt(low, w, even), b = frontAt(high, w, even);
            if (max(a, b) > 0.005 && min(a, b) < 0.995) rest = false;
        }
#ifdef BLOCK_CLOUDS
        rest = false;                                                                      // 方块到处都在弹出来、缩回去
#endif
    }
    if (aboveClouds(w) && distance(cameraPosition, previousCameraPosition) > 0.05) rest = false;                            // 贴着云飞，云在画面上挪得快，隔格算边上会有锯齿
#endif
    if (!open || rest && seen) return old;
    float dither = skyDither();
    vec4 now = none;
#ifdef CLOUDS
    vec3 light, top, low;
    cloudLight(dir, sunDir, lightDir, lightColor, skyLight, bounce, light, top, low);
    now = cloudMarch(cameraPosition, dir, limit, lightDir, light, top, low, dither);
    if (max(w.lens, w.storm) > 0.01) { vec4 far = texelFetch(colortex12, ivec2(gl_FragCoord.xy), 0); now = vec4(now.rgb + far.rgb * now.a, now.a * far.a); }          // 大云在这一层后面
#endif
#ifdef CLOUD_BEAMS
    if (limit > 1e8) now.rgb += beams(dir, dither);
#endif
#if AURORA > 0 && !defined OTHER && !defined END && !defined NETHER
    if (limit > 1e8) now.rgb += aurora(dir, dither) * now.a;                               // 极光比云高，被云挡住
#endif
#ifdef BLOCK_CLOUDS
    if (seen) return mix(old, now, 0.65);                                   // 方块云没有噪点，不用叠很多帧，叠多了边上会拖影
#endif
    return seen ? mix(old, now, mix(skyFresh(), 0.44, saturate(length((was - uv) * vec2(viewWidth, viewHeight)) * 0.1))) : now;
#else
    return none;
#endif
}

void main() {
    float noise = ign(gl_FragCoord.xy, frameCounter);
#ifdef CLOUDS
    turnSpot = spotOf(lightDir);
#endif
#ifdef FINE_EFFECTS
    vec4 four = vec4(texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).r);
#else
    vec4 four = textureGather(depthtex0, uv);
#endif
    float depth = min(min(four.x, four.y), min(four.z, four.w));
    bool sky = any(greaterThanEqual(four, vec4(1.0))), away = false;             // 四个像素里有没有天空；是不是 Distant Horizons 画的远景
    vec2 at = uv - jitter() * 0.5;
    vec3 view = viewFromScreen(vec3(at, depth)), world = worldFromView(view);
#ifdef DISTANT_HORIZONS
#ifdef FINE_EFFECTS
    vec4 there = vec4(texelFetch(dhDepthTex0, ivec2(gl_FragCoord.xy), 0).r);
#else
    vec4 there = textureGather(dhDepthTex0, uv);
#endif
    sky = any(greaterThanEqual(min(four, there), vec4(1.0)));
    there.x = min(min(there.x, there.y), min(there.z, there.w));
    if (depth >= 1.0 && there.x < 1.0) { away = true; world = worldFromView(viewFromDistant(vec3(at, there.x))); }
#endif
    float dist = length(world);
    extra = vec4(1.0, 0.0, 0.0, 1.0);
    tint = vec4(1.0);
    bool over = false;
#ifdef CLOUDS
    over = aboveClouds(weatherNow());
#endif
    tint.a = sky ? 1.0 : 0.9 * dist / (dist + 150.0);           // 记下这一格的云算到多远：1 是一直看到天上，小的是到地面为止。合成时、接着用旧画面时都不能混
    cloud = clouds(at, sky || over, sky ? 1e9 : dist, tint.a);
#ifdef CLOUD_BEAMS
    if (depth < 1.0 || away || isEyeInWater == 1)               // 天空的已经在云里面了
#elif defined TWILIGHT
    if (depth < 1.0)                                            // 暮色森林没有太阳，天空里不该有一团光，只留林子里的光柱
#endif
#ifdef WATER_BEAMS
    if (isEyeInWater == 1) extra.y = waterBeams(world / max(dist, 1e-3), depth >= 1.0 ? 1e5 : dist, noise);
    else
#endif
    extra.y = shafts(world / max(dist, 1e-3), depth >= 1.0 ? 1e5 : dist, noise, SHAFT_STEPS);
#ifdef CLOUD_BEAMS
    if (away) extra.y += farAir(world / dist, dist, noise, 3);
#endif
    if (depth < 1.0) {
#ifdef FINE_EFFECTS
        ivec2 px = ivec2(gl_FragCoord.xy);
#else
        // 法线是打包过的，不能让显卡混合相邻像素，取四个里离得最近的那个
        ivec2 px = ivec2(gl_FragCoord.xy) * 2 + (four.w == depth ? ivec2(0, 0) : four.z == depth ? ivec2(1, 0) : four.x == depth ? ivec2(0, 1) : ivec2(1, 1));
#endif
        vec4 skin = texelFetch(colortex1, px, 0);
        vec3 n = octDecode(unpack2(skin.x));
#ifdef WEATHER_READY
        if (rain_white * SNOW_COVER > 0.3 && carvedSide(skin.a) == 2 && unpack2(skin.y).y > 0.945) n = vec3(0.0, 1.0, 0.0);                       // 贴图上的缝被雪填平了
#endif
#if defined COLORED_LIGHT && defined GLASS_LIGHT
        if (world.y + cameraPosition.y < glassTop + 1.0 && dist < 60.0) {
            float a = noise * 6.2831853, r = 0.018 * sqrt(fract(noise * 19.31));                                   // 稍微晃一晃，边缘才不会像刀切的
            vec3 side = normalize(cross(lightDir, vec3(0.0, 0.0, 1.0)));
            tint.rgb = pow(max(throughGlass(world + n * 0.04, normalize(lightDir + (side * cos(a) + cross(side, lightDir) * sin(a)) * r)), vec3(1e-3)), vec3(GLASS_TINT));
        }
#endif
        n = mat3(gbufferModelView) * n;
        extra.x = view.z > -CORNER_TO ? cornerShade(view, n, noise) : 1.0;
        extra.z = -view.z;
        extra.w = nearShadow(view, n, ign(gl_FragCoord.yx + 31.0, frameCounter));
#ifdef FAR_SHADOWS
        extra.w *= farShadow(view, world, n, noise);
#endif
    } else {
        extra.z = 9999.0;
#if defined FAR_SHADOWS && defined DISTANT_HORIZONS
        if (away) {
#ifdef FINE_EFFECTS
            ivec2 px = ivec2(gl_FragCoord.xy);
#else
            ivec2 px = ivec2(gl_FragCoord.xy) * 2 + (there.w == there.x ? ivec2(0, 0) : there.z == there.x ? ivec2(1, 0) : there.y == there.x ? ivec2(1, 1) : ivec2(0, 1));
#endif
            extra.w = farShadow(viewFromDistant(vec3(at, there.x)), world, mat3(gbufferModelView) * octDecode(unpack2(texelFetch(colortex1, px, 0).x)), noise);
        }
#endif
    }
#ifdef LAMP_AIR
    lamps = vec4(isEyeInWater == 0 ? lampAir(world / max(dist, 1e-3), dist, noise) : vec3(0.0), 1.0);
#endif
    if (all(lessThan(gl_FragCoord.xy, vec2(1.0)))) extra.w = float(frameCounter & 1023);        // 告诉半透明物体：这一帧的光照已经算过了
}
