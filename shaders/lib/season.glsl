// 草木的颜色：跟着季节换，还有偏黄偏蓝、鲜艳度。只动绿的地方，花瓣、果子、本来就是紫的粉的叶子都不碰

/** 方块的编号。装了 GTNH Lumen Fix 时，树叶的编号是 20000 以上，多出来的是这棵树的树干在哪边：trunk 是往东、往南各几格。不知道的话 trunk.x 是 99。见模组的 Trees。
    shy 是不开花的树：针叶树、棕榈、热带的树，编号 10009，别的都和普通树叶一样。 */
int blockId(float raw, out vec2 trunk, out bool shy) {
    int id = int(raw + 0.5), kind = 0;
    trunk = vec2(99.0);
#ifdef WHOLE_TREES
    if (id >= 20000 && id < 32288) {
        int at = id - 20000;
        trunk = vec2(at >> 6 & 63, at & 63) - 32.0;
        kind = at >> 12;
        id = kind == 0 ? 10004 : kind == 1 ? 10005 : 10009;
    }
#endif
    shy = id == 10009;
    return shy ? 10004 : id;
}

#ifdef SEASONAL                             // 只有主世界有四季，见 settings.glsl
#if SEASON == 5
uniform float season_now;                   // 草木过到哪一季了：0 到 1 春，1 到 2 夏，2 到 3 秋，3 到 4 冬，超过 4 的要减掉 4。shaders.properties 里照世界的日子算好
/** 春夏秋冬现在各占几成。每一季中间的一半日子是纯的，前后慢慢换过去。 */
vec4 seasonMix() { return smoothstep(vec4(0.75), vec4(0.25), abs(mod(vec4(season_now) - vec4(0.5, 1.5, 2.5, 3.5) + 2.0, 4.0) - 2.0)); }
#define BLOOM_TIME mod(season_now, 4.0)
#else
#define BLOOM_TIME 0.5
vec4 seasonMix() { return vec4(SEASON == 1 ? 1.0 : 0.0, SEASON == 2 ? 1.0 : 0.0, SEASON == 3 ? 1.0 : 0.0, SEASON == 4 ? 1.0 : 0.0); }
#endif

/** 这一片的树秋天变成什么颜色：黄、橙、红，还有变得晚的橄榄绿。黄叶比夏天亮，红叶比夏天暗，所以三个数不是加起来等于一。 */
vec3 autumnOf(float x) { return x < 0.32 ? vec3(4.39, 2.46, 0.11) : x < 0.62 ? vec3(5.18, 1.25, 0.09) : x < 0.82 ? vec3(4.75, 0.32, 0.12) : vec3(1.90, 1.55, 0.17); }
/** 树干在 trunk 的这棵树是什么样，一整棵都一样。turn 是秋天的颜色和变得多晚；bloom 是春天开不开花：0 不开，正的开粉花，负的开白花，超过 1 的部分是开得多晚。 */
void treeOf(vec2 trunk, out vec4 turn, out float bloom) {
    float a = hash12(trunk + 3.7), b = hash12(trunk + 91.3);
    turn = vec4(autumnOf(a), b);
    bloom = (b > 0.88 ? -1.0 : b > 0.72 ? 1.0 : 0.0) * (1.0 + a);
}
/** 不知道树干在哪时（远景、没装模组），按地方估：一块一块的，一块差不多一棵树那么大，边上化开。 */
void treeAt(vec2 p, out vec4 turn, out float bloom) {
    p /= 6.5;
    vec2 cell = floor(p);
    float all = 0.0;
    turn = vec4(0.0);
    bloom = 0.0;
    for (int i = 0; i < 4; i++) {
        vec2 c = cell + vec2(float(i & 1), float(i >> 1));
        float a = hash12(c + 3.7), b = hash12(c + 91.3);
        vec2 to = p - c - (vec2(fract(a * 57.0), fract(b * 57.0)) - 0.5) * 0.5;
        float w = exp(-dot(to, to) * 18.0);
        turn += vec4(autumnOf(a), b) * w;
        bloom += (b > 0.88 ? -1.0 : b > 0.72 ? 1.0 : 0.0) * w;
        all += w;
    }
    turn /= max(all, 1e-6);
    bloom /= max(all, 1e-6);
}
#endif

