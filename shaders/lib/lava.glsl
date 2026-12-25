// 岩浆面上慢慢流动的明暗，和壳子裂开的地方露出来的亮纹。一小格一个样，和贴图的像素对齐
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif

/** 一层慢慢挪动的起伏。size 是图案隔多少格重复一次，几层大小不一样、互相错开，就看不出重复。pace 是一秒挪几格，往哪边。 */
float swirl(vec2 q, float size, vec2 pace) { return textureLod(noisetex, q / size + hourly(pace * 3600.0 / size), 0.0).b; }

/** c 是贴图的颜色（线性的），place 以人为原点，n 是这个面朝哪边。real 是真的岩浆，不是熔融金属。coarse 是一个屏幕像素盖住几小格。 */
vec3 molten(vec3 c, vec3 place, vec3 n, bool real, float coarse) {
    if (real && LAVA_COLOR != 0.0) c *= exp2(LAVA_COLOR * vec3(0.0, 0.85, 0.5));
    if (LAVA_FLOW > 0.0) {
        vec3 base = floor(cameraPosition), p = (floor((place + (cameraPosition - base) - n * 0.02) * 16.0) + 0.5) / 16.0 + base;
        bool flat_ = abs(n.y) > 0.5;
        vec2 q = flat_ ? p.xz : vec2(p.x + p.z, p.y);
        vec2 a = flat_ ? vec2(0.06, 0.04) : vec2(0.0, 0.45), b = flat_ ? vec2(-0.03, 0.07) : vec2(0.45, 0.0);             // 平的地方慢慢漂，竖着的往下淌
        float slow = swirl(q, 19.0, a) * 0.6 + swirl(q.yx, 13.0, b) * 0.4, crust = smoothstep(0.62, 0.34, slow);                // 有多像结了壳，壳暗一些
        float gap = swirl(q + slow * 0.8, 5.3, b.yx) - swirl(q.yx, 6.1, a.yx), vein = pow4(saturate(1.0 - abs(gap) * 6.0)) * crust * smoothstep(3.0, 1.0, coarse);             // 两层差不多高的地方连成一条条细线。远处细得看不清，会闪，不画
        c *= max(1.0 + LAVA_FLOW * (0.10 - 0.36 * crust), 0.42);                              // 再暗也还是烧红的，不能像烤焦了
        c += (real ? vec3(1.0, 0.40, 0.045) : c / max(luma(c), 0.03) * 0.35) * vein * 0.55 * LAVA_FLOW;
    }
    return c;
}
