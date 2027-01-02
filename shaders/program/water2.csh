// 画水第三步：水底颜色、折射、反射、波纹；再加上光柱、粒子，和水下的样子。只跑 pool2 找出来的、有水的小块。
// 人在水里、岩浆里、云上面，或者失明、开着描边的时候，整张画面都由这里画
#include "/lib/common.glsl"
vec2 fragAt;                         // 这个像素在屏幕的哪里，相当于片元着色器里的 gl_FragCoord.xy
#define FRAG_AT fragAt
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#include "/lib/haze.glsl"
#include "/lib/flash.glsl"
#include "/lib/water.glsl"
#include "/lib/planet.glsl"
#include "/lib/tracks.glsl"
#include "/lib/pool.glsl"
layout(local_size_x = 8, local_size_y = 4) in;                      // 一块拆成四组来画：程序很大，32 个像素一组，画完就能换下一组
const vec2 workGroupsRender = vec2(1.02, 1.02);                     // 多派一点点：画面的宽不是 16 的倍数时，四组凑一块还差几组
layout(r11f_g11f_b10f) uniform writeonly image2D pool_img;
uniform sampler2D depthtex0, colortex0, colortex3, colortex4, colortex6, colortex10;
#ifdef IS_ANGELICA_SDLGPU           // DX12 那条路一个着色器最多 16 张贴图，这四张改成按图读，不占名额
layout(rgba16) readonly uniform image2D colorimg1;
layout(rg8) readonly uniform image2D colorimg7;
layout(rgba16f) readonly uniform image2D colorimg8;
layout(r16f) readonly uniform image2D colorimg9;
#define skinMap(p) imageLoad(colorimg1, p)
#define markMap(p) imageLoad(colorimg7, p)
#define airMap(p) imageLoad(colorimg8, p)
#define airFar(p) imageLoad(colorimg9, p)
#else
uniform sampler2D colortex1, colortex7, colortex8, colortex9;
#define skinMap(p) texelFetch(colortex1, p, 0)
#define markMap(p) texelFetch(colortex7, p, 0)
#define airMap(p) texelFetch(colortex8, p, 0)
#define airFar(p) texelFetch(colortex9, p, 0)
#endif
#ifdef LAMP_AIR
uniform sampler2D colortex12;        // 灯周围发亮的空气（half.fsh）
#endif
#ifdef CLOUDS
#include "/lib/cloudmix.glsl"
#endif
uniform int isEyeInWater, moonPhase;
uniform float blindness;
// pool1 算好的，这一帧到处都一样
vec2 uv;
vec3 sunDir, lightDir, lightColor, skyLight, bounce;
float outside, shaftPower, above, haze, drip, gathered;
vec4 flash;
vec3 dive;                           // 潜在水里时，这里的群系水色
float sunny;                         // 云、远处的山有没有挡住太阳，1 是没有

// 水里每走一格，红、绿、蓝各被吃掉多少；看不到底的地方是什么颜色
#if WATER_COLOR == 1            // 深海蓝
const vec3 WATER_LOSE = vec3(0.42, 0.190, 0.085), WATER_TINT = vec3(0.004, 0.022, 0.070);
#elif WATER_COLOR == 2          // 热带浅蓝
const vec3 WATER_LOSE = vec3(0.26, 0.055, 0.038), WATER_TINT = vec3(0.020, 0.105, 0.145);
#elif WATER_COLOR == 3          // 翡翠绿
const vec3 WATER_LOSE = vec3(0.33, 0.070, 0.150), WATER_TINT = vec3(0.010, 0.078, 0.046);
#elif WATER_COLOR == 4          // 原版蓝
const vec3 WATER_LOSE = vec3(0.60, 0.330, 0.095), WATER_TINT = vec3(0.010, 0.046, 0.158);
#elif WATER_COLOR == 5          // 浑浊河水
const vec3 WATER_LOSE = vec3(0.42, 0.480, 0.720), WATER_TINT = vec3(0.058, 0.050, 0.026);
#elif WATER_COLOR == 6          // 自己调的：哪种光调得少，水里就吃得快，深处也越没有它
const vec3 OWN_WATER = vec3(WATER_RED, WATER_GREEN, WATER_BLUE), OWN_LIGHT = OWN_WATER * (OWN_WATER * (OWN_WATER * 0.305306011 + 0.682171111) + 0.012522878);
const vec3 WATER_LOSE = 0.020 - 0.112 * log(max(OWN_LIGHT, vec3(0.004))), WATER_TINT = OWN_LIGHT * 0.145;
#elif defined LIFELIKE          // 现实风格：真的河水，近处透亮，深处是暗暗的灰绿
const vec3 WATER_LOSE = vec3(0.46, 0.185, 0.150), WATER_TINT = vec3(0.013, 0.036, 0.036);
#else                           // 清澈青绿
const vec3 WATER_LOSE = vec3(0.34, 0.115, 0.070), WATER_TINT = vec3(0.012, 0.050, 0.082);
#endif

