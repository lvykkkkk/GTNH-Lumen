// 远处的雾，让地形融进天空，也盖住视距边缘；还有贴着地面的薄雾
#include "/lib/distant.glsl"
#include "/lib/weather.glsl"
#include "/lib/times.glsl"
#include "/lib/term.glsl"
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif

#include "/lib/wind.glsl"
#include "/lib/dust.glsl"

#ifdef OTHER
uniform float fogStart, fogEnd;
/** 模组自己设定的浓雾，像金星那种。平常的雾只遮住视距边缘，不算。 */
float thickFog(float dist) { return fogEnd > 0.0 && fogEnd < far * 0.8 ? smoothstep(min(fogStart, fogEnd * 0.5), fogEnd, dist) * SPACE_THICK_FOG : 0.0; }
#endif

uniform float biome_swamp, biome_jungle, biome_desert;           // 脚下是不是沼泽、丛林、沙漠，走过边界时慢慢变（shaders.properties）

float airy = 1.0;                       // 有没有空气，真空里不起雾
float covered = 0.0;                    // 头顶被雨云盖住了多少，画之前填好

const bool FOG_TIMED = DAWN_FOG != 1.0 || NOON_FOG != 1.0 || DUSK_FOG != 1.0 || NIGHT_FOG != 1.0;
/** 这会儿空气本身有多浑。整个画面都一样。 */
float airThick() {
    float thick = 0.00050 * FOG_AMOUNT * ART_HAZE * MODE_HAZE * LOOK_FOG * WORLD_HAZE;
#if !defined NETHER && !defined END && !defined OTHER
    if (FOG_TIMED) thick *= byTime(DAWN_FOG, NOON_FOG, DUSK_FOG, NIGHT_FOG);
    if (TERMED) thick *= max(1.0 + byTerm(0.25, -0.30, -0.35, 0.30), 0.2);                    // 夏天、秋天通透，冬天和早春朦胧一点
    if (BIOME_FOG > 0.0) thick += dot(vec3(biome_swamp, biome_jungle, biome_desert), vec3(0.0060, 0.0030, 0.0018)) * BIOME_FOG * MODE_HAZE;
#endif
    return thick;
}
/** 这会儿该有多浓的薄雾，0 是没有。整个画面都一样。 */
float mistNow() {
    float s = sunAngle, dawn = s < 0.5 ? 1.0 - smoothstep(0.030, 0.110, s) : smoothstep(0.88, 0.97, s), dusk = smoothstep(0.42, 0.49, s) * (1.0 - smoothstep(0.52, 0.60, s)), night = smoothstep(0.50, 0.58, s);
    float now = MIST * (GROUND_FOG_WHEN == 0 ? dawn : GROUND_FOG_WHEN == 1 ? max(dawn, dusk) : GROUND_FOG_WHEN == 2 ? 1.0 : max(dawn, night));
    if (TERMED) now = now * max(1.0 + byTerm(0.0, -0.5, 0.0, 0.0), 0.0) + dawn * byTerm(0.34, 0.0, 0.42, 0.0);          // 立春到清明的晨雾，白露到霜降的露雾；夏天早晚雾少
    return now;
}
#ifdef FOG_GIVEN                        // 上面两样在顶点里算好，传进来
flat in vec2 foggy;
#define THICK_NOW foggy.x
#define MIST_NOW foggy.y
#else
#define THICK_NOW airThick()
#define MIST_NOW mistNow()
#endif

