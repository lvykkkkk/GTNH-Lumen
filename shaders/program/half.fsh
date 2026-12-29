#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadow.glsl"
#define WEATHER_GIVEN
#include "/lib/clouds.glsl"
#include "/lib/distant.glsl"
uniform sampler2D depthtex0, colortex1;
uniform int isEyeInWater;
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat in float glassTop, shaftPower, gapHere, hillGap, hills;
#ifdef LAMP_AIR
flat in float lampPower;
/* RENDERTARGETS: 4,10,12 */
layout(location = 2) out vec4 lamps;            // 灯周围发亮的空气。借画大云的那张图放：画云的那一步已经读完，用不着了
#else
/* RENDERTARGETS: 4,10 */
#endif
layout(location = 0) out vec4 extra;            // 角落变暗、光柱、线性深度
layout(location = 1) out vec4 tint;             // 阳光一路上穿过的染色玻璃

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
    float turn = noise * 6.2831853, sum = 0.0, least = 0.02 - 0.0015 * view.z;
    int n_ = min(AO_SAMPLES, 4 + int(radius * viewHeight * 0.35));                      // 远处那一圈只有几个像素大，取几次就满了
    // 每一点都要还原出位置再除好几次。把“离眼睛多远分之一”w 留到最后一起除，一点只除一次；屏幕上挪多少、视线就偏多少，也不用从头还原
    float each = 1.0 / float(n_), go = radius * each, r = go * (0.3 + 0.6 * fract(noise * 7.13));
    vec2 spin = vec2(cos(turn), sin(turn)), shape = vec2(viewHeight / viewWidth, 1.0), wide = 2.0 * vec2(gbufferProjectionInverse[0].x, gbufferProjectionInverse[1].y);
    vec2 ray = uv * wide - 0.5 * wide + gbufferProjectionInverse[3].xy, w_ = vec2(2.0 * gbufferProjectionInverse[2].w, gbufferProjectionInverse[3].w - gbufferProjectionInverse[2].w);
    for (int i = 0; i < n_; i++) {
        vec2 o = spin * shape * r;
        r += go;
        spin = vec2(spin.x * -0.7373689 - spin.y * 0.6754903, spin.x * 0.6754903 + spin.y * -0.7373689);
        float w = textureLod(depthtex0, uv + o, 0.0).r * w_.x + w_.y, w2 = w * w;
        vec3 v = vec3(ray + o * wide, gbufferProjectionInverse[3].z) - view * w;           // 离这一点有多远，乘了 w
        float d2 = dot(v, v);
        sum += max(dot(v, n) * w - least * w2, 0.0) * max(w2 - d2 / (0.85 * AO_RADIUS * 0.85 * AO_RADIUS * 1.6), 0.0) / ((d2 + 0.03 * w2) * w2);
    }
    return saturate(1.0 - sum * 1.35 * AO_STRENGTH * each);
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
    float reach = (1.5 + z * 0.02) * CONTACT_REACH, thick = 0.35 + z * 0.025, thin = 0.02 + z * 0.002;
    vec3 from = view + n * (0.012 + z * 0.0025);
    // 沿着一条直线走，屏幕上的位置除以远近之前也是一条直线：起点和方向各换算一次就行
    vec2 zoom = 0.5 * vec2(gbufferProjection[0].x, gbufferProjection[1].y), skew = 0.5 * gbufferProjection[2].xy - 0.5, at0 = from.xy * zoom + from.z * skew, way = l.xy * zoom + l.z * skew, w_ = vec2(2.0 * gbufferProjectionInverse[2].w, gbufferProjectionInverse[3].w - gbufferProjectionInverse[2].w);
    for (int i = 0; i < CLOSE_STEPS; i++) {
        float t = (float(i) + noise) * (1.0 / float(CLOSE_STEPS)), far_ = reach * t * t + 0.03, pz = from.z + l.z * far_;
        if (pz > -0.2) break;
        vec2 s = (at0 + way * far_) / -pz;
        if (max(abs(s.x - 0.5), abs(s.y - 0.5)) > 0.5) break;
        float d = textureLod(depthtex0, s, 0.0).r, w = d * w_.x + w_.y, gap = gbufferProjectionInverse[3].z - pz * w;                      // 看得见的东西比走到的地方近多少，乘了 w。大于 0：走到东西后面了
        if (d < 0.56 || gap < thin * w || gap > thick * w) continue;                                         // 手不算
        uint what = uint(texelFetch(colortex1, ivec2(s * vec2(viewWidth, viewHeight)), 0).z * 65535.0 + 0.5) & 15u;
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

#include "/lib/beams.glsl"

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
    return sum / float(STEPS) * (1.0 - exp(-min(dist, 96.0) * 0.013)) * gapHere * hillGap;
}
#endif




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
    tint.a = sky ? 1.0 : 0.9 * dist / (dist + 150.0);           // 记下这一格的云算到多远：1 是一直看到天上，小的是到地面为止。合成时、接着用旧画面时都不能混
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
    if (away) extra.y += farAir(world / dist, dist, noise, 3) * airLit(uv, dist, hills);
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
        if (rain_white * SNOW_COVER > 0.3 && carvedSide(skin.a) == 2 && unpack2(skin.y).y > 0.945 || carvedSide(skin.a) == 3) n = vec3(0.0, 1.0, 0.0);                       // 贴图上的缝被雪填平了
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
        extra.w = mix(1.0, nearShadow(view, n, ign(gl_FragCoord.yx + 31.0, frameCounter)), CONTACT_DARK);
#ifdef FAR_SHADOWS
        extra.w *= farShadow(view, world, n, noise);
#endif
    } else {
        extra.z = 9999.0;
#ifdef DISTANT_HORIZONS
        if (away) extra.z = -viewFromDistant(vec3(at, there.x)).z;                              // 合成时按远近挑旁边的格子，远景也要写真的远近，不然山边会取到近处的
#endif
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
#ifdef RIDGES
    if (depth < 1.0 || away) extra.w *= ridgeLit(world);
#endif
#ifdef CLOUD_SHADOWS
    if (!LEAKS && (depth < 1.0 || away)) extra.w *= cloudShadow(world + cameraPosition, lightDir);              // 云影很大片，半分辨率就够，合成时和近处的影子一起取
#endif
    if (all(lessThan(gl_FragCoord.xy, vec2(1.0)))) extra.w = float(frameCounter & 1023);        // 告诉半透明物体：这一帧的光照已经算过了
}