/** 跟着群系染色。tint 是原版乘在水上的颜色，普通群系是白的，乘了等于没乘。返回深处的颜色（tone）和每走一格吃掉多少光（eat）。 */
void dyeWater(vec3 tint, out vec3 tone, out vec3 eat) {
    tone = WATER_TINT;
    eat = WATER_LOSE;
    if (WATER_BIOME <= 0.0 || tint.r + tint.g + tint.b > 2.999) return;                // 普通群系是白的，下面乘了也不变
    vec3 dye = mix(vec3(luma(tint)), tint, 0.85);                                     // 模组给的常常是纯红、纯绿，照搬就成了荧光色，先收一点
    dye = pow(max(dye / max(max(dye.r, max(dye.g, dye.b)), 0.01), vec3(0.10)), vec3(2.0 * WATER_BIOME));
    tone *= dye;
    tone *= min(sqrt(luma(WATER_TINT) / max(luma(tone), 1e-5)), 3.0);                 // 颜色很深的补一点亮度，不然只是一片黑，看不出颜色
    eat += (1.0 - dye) * 0.26 + (1.0 - min(dye.r, min(dye.g, dye.b))) * 0.07;           // 缺哪种颜色，哪种光就走不远；颜色越重越浑
}

// 水波的坡度，先减好存成图的（tools/textures.py 里的 waves）：往东、往南走 0.09 格矮多少，走 0.30 格矮多少。三张是大、中、细三层波纹
uniform sampler2D wave_big, wave_mid, wave_fine;
/** 水面朝哪边。calm 是平缓的那一份，折射用它：跟着最细的波纹扭的话，水底像油画的笔触，边缘像撕开的纸。 */
vec3 waveNormal(vec2 p, float dist, out vec3 calm) {
    const vec4 REACH = vec4(0.09, 0.09, 0.30, 0.30), BIG = vec4(vec2(0.086418), vec2(0.268406)) * 0.62 * 255.0 / 127.0 / REACH, MID = vec4(vec2(0.210353), vec2(0.566275)) * 0.28 * 255.0 / 127.0 / REACH;
    bool fine = dist < 48.0;                     // 最细的一层远处看不出来
    p /= WAVE_SIZE;
    vec4 d = (textureLod(wave_big, p / 23.0 + hourly(vec2(76.0, 43.0) * WAVE_SPEED), 0.0) - 128.0 / 255.0) * BIG + (textureLod(wave_mid, p.yx / 9.0 - hourly(vec2(122.0, 68.0) * WAVE_SPEED), 0.0) - 128.0 / 255.0) * MID;
    if (fine) d.xy += (textureLod(wave_fine, p / 3.7 + hourly(vec2(-180.0, 216.0) * WAVE_SPEED), 0.0).rg - 128.0 / 255.0) * (0.45079 * 0.10 * 255.0 / 127.0 / 0.09);
    d *= 0.1925 * WATER_WAVES * (1.0 + rain_wind) / (1.0 + dist * 0.018);
    vec3 n = normalize(vec3(d.x, 1.0, d.y));
    calm = fine ? normalize(vec3(d.z, 1.0, d.w)) : n;
    return n;
}

/** 水底的光纹：两层慢慢错开的噪声，差不多相等的地方连成亮线。 */
float ripples(vec2 p) {
    float a = textureLod(noisetex, p / 7.3 + hourly(vec2(76.0, 47.0)), 0.0).b - textureLod(noisetex, p.yx / 8.1 - hourly(vec2(61.0, 86.0)), 0.0).b;
    float b = textureLod(noisetex, p / 3.9 + hourly(vec2(-108.0, 72.0)), 0.0).b - textureLod(noisetex, p.yx / 4.4 + hourly(vec2(72.0, 112.0)), 0.0).b;
    return pow4(1.0 - min(abs(a) * 3.0, 1.0)) * 0.8 + pow4(1.0 - min(abs(b) * 3.0, 1.0)) * 0.4;
}