/** 空气有多浑浊，0 到 1。outside 是人在不在室外（天光 0 到 1），open 是被看的地方露不露天，wet 是雨雪有多密（rainHaze）。 */
float airFog(float dist, float worldY, float outside, float open, float wet) {
#ifdef NETHER
    return 1.0 - exp(-dist * 0.0085 * NETHER_FOG - pow4(dist / SIGHT) * 3.0 * min(NETHER_FOG * 2.0, 1.0));
#endif
    float air = 1.0 - exp(-dist * (THICK_NOW * airy + wet * 0.0024 * RAIN_FOG * MODE_RAIN) * (0.4 + 0.6 * exp(-max(worldY - 70.0, 0.0) * 0.02 * FOG_HEIGHT)));
    if (INDOOR_HAZE < 1.0) air *= mix(INDOOR_HAZE, 1.0, smoothstep(0.55, 0.95, max(outside, open)));               // 人和被看的地方都在屋里才算，窗外的雾照旧
    float edge = 0.0;
    if (FOG_EDGE < 1.0 && dist > SIGHT * FOG_EDGE) edge = pow(smoothstep(SIGHT * FOG_EDGE, SIGHT, dist), 1.7);                    // 到最后一小段才很快变淡，半透明的树影少一些
    float all = max(air * (0.35 + 0.65 * outside), edge);
#ifdef OTHER
    all = max(all, thickFog(dist));
#endif
    return all;
}

const bool MISTY = MIST > 0.0 || TERMED;                 // 会不会有薄雾：菜单里打开的，或者春天、秋天的清晨自己来的
/** 贴着地面、水面的薄雾：沿 dir 看出去 dist 格，一路上穿过多少，0 到 1。 */
float mist(float dist, vec3 dir) {
    float now = MIST_NOW;
    if (now <= 0.0) return 0.0;
    // 雾顶以下一样浓，往上越来越淡。沿着视线把浓度加起来有现成的公式
    const float H = GROUND_FOG_SOFT;
    vec2 y = vec2(cameraPosition.y, cameraPosition.y + dir.y * dist) - GROUND_FOG_TOP, sum = mix(y, H * (1.0 - exp(-max(y, 0.0) / H)), step(0.0, y));
    float thick = abs(y.y - y.x) > 0.05 ? (sum.y - sum.x) / (y.y - y.x) : exp(-max(y.x, 0.0) / H);
    // 一团浓一团淡，慢慢飘。视线分四段，每段看自己那里是浓是淡，一段段加起来：只看终点的话，远处哪棵树碰巧在淡的地方，就会从浓雾里露出来，像开了个窗
    float puff = 1.0;
    if (MIST_PATCHES > 0.0) {
        const vec4 START = vec4(0.0, 26.0, 66.0, 130.0), WIDE = vec4(26.0, 40.0, 64.0, 100.0);
        const float CLUMPY = 1.2 * pow(2.0 * MIST_PATCHES, 1.2);                  // 调得越大，浓的和淡的差得越多，最后分成一片一片
        vec2 from = cameraPosition.xz, drift = windborne(WIND_LOW, 27.5 * MIST_FLOW);
        vec4 n = vec4(textureLod(noisetex, (from + dir.xz * 13.0).yx / 71.0 - drift, 0.0).b, textureLod(noisetex, (from + dir.xz * 46.0) / 96.0 + drift, 0.0).b, textureLod(noisetex, (from + dir.xz * 98.0) / 118.0 + drift, 0.0).b, textureLod(noisetex, (from + dir.xz * 180.0) / 150.0 + drift, 0.0).b);
        puff = (dot(clamp(vec4(dist) - START, vec4(0.0), WIDE), clamp(1.0 + (n - 0.45) * CLUMPY, vec4(0.0), vec4(2.6))) + max(dist - 230.0, 0.0)) / max(dist, 0.1);
    }
    return 1.0 - exp(-dist * thick * 0.0080 * now * puff);
}
/** 薄雾的颜色：主要是天光，朝着太阳看时被照亮一些。 */
vec3 mistColor(vec3 dir, vec3 lightDir, vec3 lightColor, vec3 skyLight) { return skyLight * 0.50 * MIST_SKYLIT + lightColor * MIST_SUNLIT * (0.022 + 0.16 * phaseMie(dot(dir, lightDir), 0.55)); }

