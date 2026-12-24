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
/* RENDERTARGETS: 3,4,10 */
layout(location = 0) out vec4 cloud;
layout(location = 1) out vec4 extra;            // 角落变暗、光柱、线性深度
layout(location = 2) out vec4 tint;             // 阳光一路上穿过的染色玻璃

#if defined COLORED_LIGHT && defined GLASS_LIGHT
#include "/lib/voxel.glsl"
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
    float amount = smoothstep(-0.10, -0.28, sunDir.y) * (1.0 - rain_gather) * smoothstep(0.03, 0.22, dir.y);
#if AURORA == 1
    amount *= step(0.74, hash12(vec2(float(worldDay) * 3.17 + 0.5, 7.3)));                       // 大约四晚有一晚
#endif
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
    return seen ? mix(old, now, mix(0.17, 0.38, saturate(length((was - uv) * vec2(viewWidth, viewHeight)) * 0.1))) : now;
#else
    return none;
#endif
}

void main() {
    float noise = ign(gl_FragCoord.xy, frameCounter);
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
    } else extra.z = 9999.0;
    if (all(lessThan(gl_FragCoord.xy, vec2(1.0)))) extra.w = float(frameCounter & 1023);        // 告诉半透明物体：这一帧的光照已经算过了
}