/** 光纹让这里亮多少倍。亮线之间会变暗，但再强也不会变成黑的。 */
float dapple(vec2 p, float power) { float m = 1.0 + (ripples(p / CAUSTICS_SIZE) - 0.35) * power; return m < 1.0 ? 1.0 / (2.0 - m) : m; }

/** 水后面的实心东西在多深的地方。半分辨率那张图是画水以前存的；取附近四个里最远的，免得近处草叶边上被当成浅水。 */
float solidBehind(vec2 at) {
    vec4 z = textureGather(colortex4, at, 2);
    return max(max(z.x, z.y), max(z.z, z.w));
}

#include "/lib/trace.glsl"
#ifdef DISTANT_HORIZONS
/** 倒影里的远山：近处没找到，就到远景的深度里接着找。 */
float traceDistant(vec3 view, vec3 dir, float noise, vec3 up, float low, out vec2 hit) {
    float len = 24.0, t = len * (0.5 + noise);
    vec2 shake = jitter() * 0.5;
    for (int i = 0; i < 12; i++) {
        vec3 p = view + dir * t, s = screenFromView(p);
        if (p.z > -near || abs(s.x - 0.5) > 0.5 || abs(s.y - 0.5) > 0.5) return 0.0;
        if (-p.z > distantDepth(dhDepthTex0, s.xy + shake) && dot(p * (distantDepth(dhDepthTex0, s.xy + shake) / -p.z), up) > low) {
            float a = t - len, b = t;
            for (int k = 0; k < 4; k++) {
                float m = (a + b) * 0.5;
                s = screenFromView(view + dir * m);
                if (-(view + dir * m).z > distantDepth(dhDepthTex0, s.xy + shake)) b = m; else a = m;
            }
            hit = s.xy + shake;
            vec2 e = min(s.xy, 1.0 - s.xy);
            return smoothstep(0.0, 0.06, min(e.x, e.y * 1.5));
        }
        len *= 1.45;
        t += len;
    }
    return 0.0;
}
#endif

vec3 skyWithClouds(vec3 dir) {
    vec3 c = skyColorAt(colortex6, dir, sunDir) + planetMirror(dir, sunDir, dot(lightDir, sunDir) > 0.0 ? vec3(0.0) : lightColor, moonPhase) * (1.0 - gathered);
#ifdef SKY_LAYER
    // 云在画面里的话，直接借画面里那块云
    vec3 s = screenFromView(mat3(gbufferModelView) * vec3(dir.x, dir.y, dir.z) * 1000.0);
    if (dot(mat3(gbufferModelView) * dir, vec3(0.0, 0.0, -1.0)) > 0.05 && abs(s.x - 0.5) < 0.5 && abs(s.y - 0.5) < 0.5) {
        vec4 cloud = textureLod(colortex3, s.xy, 0.0);
        if (cloud.a < 0.0) cloud = vec4(0.0, 0.0, 0.0, 1.0);              // 被地形挡着、从来没画过的
#ifdef FRESH_CLOUDS
        vec4 front = blocksBehind(s.xy);
        cloud = vec4(cloud.rgb + front.rgb, front.a);
#endif
        c = c * cloud.a + cloud.rgb;
        if (flash.w > 0.004) c += zapCloud(cloud, dir, flash, skyLight);
    }
#endif
    return c;
}