/** 冬天露天的地上有多白，0 到 1。薄薄一层，盖不满。 */
float winterSnow() {
#ifdef SEASONAL
    return smoothstep(0.3, 1.0, seasonMix().w) * 0.50 * SEASON_STRENGTH;
#else
    return 0.0;
#endif
}

/** 是不是草：草和蕨的颜色是游戏按地方染的绿，花和庄稼的绿画在贴图上，没染过。 */
bool grassy(vec3 tint) { return tint.g > max(tint.r, tint.b) * 1.02; }

/** 针叶树和丛林的树一年到头差不多。leaf 是这种树叶整张贴图的平均颜色，已经染过色，没有换成线性的。云杉红和蓝都是绿的 0.634，冷杉更蓝一些，丛林的树几乎没有红。
    只能按颜色认：远景里的树没有别的记号，远近用同一个办法，走近、走远时一棵树才不会换颜色。 */
float evergreen(vec3 leaf) {
    vec2 hue = leaf.rb / max(leaf.g, 1e-3);
    float fir = saturate((hue.y - 0.634) / 0.066);
    return max(smoothstep(0.050, 0.028, abs(hue.x - mix(0.634, 0.612, fir)) + abs(hue.y - mix(0.634, 0.700, fir))), smoothstep(0.36, 0.28, hue.x));
}

#ifdef SEASONAL
/** 四季怎么改草木的颜色，先归成几样，每个面算一次：原来的颜色留几成（rest.a），再加上多少（rest.rgb）；花是什么颜色（flower.rgb），开了几成（flower.a）。加的和花都乘亮度。像素里只剩两次乘加，见 verdant。
    leaf 是不是树叶，firm 是有多不肯变（evergreen），turn、bloom 见 treeOf。 */
void seasonShift(bool leaf, float firm, vec4 turn, float bloom, out vec4 rest, out vec4 flower) {
    vec4 now = seasonMix();
    vec3 to;
    float w;
    rest = vec4(0.0, 0.0, 0.0, 1.0);
    flower = vec4(0.0);
#if SEASON == 1 || SEASON == 5
    to = leaf ? vec3(0.80, 1.63, 0.15) : vec3(0.63, 1.55, 0.13);                                         // 嫩绿
    w = now.x * 0.75;
    rest = vec4(to * w, 1.0 - w);
    if (leaf) {                                                                                         // 开花：早的树雨水过后开，晚的到春分，清明最盛，谷雨前后落。一朵一朵地开，也一朵一朵地落。开满了也留着些嫩叶
        float much = abs(bloom), late = saturate(much - 1.0) * 0.18;
        flower = vec4(mix(to, bloom > 0.0 ? vec3(8.29, 4.63, 5.92) : vec3(7.90, 6.70, 6.85), 0.9) * 0.75, smoothstep(0.35, 0.65, much) * (1.0 - firm) * (bloom > 0.0 ? 0.88 : 0.80)
            * smoothstep(0.08 + late, 0.24 + late, BLOOM_TIME) * (1.0 - smoothstep(0.60 + late, 0.76 + late, BLOOM_TIME)));
    }
#endif
#if SEASON == 2 || SEASON == 5
    w = now.y * 0.60;                                                                                   // 浓绿
    rest = vec4(mix(rest.rgb, vec3(0.24, 1.04, 0.07), w), rest.a * (1.0 - w));
#endif
#if SEASON == 3 || SEASON == 5
    to = leaf ? turn.rgb : vec3(2.16, 1.56, 0.38);                                                       // 有的树早变，有的树晚变；草地一片黄一片还绿着
    w = leaf ? saturate(now.z * 1.5 - turn.w * 0.5) * (1.0 - 0.9 * firm) : now.z * (0.30 + 0.45 * turn.w);
    rest = vec4(mix(rest.rgb, to, w), rest.a * (1.0 - w));
#endif
#if SEASON == 4 || SEASON == 5
    to = leaf ? mix(vec3(1.21, 1.04, 0.69), vec3(0.70, 1.02, 0.80), firm) : vec3(1.51, 1.23, 0.67);         // 灰绿、枯黄
    w = now.w * (leaf ? 0.85 - 0.45 * firm : 0.80);
    rest = vec4(mix(rest.rgb, to, w), rest.a * (1.0 - w));
#endif
}
#endif

