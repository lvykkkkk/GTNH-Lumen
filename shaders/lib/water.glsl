// 水面专用的小工具：画水面的程序（water、distant）往 colortex1 里存什么、画水的那一步（water2）怎么取出来，还有水面的起伏

/** 水面要带给后面的东西比方块多：朝哪边、两种光、群系的颜色、贴图的纹路。水面用不着很细的方向，方向和光照省下来的几位就装它们。
    tint 是群系的颜色，普通群系是白的，全是 0 就不是水，是石油这类浓稠的液体；grain 是贴图这一点比平均亮多少；noise 是这个像素的噪声，把一级一级的台阶抹开。 */
vec3 packWater(vec3 n, vec2 lm, vec3 tint, float grain, float noise) {
    uint face = abs(n.x) > abs(n.z) ? (n.x > 0.0 ? 0u : 1u) : (n.z > 0.0 ? 2u : 3u);
    if (n.y < -0.6) face = 4u;
    if (n.y > 0.6) { ivec2 s = ivec2(clamp(n.xz / n.y, -1.0, 1.0) * 7.0 + 7.5); face = 5u + uint(s.x * 15 + s.y); }            // 朝上的记下坡度，流动的水是斜的
    float shake = noise * 0.99 + 0.005;
    uvec2 l = uvec2(saturate(lm) * 60.0 + shake);
    uvec3 dye = uvec3(saturate(tint) * 15.0 + shake), v = uvec3(face | dye.r << 8 | dye.g << 12, l.x | l.y << 6 | dye.b << 12, 0u);
    vec2 packed_ = vec2(v.xy) / 65535.0;
    return vec3(packed_, surfaceTag(packed_.x, M_WATER, clamp(grain * 23.0 + 8.0, 0.0, 31.0) / 31.0));
}
/** 取出来。data 是 colortex1 的前两个数，param 是 readSurface 给的。 */
void openWater(vec2 data, float param, out vec3 n, out vec2 lm, out vec3 tint, out float grain) {
    uint a = uint(data.x * 65535.0 + 0.5), b = uint(data.y * 65535.0 + 0.5);
    int face = int(a & 255u), s = max(face - 5, 0);
    n = face >= 5 ? normalize(vec3(float(s / 15 - 7) / 7.0, 1.0, float(s % 15 - 7) / 7.0)) : face == 4 ? vec3(0.0, -1.0, 0.0) : face >= 2 ? vec3(0.0, 0.0, face == 2 ? 1.0 : -1.0) : vec3(face == 0 ? 1.0 : -1.0, 0.0, 0.0);
    lm = vec2(uvec2(b, b >> 6) & 63u) / 60.0;
    tint = vec3(uvec3(a >> 8, a >> 12, b >> 12) & 15u) / 15.0;
    grain = (param * 31.0 - 8.0) / 23.0;
}

#ifdef NOISE_READY
/** 石油这类浓稠的液体，面朝哪边。油面像一面黑镜子：平着的几乎是平的，只有又大又慢的起伏，映出来的景物连成一片；竖着往下淌的是一道道竖着的褶子，慢慢左右晃。p 是世界里的位置，face 是这个面本来朝哪边。 */
vec3 ooze(vec3 p, vec3 face) {
    bool level = abs(face.y) > 0.6;
    vec3 side = level ? vec3(1.0, 0.0, 0.0) : normalize(vec3(face.z, 0.0, -face.x));
    float sway = level ? 0.0 : 0.45 * textureLod(noisetex, vec2(p.y / 11.0 + hourly(vec2(33.0, 0.0)).x, 0.31), 0.0).r;
    vec2 q = level ? p.xz / 12.0 + hourly(vec2(12.0, 7.0)) : vec2((dot(p, side) + sway) / 4.4, p.y / 40.0) + hourly(vec2(0.0, 29.0)), lean = level ? vec2(0.14) : vec2(2.30, 0.40);
    float h = textureLod(noisetex, q, 0.0).b;
    lean *= vec2(textureLod(noisetex, q + vec2(0.02, 0.0), 0.0).b, textureLod(noisetex, q + vec2(0.0, 0.02), 0.0).b) - h;
    return normalize(face - side * lean.x - (level ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)) * lean.y);
}
/** 太阳、月亮照在油面上的亮光。和水不一样：没有细碎的波，亮的地方又细又利落，旁边马上就黑下去；远处一个像素里装了好几道褶子，亮光跟着摊开、变淡。 */
float oozeShine(vec3 n, vec3 v, vec3 l, float dist) {
    vec3 h = l - v;
    h *= inversesqrt(max(dot(h, h), 1e-8));
    float c = max(dot(n, h), 1e-3), k = max(dot(l, h), 0.1), wide = 0.0009 + sqr(dist * 0.0011), m = 1.0 - k;
    return (0.04 + 0.96 * m * m * m * m * m) / (4.0 * wide * k * k) * exp(-(1.0 / (c * c) - 1.0) / wide) * saturate(dot(n, l));
}
#endif

// ---------- 起伏 ----------
const float SWELL_HIGH = 0.07 * WATER_SWELL, SWELL_MOST = 0.095;            // 浪有多高。往上不能超过一格水面离方块顶的那 0.11 格，不然会漫过岸边，露出水的断面
/** 一道长浪：k 是朝哪边、多密，w 是走得多快。返回高低，和往东、往南各有多陡。 */
vec3 oneSwell(vec2 p, vec2 k, float w) { float a = dot(p, k) - swingAt(w * WAVE_SPEED); return vec3(sin(a), k * cos(a)); }
/** 这个地方的水面现在高了多少格，和两个方向的坡度。只看世界坐标和时间，相邻的水面算出来才一样，不会裂开。dist 是离人多远，远处看不出来，慢慢变平。 */
vec3 swell(vec2 p, float dist, float windy) {
    vec3 s = oneSwell(p, vec2(0.445, 0.188), 1.5) * 0.50 + oneSwell(p, vec2(0.416, -0.628), 1.9) * 0.30 + oneSwell(p, vec2(-0.281, 1.087), 2.4) * 0.20;
    return vec3(s.x - 0.35, s.yz) * SWELL_HIGH * (1.0 + 0.4 * windy) * (1.0 - smoothstep(60.0, 105.0, dist));
}