/** 流动的液体一格一个坡度，油面又亮得像镜子，映出来就像铺了一地瓦片。看看前后左右大半格外的油面在哪，把坡度匀开。 */
vec3 evenOut(vec3 world, vec3 n) {
    vec3 at[4];
    for (int i = 0; i < 4; i++) {
        vec2 go = vec2(i == 0 ? 0.7 : i == 1 ? -0.7 : 0.0, i == 2 ? 0.7 : i == 3 ? -0.7 : 0.0);
        vec3 p = world + vec3(go.x, -dot(go, n.xz) / n.y, go.y), v = mat3(gbufferModelView) * (p - gbufferModelViewInverse[3].xyz);              // 顺着这一格的坡度走过去，应该在哪
        at[i] = p;                                                                                       // 出了屏幕、在人背后、被别的东西挡住，都当它一直平着
        if (v.z > -near) continue;
        vec2 s = screenFromView(v).xy, u = s + jitter() * 0.5;
        if (max(abs(u.x - 0.5), abs(u.y - 0.5)) > 0.495) continue;
        ivec2 q_ = ivec2(u * vec2(viewWidth, viewHeight));
        uvec2 skin = uvec2(skinMap(q_).xy * 65535.0 + 0.5);
        if (skin.x >> 8 != 0u || skin.y >> 12 != 0u) continue;                                          // 不是浓稠的液体
        vec3 q = worldFromView(viewFromScreen(vec3(s, texelFetch(depthtex0, q_, 0).r))) - p;
        at[i] += q * smoothstep(0.40, 0.20, abs(dot(q, n))) * smoothstep(2.0, 1.0, dot(q, q));          // 差得越多越不当真，不会一下子跳
    }
    vec3 m = cross(at[2] - at[3], at[0] - at[1]);
    m = dot(m, m) > 1e-6 ? normalize(m) : n;
    return m.y > 0.6 ? normalize(mix(m, n, smoothstep(40.0, 64.0, length(world)))) : n;
}

