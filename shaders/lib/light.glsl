// 一块表面最后有多亮。延迟光照和半透明物体用同一套，免得颜色对不上

/** 露天的程度。末地没有天光数值，到处都算露天。 */
float openSky(float sky) {
#ifdef END
    return 1.0;
#else
    return sky;
#endif
}

struct Sun {                    // 这一帧的光源，在顶点着色器里算好
    vec3 dir;                   // 影子的方向（白天是太阳，夜里是月亮）
    vec3 color;
    vec3 sky;                   // 天空照下来的光
    vec3 bounce;                // 地面反弹上来的光
    vec3 lamp;                  // 附近的灯是什么颜色
    vec2 hand;                  // 灯光里有几成是手里拿着的；它是正对着照过来（1）还是斜着（0）。见 handAim
};

const vec3 TORCH_COLOR = vec3(1.0, 0.70, 0.44);     // 不知道是什么灯的时候，当成火把。别再橙了：石头会变得像木板，矿石的颜色也分不清
float caveEyes = 0.0;                               // 眼睛有多适应洞里的灯光，1 是看不到天光的地方。待久了，火把照的东西看起来就没那么黄。由各程序开头填
vec3 plainLamp() { return max(mix(vec3(1.0), TORCH_COLOR, TORCH_WARMTH), vec3(0.02)); }
#if HAND_TINT == 1
const vec3 HAND_COLOR = vec3(1.0);
#elif HAND_TINT == 2
const vec3 HAND_COLOR = vec3(0.58, 0.80, 1.0);
#elif HAND_TINT == 3
const vec3 HAND_COLOR = vec3(1.0, 0.64, 0.24);
#endif
/** 不去查附近是什么灯：方块的光都当成火把，里面有 hand 那么多是手里的灯照的。 */
vec3 lampWith(float hand) {
#if HAND_TINT > 0
    return mix(plainLamp(), HAND_COLOR, hand);
#else
    return plainLamp();
#endif
}

/** 方块光：离灯越近越亮。近处颜色淡一些，远处更浓，火把就是近处偏黄、远处偏红。 */
vec3 torchLight(float level, vec3 lamp) {
    level = pow(level, 0.84 / TORCH_REACH);                                 // 夜里离灯远一点的墙也要有暖色
    float x = level * level;
    float near = x * x * x * 2.4 * TORCH_CORE + x * 1.05 * level;                        // 前一项管灯跟前，后一项管远处；夜里的墙要照得暖
    if (FLICKER > 0.0) {                    // 只有偏红的火光会晃，电灯不晃
        float wave = sin(swingAt(11.3)) + sin(swingAt(17.9) + 1.3) * 0.7 + sin(swingAt(5.7) + 0.4) * 0.9;
        near *= 1.0 + 0.055 * FLICKER * wave * smoothstep(0.2, 0.6, lamp.r - lamp.b);
    }
    return pow(lamp, vec3(mix(1.30, 0.62, level) * (1.0 - 0.42 * caveEyes))) * near * 1.35 * TORCH_BRIGHTNESS;
}

uniform int heldBlockLightValue, heldBlockLightValue2;
uniform vec3 relativeEyePosition;
uniform bool firstPersonCamera;
#if HAND_BEAM > 0
uniform vec3 playerLookVector;                      // 人朝哪看。不用镜头的方向：第三人称从正面看自己时，那是反的
#endif
/** 离得越远越暗，暗得多快。x 是 1 减去走完了全程的几成。 */
float fallen_(float x) { x = saturate(x); return HAND_FALL == 1.0 || x <= 0.0 ? x : pow(x, HAND_FALL); }
/** 手里拿着的光源照到这里有多亮，0 到 1，和方块光是一个尺度。world 以人为原点。
    凡是自己算光的地方都要用它：格雷的矿点、玻璃、冰、粒子都不走延迟光照，漏了的话，拿着火把进洞它们是黑的。 */