#if FOG_TINT == 1
const vec3 FOG_DYE = vec3(0.62, 1.00, 1.72);
#elif FOG_TINT == 2
const vec3 FOG_DYE = vec3(1.42, 0.95, 0.44);
#elif FOG_TINT == 3
const vec3 FOG_DYE = vec3(1.0);
#elif FOG_TINT == 4
const vec3 FOG_DYE = vec3(1.28, 0.82, 1.58);
#endif
/** 雾染成什么颜色：“雾的颜色”选的，加上沼泽发绿、沙漠发黄。只换颜色，亮暗不变。c 是那个方向的天空。
    越往头顶空气越薄，染得越淡。天空贴着地平线的那一圈也要这样染，不然远山淡进雾里，和背后的天对不上。 */
vec3 dyed(vec3 c, vec3 dir) {
#if !defined NETHER && !defined END && !defined OTHER
    if (FOG_TINT > 0 || BIOME_FOG > 0.0) {
        float l = luma(c), low = exp(-max(dir.y, 0.0) * 5.0) * min(4.0 / max(l, 1e-3), 1.0);            // 太阳的圆盘不染
#if FOG_TINT > 0
        c = mix(c, l * FOG_DYE, (FOG_TINT == 3 ? 0.95 : 0.80) * low);
#endif
        if (BIOME_FOG > 0.0) {
            c = mix(c, l * vec3(0.80, 1.07, 0.60), min(0.60 * BIOME_FOG, 0.9) * biome_swamp * low);
            c = mix(c, l * vec3(0.92, 1.03, 0.94), min(0.55 * BIOME_FOG, 0.9) * biome_jungle * low);
            c = mix(c, l * vec3(1.22, 0.98, 0.62), min(0.50 * BIOME_FOG, 0.9) * biome_desert * low);
        }
    }
#endif
    return c;
}

/** 所有的雾加在一起，用的时候交给 veil。background 是那个方向的天空，open 是被看的地方露不露天。 */
vec4 fogAt(vec3 background, float dist, vec3 dir, float outside, float open, float wet, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
#if defined OTHER && !defined TWILIGHT
    airy = saturate(luma(background) * 20.0);
#endif
    if (wet > 0.02) wet *= 0.62 + 0.76 * textureLod(noisetex, dir.xz / (abs(dir.x) + abs(dir.z) + 1e-3) * 0.42 + frameTimeCounter * vec2(30.0, 12.0) / 3600.0, 0.0).b;             // 雨幕有密有疏，慢慢扫过去
    vec4 fog = vec4(dyed(background, dir) * mix(0.12, 1.0, max(outside, open)), airFog(dist, cameraPosition.y + dir.y * dist, outside, open, wet));
#if !defined NETHER && !defined END && !defined OTHER
    if (MISTY) {
        float m = mist(dist, dir) * outside, all = 1.0 - (1.0 - fog.a) * (1.0 - m);
        fog = vec4((fog.rgb * fog.a * (1.0 - m) + mistColor(dir, lightDir, lightColor, skyLight) * m) / max(all, 1e-4), all);
    }
#endif
    return dustOver(fog, dist, dir, max(outside, open), lightDir, lightColor, skyLight);
}

/** 隔着这么多空气看过去是什么样。空气散掉的蓝光比红光多，所以远山先发蓝，再远才发白。 */
vec3 veil(vec3 c, vec4 fog) {
#if defined NETHER || defined END || defined OTHER
    return mix(c, fog.rgb, fog.a);
#else
#ifdef DISTANT_HORIZONS
    const vec3 BLUER = vec3(0.72, 1.0, 1.42);
#else
    const vec3 BLUER = vec3(0.92, 1.0, 1.10);                   // 没有远景时，雾多半是用来遮视距边缘的，太蓝会像一圈青色的影子
#endif
    return mix(fog.rgb, c, exp2(log2(max(1.0 - fog.a, 1e-6)) * mix(BLUER, vec3(1.0), covered)));
#endif
}