/** c 是草木本来的颜色（线性的）。rest、flower 见 seasonShift。 */
vec3 verdant(vec3 c, vec4 rest, vec4 flower) {
    float l = luma(c), hi = max(c.g, 1e-4), green = smoothstep(-0.05, 0.12, (c.g - c.r) / hi) * smoothstep(0.12, 0.45, (c.g - c.b) / hi);
    if (green <= 0.0) return c;
#ifdef SEASONAL
    float bright = l / (1.0 + 1.5 * l);                                // 本来就很亮的，别再亮上去
    // 花开得密，花缝里透出来的也是花，不是黑的：花至少有 0.028 那么亮
    c = mix(c, mix(c * rest.a + rest.rgb * bright, c * 0.25 + flower.rgb * max(bright, 0.028), flower.a * mix(0.75, 1.0, smoothstep(0.012, 0.050, l))), green * min(SEASON_STRENGTH, 1.25));
#endif
    if (GREEN_HUE != 0.0 || GREEN_VIVID != 1.0) {
        float was = luma(c);
        vec3 d = c * mix(vec3(1.0), GREEN_HUE > 0.0 ? vec3(0.72, 1.0, 1.60) : vec3(1.50, 1.0, 0.55), abs(GREEN_HUE));
        d *= was / max(luma(d), 1e-5);
        c = mix(c, max(mix(vec3(was), d, GREEN_VIVID), vec3(0.0)), green);
    }
    return max(c, vec3(0.0));
}
/** 花开了 much 成，落到树叶上是一朵一朵的：八分之一格算一朵，开了的是花，没开的还是叶子。at 是这一点在哪（以人为原点），往里挪了一丝；wide 是一个屏幕像素盖住几朵，太远了分不清，就按几成来，不然会闪；粉和绿各半混在一起是褐色的，所以过半了就偏向花。 */
float opened(float much, vec3 at, float wide) {
    ivec3 bud = ivec3(floor((at + fract(cameraPosition)) * 8.0)) + ivec3(floor(cameraPosition)) * 8;
    return mix(step(hash12(vec2(bud.xz & 1023) + float(bud.y & 1023) * 17.31), much), mix(much, smoothstep(0.15, 0.70, much), 0.6), smoothstep(0.5, 1.2, wide));
}
/** 远景里的草木：一面只有一个颜色，照着位置现算。firm 是不是一年到头都绿的树，见 evergreen。 */
vec3 greenFar(vec3 c, bool leaf, float firm, vec2 at) {
    vec4 rest = vec4(0.0, 0.0, 0.0, 1.0), flower = vec4(0.0);
#ifdef SEASONAL
    vec4 turn;
    float bloom;
    treeAt(leaf ? at : at / 2.5, turn, bloom);
    seasonShift(leaf, firm, turn, bloom, rest, flower);
    flower.a *= 0.35;                                       // 远景模组只说是树叶，不说是什么树，针叶林也会算进来。淡一些，走近时针叶树上的花没了才不显眼
#endif
    return verdant(c, rest, flower);
}
