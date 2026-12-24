// 风。花草、树叶的顶点怎么摆。影子和画面用同一个函数，影子才对得上

uniform float rain_wind;                 // 下雨、打雷时风大多少

/** 一阵阵的风：大片的田里能看到风吹过去的波纹。 */
float gust(vec2 xz, float t) {
    float a = sin(dot(xz, vec2(0.083, 0.047)) - t * 1.15), b = sin(dot(xz, vec2(-0.031, 0.069)) - t * 0.71 + a * 0.6);
    return 0.35 + 0.65 * sqr(0.5 + 0.25 * (a + b));
}

/** at 是方块中心（世界坐标），high 是这个顶点离根部多高（0 到 1，两格高的植物到 2）。 */
vec3 swayPlant(vec3 at, float high) {
    float t = frameTimeCounter * SWAY_SPEED, g = gust(at.xz, t) * (1.0 + rain_wind * 0.8 * STORM_WIND) * WAVE_AMOUNT;
    float lean = 0.10 + 0.20 * g;
    float quick = sin(t * 3.1 + dot(at.xz, vec2(1.7, 2.3))) * 0.055 * (0.4 + g), side = sin(t * 2.3 + dot(at.xz, vec2(2.9, -1.3))) * 0.05 * (0.4 + g);
    vec2 push = (vec2(0.86, 0.36) * (lean * 0.55 * g + quick) + vec2(-0.36, 0.86) * side) * high;
    return vec3(push.x, -dot(push, push) * 0.35, push.y);
}

vec3 swayLeaf(vec3 p) {
    float t = frameTimeCounter * SWAY_SPEED, g = gust(p.xz, t) * (1.0 + rain_wind * STORM_WIND) * WAVE_AMOUNT;
    return vec3(sin(t * 1.9 + p.x * 1.3 + p.y * 2.1 + p.z * 0.7), sin(t * 2.3 + p.x * 0.9 - p.z * 1.7) * 0.6, sin(t * 1.7 - p.x * 0.8 + p.y * 1.5 + p.z * 1.9)) * (0.012 + 0.032 * g);
}

/** id 是 block.properties 里的编号。返回这个顶点要挪多少。 */
vec3 sway(int id, vec3 world, vec3 toCenter, bool top, float skyLight) {
    if (skyLight < 0.3) return vec3(0.0);                             // 屋里没有风
    float calm = smoothstep(0.3, 0.8, skyLight);
#ifdef WAVING_PLANTS
    if (id == 10001) return top ? swayPlant(world + toCenter, 1.0) * calm : vec3(0.0);
    if (id == 10002) return top ? swayPlant(world + toCenter, 0.9) * calm : vec3(0.0);
    if (id == 10003) return swayPlant(world + toCenter - vec3(0.0, 1.0, 0.0), top ? 1.8 : 0.9) * calm;
#endif
#ifdef WAVING_LEAVES
    if (id == 10004) return swayLeaf(world) * calm;
    if (id == 10005) return swayLeaf(world) * calm * 0.7;
#endif
    return vec3(0.0);
}