float handLight(vec3 world) {
    float held = HAND_LIGHT > 0.0 ? min(float(max(heldBlockLightValue, heldBlockLightValue2)) / 15.0, 1.0) : 0.0;
    if (held <= 0.0) return 0.0;
    vec3 to = firstPersonCamera ? world : world - relativeEyePosition;                                        // 第三人称时从玩家身上算起
    float far_ = length(to), reach = held * 15.5 * HAND_LIGHT + 1.0;
#if HAND_BEAM > 0                                                                                           // 手电筒：光收成一束，照得远；身边留一点微光。贴在眼前的（手和手里的东西）照常
    const float RIM = HAND_BEAM == 1 ? 0.970 : HAND_BEAM == 2 ? 0.914 : 0.788, CORE = HAND_BEAM == 1 ? 0.992 : HAND_BEAM == 2 ? 0.972 : 0.914, LONG = HAND_BEAM == 1 ? 2.6 : HAND_BEAM == 2 ? 2.1 : 1.6;               // 光束边上、亮心的夹角（余弦），照得多远
    float beam = mix(1.0, smoothstep(RIM, CORE, dot(to, playerLookVector) / max(far_, 1e-3)), smoothstep(0.7, 1.8, far_));
    return held * max(fallen_(1.0 - far_ / (reach * LONG)) * beam, 0.45 * fallen_(1.0 - far_ / (reach * 0.55)));
#else
    return held * fallen_(1.0 - far_ / reach);
#endif
}
/** 灯光里有 hand 那么多是手里的：手里的光单独调过多亮。 */
float handBoost(float hand) { return mix(1.0, HAND_BRIGHT, hand); }

/** 方块光和手里的光一起，照在没有正反面的东西上：粒子、雨丝、水里。 */
vec3 looseLight(float level, vec3 world) { float torch = handLight(world), hand = saturate((torch - level) * 4.0 + 0.3); return torchLight(max(level, torch), lampWith(hand)) * (torch > 0.0 ? handBoost(hand) : 1.0); }

/** 这里的灯光有几成是手里的，和它照过来的角度。level 是方块光，torch 是手里的光。 */
vec2 handAim(vec3 world, vec3 n, float level, float torch) {
    if (torch < 0.01) return vec2(0.0, 0.74);
    vec3 to = (firstPersonCamera ? vec3(0.0, -0.25, 0.0) : relativeEyePosition) - world;
    float far_ = length(to), more = saturate((torch - level) * 4.0);
    float straight = mix(1.0, saturate(dot(n, to / max(far_, 1e-3))), smoothstep(0.3, 0.7, far_));            // 贴到眼前的、手里的东西，都当成正对着
    return vec2(saturate((torch - level) * 4.0 + 0.3), mix(0.74, straight, more));           // 旁边的灯更亮时，手里的光不再影响明暗
}

vec3 caveLight() { return vec3(0.0150, 0.0165, 0.0215) * CAVE_BRIGHTNESS * MODE_CAVE * (0.5 + 1.2 * screenBrightness); }

/** 从背后透过来的光：逆光看花草树叶时会发亮。 */
float throughLeaf(vec3 viewDir, vec3 lightDir) { return 0.32 + 1.9 * pow4(saturate(dot(viewDir, lightDir))); }

/** 斜着看时反光变强的那条曲线。c 是视线和表面朝向的点积（朝着眼睛的面是负的）。 */
float grazing(float c) { float x = saturate(1.0 + c), y = x * x; return y * y * x; }
/** 光滑表面的反光。r 是粗糙度。 */
float specular(vec3 n, vec3 v, vec3 l, float r) {
    vec3 h = l - v;
    h *= inversesqrt(max(dot(h, h), 1e-8));
    float a = r * r, d = saturate(dot(n, h));
    d = d * d * (a * a - 1.0) + 1.0;
    float k = max(dot(l, h), 0.1);
    return a * a / (12.566 * d * d * k * k * (r + 0.5)) * saturate(dot(n, l)) * 3.1416;
}

