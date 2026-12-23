// 末地门、星空创造仪、末影箱里面：往深处看是一层层的星空。
// 原版靠显卡的旧功能生成贴图坐标，光影下传不进来，只剩一片黑，所以自己算。
#ifndef NOISE_READY
#define NOISE_READY
uniform sampler2D noisetex;
#endif

vec3 hue(float h) { return saturate(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0); }

/** world 以人为原点，n 是表面的朝向，one、two 是两种主色。 */
vec3 starPortal(vec3 world, vec3 n, vec3 one, vec3 two) {
    vec3 dir = normalize(world), p = world + cameraPosition, a = abs(n);
    vec2 at, go;                                            // 表面上的位置；往里走一格，在表面上错开多少
    if (a.y >= a.x && a.y >= a.z) { at = p.xz; go = dir.xz / max(a.y * abs(dir.y), 0.12); }
    else if (a.x >= a.z) { at = p.zy; go = dir.zy / max(abs(dir.x), 0.12); }
    else { at = p.xy; go = dir.xy / max(abs(dir.z), 0.12); }
    float t = frameTimeCounter;
    vec2 far = at + go * 3.0;
    float cloud = textureLod(noisetex, far * 0.043 + t * 0.0021, 0.0).r, wisp = textureLod(noisetex, far.yx * 0.11 - t * 0.0034, 0.0).b;
    vec3 sum = mix(one, two, wisp) * (0.012 + 0.10 * sqr(smoothstep(0.35, 0.95, cloud)));
    float deep = 0.35, shrink = 5.2;
    for (int i = 0; i < 7; i++) {
        float turn = float(i) * 2.39996;
        vec2 q = at + go * deep;
        q = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn)) * shrink + vec2(t * 0.035, float(i) * 17.3);
        vec2 cell = floor(q);
        float h = hash12(cell + float(i) * 31.7);
        if (h > 0.72) {
            float size = fract(h * 419.2), kind = fract(h * 77.7);
            vec2 off = (vec2(fract(h * 1931.0), fract(h * 733.0)) - 0.5) * 0.6;
            float d = length(fract(q) - 0.5 - off), r = 0.05 + 0.13 * size * size;
            float blink = 0.7 + 0.3 * sin(t * (1.0 + 2.5 * kind) + h * 300.0);
            sum += mix(mix(one, two, kind), vec3(1.0), 0.25 * size) * (smoothstep(r, r * 0.25, d) + 0.16 * exp(-d * d * 60.0)) * (0.25 + 1.9 * size * size) * blink * exp(-deep * 0.16);
        }
        deep *= 1.62;
        shrink *= 0.80;
    }
    return sum;
}