vec4 corners;                        // 画面四角各有没有被云挡住太阳
bool whole, wakes_;                  // 整张画面都要在这里画；水里有没有东西在动
float hills;                         // 眼前有没有山影，见 ridge.glsl
/** 这一帧到处都一样的数，一个线程读一次就够。 */
void ready() {
    sunDir = poolFrame(0).xyz; outside = poolFrame(0).w;
    lightDir = poolFrame(1).xyz; shaftPower = poolFrame(1).w;
    lightColor = poolFrame(2).rgb; above = poolFrame(2).w;
    skyLight = poolFrame(3).rgb; haze = poolFrame(3).w;
    bounce = poolFrame(4).rgb; drip = poolFrame(4).w;
    flash = poolFrame(5);
    dive = poolFrame(6).rgb; gathered = poolFrame(6).w;
    corners = poolFrame(7);
    whole = poolFrame(8).x > 0.5;
    wakes_ = poolFrame(8).y > 0.5;
    hills = poolFrame(8).z;
}
void paint(ivec2 px) {
    if (markMap(px).g <= 0.0 && !whole) return;
    fragAt = vec2(px) + 0.5;
    uv = fragAt / vec2(viewWidth, viewHeight);
    sunny = mix(mix(corners.x, corners.y, uv.x), mix(corners.z, corners.w, uv.x), uv.y);
    covered = gathered;
    caveEyes = 1.0 - outside;
    float front = texelFetch(depthtex0, px, 0).r;
    vec2 at = uv - jitter() * 0.5;
    float noise = ign(fragAt, frameCounter);
    vec3 c = texelFetch(colortex0, px, 0).rgb;
    vec3 eyeOffset = gbufferModelViewInverse[3].xyz;
    vec3 view = viewFromScreen(vec3(at, front));
    bool away = false;                          // 近处没有东西，但是有 Distant Horizons 画的远景
#ifdef DISTANT_HORIZONS
    if (front >= 1.0) { float d = texelFetch(dhDepthTex0, px, 0).r; if (d < 1.0) { away = true; view = viewFromDistant(vec3(at, d)); } }
#endif
    vec3 world = worldFromView(view);
    sunny *= ridgeLit(world);
    vec3 dir = normalize(world - eyeOffset);
    float dist = length(world);

    vec4 air = front < 0.56 ? vec4(0.0) : airMap(px);                         // 粒子和雨雪；手挡在它们前面
    float airDist = dot(air, vec4(1.0)) > 0.0 ? airFar(px).r : 0.0;
    bool airBehind = airDist > dist * 1.004 + 0.1 && front < 1.0;                                         // 隔着水面、玻璃看到的

    vec3 flatN;
    vec2 lm;
    int mat;
    float param;
    vec4 skin = skinMap(px);
    if ((front < 1.0 || away) && readSurface(skin, flatN, lm, mat, param) && mat == M_WATER) {
        bool under = isEyeInWater == 1;
        vec3 tint, tone, eat;
        float grain;                            // 原版水贴图在这一点比平均亮多少
        openWater(skin.xy, param, flatN, lm, tint, grain);
        bool thick = dot(tint, vec3(1.0)) < 0.01;                                                // 石油、血、蜂蜜这些浓稠的液体：看不穿，它自己的颜色 water.fsh 已经照好了，这里只加倒影
        dyeWater(thick ? vec3(1.0) : tint, tone, eat);
        float far_ = -view.z;                                                                   // 水面真正有多远，比深浅用
#ifdef PIXEL_WAVES
        if (!away && dist < 200.0) {                                                              // 波纹、倒影都是一小格一个样
            world = toPixel(world, flatN, pixelSize(dist));
            view = mat3(gbufferModelView) * (world - eyeOffset);
            dir = normalize(world - eyeOffset);
            dist = length(world);
        }
#endif
        vec3 n = flatN, calm = flatN;
        float rings = 0.0;
        if (thick) {
            vec3 m = flatN.y > 0.6 && !away && dist < 64.0 ? evenOut(world, flatN) : flatN;
            n = calm = ooze(world + cameraPosition, dot(m, dir) > 0.0 ? -m : m);                          // 从油里往上看，看到的是背面
        }
        else if (abs(flatN.y) > 0.6) {
            n = waveNormal((world + cameraPosition).xz, dist, calm);
            if (WATER_SWELL > 0.0 && flatN.y > 0.99) {                          // 跟着起伏歪一点，倒影才会一起晃
                vec3 s = swell((world + cameraPosition).xz, dist, rain_wind) * 1.6;
                n = normalize(n - vec3(s.y, 0.0, s.z));
                calm = normalize(calm - vec3(s.y, 0.0, s.z));
            }
            if (drip > 0.02 && dist < 28.0 && lm.y > 0.9) {                      // 雨点打出的涟漪
                float much = drip * fallsAt(world).x * (1.0 - dist / 28.0);
                if (much > 0.02) { vec3 d = drips((world + cameraPosition).xz, much, 8.0) * (1.0 - dist / 28.0), push = vec3(d.x, 0.0, d.y) * 0.13; n = normalize(n + push); calm = normalize(calm + push); rings = d.z; }
            }
            if (WAKE > 0.0 && wakes_ && dist < 34.0) {                                      // 有人、有东西在水里动
                vec3 d = wakes(world) * smoothstep(34.0, 24.0, dist), push = vec3(d.x, 0.0, d.y) * mix(0.16, 0.52, smoothstep(1.5, 7.0, dist));
                n = normalize(n + push); calm = normalize(calm + push); rings += max(d.z - 0.25, 0.0) * 0.30;
            }
            if (under) { n = -n; calm = -calm; }
        }
        else if (dot(n, dir) > 0.0) n = calm = -n;

        // 折射：水底稍微扭一扭
        vec2 bend = (mat3(gbufferModelView) * (calm - vec3(0.0, sign(calm.y), 0.0) * step(0.6, abs(flatN.y)))).xy * 0.22 * REFRACTION * ART_BEND / (1.0 + dist * 0.10);
        vec2 to = clamp(uv + bend * vec2(viewHeight / viewWidth, 1.0), vec2(0.001), vec2(0.999));
        float there = textureLod(depthtex0, to, 0.0).r;
        vec3 seen = viewFromScreen(vec3(to, there));
        bool before = -seen.z < far_ * 0.9 - 0.3;                                  // 扭到前面的东西上去了，不算
        if (abs(flatN.y) > 0.6) before = before || dot(worldFromView(seen) - world, flatN) * (under ? -1.0 : 1.0) > 0.07 + dist * 0.002 + SWELL_HIGH * 2.0;            // 和人在水面同一边的（浮在水上的睡莲、岸边的墙）也不算，不然边上多出一圈影子
        if (away || there < 0.56 || before || thick) to = uv;
        vec3 behind = textureLod(colortex0, to, 0.0).rgb;
        if (airBehind) behind = behind * (1.0 - air.a) + air.rgb;
        float bottom = solidBehind(to);
#ifdef DISTANT_HORIZONS
        if (bottom > 5000.0) bottom = distantDepth(dhDepthTex1, to);                    // 水底是远景
#endif
        float beyond = max(bottom / max(far_, 0.01), 1.0), through = length(view) * (beyond - 1.0);
        float open = lm.y * lm.y, dim = CAVE_WATER == 1.0 ? 1.0 : mix(CAVE_WATER, 1.0, open);                       // 照不到天的地方，水亮多少倍
        vec3 lit_ = lm.x > 0.0 || max(heldBlockLightValue, heldBlockLightValue2) > 0 ? looseLight(lm.x, world) : vec3(0.0);                     // 附近没有灯、手里也没拿灯，就不用算
        vec3 fill = (skyLight * 0.62 * open + lightColor * sunny * 0.30 * open * saturate(lightDir.y) + (lit_ * 0.25 + caveLight() * dim) * dim) * tone * 3.4;
        if (flash.w > 0.004) fill += zapOn(vec3(0.0, 1.0, 0.0), flash) * open * tone * 1.2;
#ifdef CAUSTICS
        if (!under && !thick) {                                                          // 阳光穿过水波，在水底晃动的光纹
            vec3 ray = viewFromScreen(vec3(to - jitter() * 0.5, front)), ground = worldFromView(ray * (bottom / max(-ray.z, 0.01)));        // 这个像素看到的是水底哪一点
#ifdef PIXEL_WAVES
            ground = toPixel(ground, vec3(0.0, 1.0, 0.0), pixelSize(dist));
#endif
            float deep = max(world.y - ground.y, 0.0);                                  // 要用竖直的深度。用视线在水里走的长度的话，人一跳、一走近，光纹就跟着滑
            float ripple = 1.5 * CAUSTICS_STRENGTH * saturate(deep * 0.8) * exp(-through * 0.10) * open * sunny * saturate(luma(lightColor) * 1.5) * saturate(lightDir.y * 3.0);
            if (ripple > 0.03) behind *= dapple((ground + cameraPosition).xz + lightDir.xz / max(lightDir.y, 0.25) * deep * 0.7, ripple);
        }
#endif
        if (!under && !thick) {
            vec3 lose = exp(-eat / WATER_CLARITY * min(through, 60.0) * 1.25);
            behind = behind * lose + fill * (1.0 - lose);
        }

        float cosV = saturate(-dot(dir, n));
#ifdef SNELL                            // 从水里往上看：头顶一圈看得见外面，再斜一点水面就成了镜子
        float below = smoothstep(0.62, 0.42, cosV);
#else
        float below = 0.30 * sqr(1.0 - cosV);
#endif
        float f = under ? below : min(((thick ? 0.04 : 0.02) + 0.98 * pow(1.0 - cosV, 5.0)) * REFLECTION_STRENGTH, 1.0);
        vec3 r = reflect(dir, n);
        float ground = thick && abs(flatN.y) < 0.6 ? mix(0.25, 1.0, smoothstep(-0.12, 0.22, r.y)) : 1.0;              // 竖着淌的油，下半截映出来的是地面，比天暗得多
        if (!under) r.y = abs(r.y);
        float got = 0.0;
        vec3 mirror = fill * 2.0;
#ifdef WATER_REFLECTIONS
        vec2 hit;
        if (f > 0.055) {                                                                // 低头看水时倒影淡到看不见，不找了
            vec3 up = gbufferModelView[1].xyz, way = mat3(gbufferModelView) * r;
            float low = under || abs(flatN.y) < 0.6 ? -1e9 : dot(view, up) + 0.02 + dist * 0.0015 + SWELL_HIGH * 2.5;
            got = traceScreen(view, way, noise, up, low, hit);
#ifdef DISTANT_HORIZONS
            if (got <= 0.0 && !under) got = traceDistant(view, way, noise, up, low, hit);
#endif
            got *= smoothstep(0.055, 0.09, f);
        }
#endif
        if (!under && got < 1.0) mirror = dyed(skyWithClouds(r), r) * mix(0.03, 1.0, open) * dim * ground;
#ifdef WATER_REFLECTIONS
        if (got > 0.0) mirror = mix(mirror, textureLod(colortex0, hit, 0.0).rgb, got);
#endif
        float shadow = sunny;
#ifdef SHADOWS
        if (!under && lm.y > 0.02) {                                                    // 只用来决定有没有太阳的反光，取一次就够
            vec3 p = shadowSpace(world);
            shadow *= max(abs(p.x), abs(p.y)) > 0.97 ? 1.0 : saturate(textureLod(shadowtex0HW, shadowDistort(p) * 0.5 + 0.5 - vec3(0.0, 0.0, 0.0004), 0.0));
        }
#endif
        c = mix(behind, mirror, f) + (under ? 0.0 : rings) * skyLight * 0.20;
        if (!under) c += min(lightColor * (thick ? oozeShine(n, dir, lightDir, dist) : specular(n, dir, lightDir, 0.085) * 0.55) * shadow * open * SUN_GLITTER, vec3(24.0)) * sqr(1.0 - gathered * underRain());           // 雨云盖住太阳以后，水面上就没有它的亮光了
        if (WATER_TEXTURE > 0.0 && !thick) c = mix(c, fill * (1.4 + 2.6 * grain), (under ? 0.25 : 0.62) * WATER_TEXTURE) + fill * grain * 1.6 * WATER_TEXTURE;                       // 原版的水：没那么透，贴图上亮的纹路更亮
        if (WATERFALL_FOAM > 0.0 && abs(flatN.y) < 0.6 && !away && !thick) {                      // 瀑布：一条条白沫往下冲，照着贴图的像素画，远了糊成一片
            vec3 p = world + cameraPosition;
            vec2 q = floor(vec2(dot(p.xz, abs(flatN.zx)), p.y + hourly(vec2(0.0, 2400.0)).y * 9.0) * 16.0 + 0.5) / 16.0;
            float streak = textureLod(noisetex, q / vec2(1.5, 9.0), 0.0).b * 0.6 + textureLod(noisetex, q / vec2(0.7, 4.5) + 0.37, 0.0).r * 0.4;
            c = mix(c, (skyLight + lightColor * shadow * 0.5) * open * 0.42 + (torchLight(lm.x, plainLamp()) * 0.25 + caveLight()) * dim, min(mix(smoothstep(0.40, 0.70, streak), 0.45, smoothstep(24.0, 60.0, dist)) * WATERFALL_FOAM * 0.55, 0.92));
        }
        float rim = saturate(1.0 - through * 2.6 / FOAM_WIDTH) * step(0.6, abs(flatN.y)) * (under || away || thick || bottom < far_ - 0.05 ? 0.0 : 1.0);          // 岸边一圈浅浅的水沫
        if (rim > 0.0) {
            float froth = textureLod(noisetex, (world + cameraPosition).xz / 1.9 + hourly(vec2(47.0, 32.0)), 0.0).b * 0.6 + textureLod(noisetex, (world + cameraPosition).zx / 0.7 - hourly(vec2(76.0, 61.0)), 0.0).b * 0.4;           // 水沫是一团一团的，不是一层均匀的白膜
            c = mix(c, (skyLight + lightColor * shadow * 0.5) * open * 0.30, min(rim * smoothstep(0.62, 0.30, froth + 0.42 * (1.0 - rim)) * 0.50 * FOAM, 1.0));
        }
        if (!under) { vec4 fog = hazeAt(colortex6, uv, hills, dist, dir, sunDir, outside, lm.y, haze, lightDir, lightColor, skyLight); if (!away) fog.a = max(fog.a, bareRim(world, px)); c = veil(c, fog); }
    } else if (airBehind) c = c * (1.0 - air.a * 0.5) + air.rgb * 0.5;                           // 玻璃、冰：不知道有多透，取一半

#ifdef CLOUDS
    if (above > 0.5 && front > 0.56 && (front < 1.0 || away)) { vec4 over = cloudAt(colortex3, colortex4, colortex10, false, -view.z); c = c * over.a + over.rgb; }                       // 人在云上面，云盖住下面的地和水
#endif
#ifdef CLOUD_BEAMS
    if (isEyeInWater == 0 && (front < 1.0 || away)) {                       // 天空的光柱已经和云一起画了
#elif defined LIGHT_SHAFTS
    if (isEyeInWater == 0) {
#endif
#ifdef LIGHT_SHAFTS
        float mu = dot(dir, lightDir);
        float lit = max(textureLod(colortex4, uv, 0.0).y, 0.0);
        c += lightColor * lit * dustPhase(mu) * shaftPower;
    }
#endif
#ifdef LAMP_AIR
    c += textureLod(colortex12, uv, 0.0).rgb;
#endif
    if (isEyeInWater == 1) {                    // 在水下
        vec3 tone, eat;
        bool mire = dive.x < 0.0;                                                                // 泡在石油这类东西里，不是水
        dyeWater(mire ? vec3(1.0) : dive, tone, eat);
        if (mire) tone = toLinear(-dive - 0.01) * 0.45;
        air.rgb *= exp(-eat / UNDERWATER_CLARITY * airDist * 0.55) * UNDERWATER_LIGHT;
        float d = front >= 1.0 ? 60.0 : dist, down = 0.08 + 0.92 * outside;                    // down：人待的地方还剩多少天光，水每深一格就暗一截
        if (DEEP_DARK != 1.0) {
            down = pow(down, DEEP_DARK);
            if (front < 1.0 && front > 0.56 && mat != M_WATER) {                               // 水底早就按原来的深浅照好了，按该有的天光补上或者减掉
                float to = pow(DEEP_DARK < 1.0 ? max(lm.y, 0.10) : lm.y, DEEP_DARK);
                vec3 lamps = caveLight() + torchLight(lm.x, plainLamp()), sky = skyLight * 1.40;
                c *= (sky * to * to * (0.35 + 0.65 * to) + lamps) / (sky * lm.y * lm.y * (0.35 + 0.65 * lm.y) + lamps);
            }
        }
#ifdef CAUSTICS
        vec3 lie = world;
#ifdef PIXEL_WAVES
        lie = toPixel(world, vec3(0.0, 1.0, 0.0), pixelSize(dist));
#endif
        if (front < 1.0 && front > 0.56 && mat != M_WATER)                              // 光纹照在水底和水里的东西上
            c *= dapple((lie + cameraPosition).xz + lightDir.xz / max(lightDir.y, 0.25) * 2.0, 1.5 * CAUSTICS_STRENGTH * exp(-dist * 0.07) * lm.y * saturate(luma(lightColor) * 1.5) * saturate(lightDir.y * 3.0));
#endif
        vec3 lose = mire ? vec3(exp(-d * 1.2)) : exp(-eat / UNDERWATER_CLARITY * (d * 0.55 + 1.5));                 // 近处也带一点水的颜色。浓稠的液体里只看得见两三格
        vec3 fill = (skyLight * 0.8 + lightColor * (0.35 + 1.2 * phaseMie(dot(dir, lightDir), 0.6))) * tone * 3.4 * down;
        c = c * lose + fill * (1.0 - lose);
#ifdef LIGHT_SHAFTS
        c += lightColor * tone * textureLod(colortex4, uv, 0.0).y * 2.2 * outside * UNDERWATER_RAYS;
#endif
        c *= UNDERWATER_LIGHT;
    } else if (isEyeInWater == 2) c = mix(c, vec3(2.4, 0.55, 0.08), 1.0 - exp(-dist * 1.6 * LAVA_VIEW));
    if (!airBehind) c = c * (1.0 - air.a) + air.rgb;
#if EDGE_LINES > 0
    if (front > 0.56) {                         // 描边：和左右、上下比远近，断开的地方画线。在抗锯齿之前画，线才不会抖
        float z = -view.z, wide = 1.0 + viewHeight / 1600.0;
        vec2 e = wide / vec2(viewWidth, viewHeight);
        vec4 around = vec4(textureLod(depthtex0, uv + vec2(e.x, 0.0), 0.0).r, textureLod(depthtex0, uv - vec2(e.x, 0.0), 0.0).r, textureLod(depthtex0, uv + vec2(0.0, e.y), 0.0).r, textureLod(depthtex0, uv - vec2(0.0, e.y), 0.0).r);
        vec4 far4 = vec4(viewDepth(around.x), viewDepth(around.y), viewDepth(around.z), viewDepth(around.w));
        float bump = max(far4.x + far4.y - 2.0 * viewDepth(front), far4.z + far4.w - 2.0 * viewDepth(front));
        float line = front >= 1.0 ? 0.0 : smoothstep(0.02, 0.05, bump / z) * smoothstep(LINE_RANGE, LINE_RANGE * 0.5, z);
        if (mat == M_PLANT || mat == M_LEAF) line *= 0.12;                                       // 花草树叶处处是缝，全描就糊成一团黑
#if COMPARE_VIEW == 1
        if (uv.x < 0.5) line = 0.0;
#endif
#if EDGE_LINES == 1
        c *= pow(1.0 - 0.88 * line, LINE_STRENGTH);
#else
        c += (c * 1.2 + luma(skyLight) * 0.25 + 0.02) * line * LINE_STRENGTH;
#endif
    }
#endif
    if (blindness > 0.0) c *= 1.0 - blindness * smoothstep(1.0, 5.0, dist);
    imageStore(pool_img, px, vec4(max(c, vec3(0.0)), 1.0));
}

void main() {
    uint i = poolCrew();
    if (i >> 2 >= poolJobs(0)) return;
    ready();
    paint(poolCorner(poolTile(i >> 2)) + ivec2(i & 1u, i >> 1 & 1u) * ivec2(8, 4) + ivec2(gl_LocalInvocationID.xy));
}