/** shadow 是太阳有没有照到，ao 是角落变暗，torch 是 torchLight 算好的灯光。返回这块表面往外发的光。 */
vec3 surfaceLight(vec3 albedo, vec3 n, vec2 lm, int mat, float param, float shadow, float ao, vec3 viewDir, Sun sun, vec3 torch) {
    float NoL = dot(n, sun.dir);
    float direct = saturate(NoL), through = 0.0, deep = 0.0;
    if (mat == M_PLANT) {
        direct = 0.55 * saturate(sun.dir.y * 1.4 + 0.12);
        through = throughLeaf(viewDir, sun.dir) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.55;
    } else if (mat == M_LEAF) {
        through = throughLeaf(viewDir, sun.dir) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.5 * (1.0 - direct * 0.6);
        deep = (0.10 + throughLeaf(viewDir, sun.dir)) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.95 * param * (1.0 - shadow);          // 树冠里面：阳光穿过外面几层叶子剩下的，越往里越暗
    }
#if defined NETHER
    const float open = 1.0;
#elif defined END
    const float open = 0.9;
#else
    float deep_ = SKY_REACH == 1.0 || lm.y <= 0.0 ? lm.y : pow(lm.y, 1.0 / SKY_REACH), open = deep_ * deep_ * (0.35 + 0.65 * deep_);
#endif
    vec3 ambient = mix(sun.bounce, sun.sky, n.y * 0.5 + 0.5) * open * 1.40;                // 背光面：晒到太阳的大约是它的六倍亮。再暗的话，深色的砖和机器大白天也黑成一团
    float side = mat == M_PLANT || mat == M_LEAF ? 1.0 : 0.80 + 0.20 * n.y * n.y + 0.08 * n.z * n.z - 0.06 * n.x * n.x;       // 四面墙的明暗错开一点，屋里和背阴处才不会一片平
    vec3 light = sun.color * (shadow * direct + (shadow * through + deep) * (mat == M_PLANT || mat == M_LEAF ? albedo * 0.6 + 0.4 : vec3(1.0)));
    // 角落变暗管的是四面八方照来的光。灯是从一个地方直着照过来的，少管一些；手里的光就在眼前，看得见的地方都照得到，基本不管
    float corner = mix(mix(1.0, ao, 0.80), mix(1.0, ao, 0.22), sun.hand.x), aim = mix(1.0, mat == M_PLANT || mat == M_LEAF ? 0.95 : 0.66 + 0.46 * sun.hand.y, sun.hand.x);
#if !defined NETHER && !defined END && !defined OTHER
    if (DAY_LAMPS < 1.0) aim *= mix(1.0, DAY_LAMPS, smoothstep(0.25, 0.85, luma(sun.sky)) * open);              // 大太阳底下，火把照不照其实看不出来
#endif
    light += ((ambient + caveLight()) * ao + torch * (corner * aim)) * side;
    vec3 color = albedo * light;
    if (mat == M_GLOW) {                                              // 亮的地方才发光，灯框、炉身这些暗处不跟着亮
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        color += albedo * (0.10 + 7.5 * smoothstep(0.10, 0.85, peak) * peak) * param * GLOW_STRENGTH * 1.5;
    }
    else if (mat == M_LAVA) {                                         // 岩浆：暗处橙红，最亮的地方发黄
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        color = (albedo * (1.5 + 2.6 * peak) + mix(vec3(peak), albedo, 0.85) * smoothstep(0.35, 0.95, peak) * 1.1) * vec3(1.06, 0.80, 0.52) * LAVA_BRIGHTNESS;
    }
    return color;
}
/** 同上，灯光现算。 */
vec3 lightSurface(vec3 albedo, vec3 n, vec2 lm, int mat, float param, float shadow, float ao, vec3 viewDir, Sun sun) { return surfaceLight(albedo, n, lm, mat, param, shadow, ao, viewDir, sun, torchLight(lm.x, sun.lamp) * handBoost(sun.hand.x)); }
