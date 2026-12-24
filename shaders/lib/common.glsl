// 到处要用的小工具
#include "/lib/settings.glsl"

#define PI 3.14159265
#define saturate(x) clamp(x, 0.0, 1.0)

uniform int frameCounter;
uniform float viewWidth, viewHeight, far, near, frameTimeCounter, rainStrength, wetness;
uniform mat4 gbufferProjection, gbufferProjectionInverse, gbufferModelView, gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float screenBrightness;          // 游戏设置里的“亮度”，0 到 1，洞里和夜里有多亮跟着它走

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float sqr(float x) { return x * x; }
float pow4(float x) { return sqr(x * x); }
vec3 toLinear(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

// ---------- 打包 ----------

float pack2(vec2 v) { return dot(floor(saturate(v) * 255.0 + 0.5), vec2(1.0, 256.0)) / 65535.0; }
vec2 unpack2(float v) { float i = floor(v * 65535.0 + 0.5); float hi = floor(i / 256.0); return vec2(i - hi * 256.0, hi) / 255.0; }

vec2 octEncode(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 s = vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return (n.z < 0.0 ? (1.0 - abs(n.yx)) * s : n.xy) * 0.5 + 0.5;
}
vec3 octDecode(vec2 e) {
    e = e * 2.0 - 1.0;
    vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
    float t = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t);
    return normalize(n);
}

// ---------- 表面的材质，存在 colortex1 ----------
// x 法线，y 方块光和天光，z 材质编号（4 位）、参数（5 位）、校验码（7 位）。
// 有的模组物品自带着色器（鸿蒙之眼、宇宙素、反物质……），画的时候会往这里写进乱码，靠校验码认出来。

float surfaceTag(float face, int mat, float param) {
    uint k = uint(mat) | uint(saturate(param) * 31.0 + 0.5) << 4, f = uint(face * 65535.0 + 0.5);
    return float(k | ((f ^ f >> 7 ^ k * 37u ^ 85u) & 127u) << 9) / 65535.0;
}
/** 立体贴图的凹处被自己挡住了多少太阳，还有方块的这个面本来朝哪边（凹处侧壁的方向已经改掉了，铺雪、积水要知道）：0 是没做立体效果，1 是侧面，2 是顶面。藏在第四个数里（0.992 到 1）。 */
float packCarve(float lit, bool top) { return 1.0 - (1.0 - lit) * 0.0015 - (top ? 0.006 : 0.003); }
int carvedSide(float a) { return int((1.0 - a) / 0.003 + 0.02); }
float unpackCarve(float a) { return saturate(1.0 - (1.0 - a - float(carvedSide(a)) * 0.003) / 0.0015); }
/** 读出来。返回 false 就是乱码。 */
bool readSurface(vec4 data, out vec3 n, out vec2 lm, out int mat, out float param) {
    uint z = uint(data.z * 65535.0 + 0.5);
    mat = int(z & 15u);
    param = float(z >> 4 & 31u) / 31.0;
    lm = unpack2(data.y);
    n = octDecode(unpack2(data.x));
    return abs(surfaceTag(data.x, mat, param) - data.z) < 1e-5 && data.a > 0.99;
}

// ---------- 坐标 ----------

vec3 viewFromScreen(vec3 screen) {
    vec3 ndc = screen * 2.0 - 1.0;
    vec4 v = vec4(gbufferProjectionInverse[0].x * ndc.x + gbufferProjectionInverse[3].x, gbufferProjectionInverse[1].y * ndc.y + gbufferProjectionInverse[3].y, gbufferProjectionInverse[3].z, gbufferProjectionInverse[2].w * ndc.z + gbufferProjectionInverse[3].w);
    return v.xyz / v.w;
}
vec3 worldFromView(vec3 view) { return mat3(gbufferModelViewInverse) * view + gbufferModelViewInverse[3].xyz; }     // 以人为原点
vec3 screenFromView(vec3 view) {
    vec4 c = vec4(gbufferProjection[0].x * view.x + gbufferProjection[2].x * view.z, gbufferProjection[1].y * view.y + gbufferProjection[2].y * view.z, gbufferProjection[2].z * view.z + gbufferProjection[3].z, -view.z);
    return c.xyz / c.w * 0.5 + 0.5;
}
float viewDepth(float depth) { return near * far * 4.0 / (far * 4.0 + near - (depth * 2.0 - 1.0) * (far * 4.0 - near)); }       // 只用来比远近，不要求很准

// ---------- 噪声 ----------

/** 每个像素、每一帧都不同的噪声，配合时域抗锯齿抹平。 */
float ign(vec2 pixel, int frame) {
    pixel += float(frame & 63) * 5.588238;
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}
/** David Hoskins 的 Hash without Sine，MIT 许可，见 THIRD_PARTY.md。 */
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

// ---------- 时域抗锯齿的抖动 ----------

const vec2 JITTER[8] = vec2[8](vec2(0.125, -0.375), vec2(-0.125, 0.375), vec2(0.625, 0.125), vec2(-0.375, -0.625), vec2(-0.625, 0.625), vec2(-0.875, -0.125), vec2(0.375, -0.875), vec2(0.875, 0.875));
vec2 jitterAt(int frame) {
#ifdef TAA
    return JITTER[frame & 7] / vec2(viewWidth, viewHeight);
#else
    return vec2(0.0);
#endif
}
vec2 jitter() { return jitterAt(frameCounter); }

// ---------- 材质编号 ----------
// 存在 colortex1 里，延迟光照按它决定怎么算

#define M_SKY 0             // 没有东西，画天空
#define M_BLOCK 1
#define M_PLANT 2           // 花草：法线朝上，透光
#define M_LEAF 3            // 树叶：透光
#define M_GLOW 4            // 自己发光，亮的地方更亮
#define M_METAL 5           // 有光泽
#define M_ENTITY 6
#define M_LIT 7             // 已经算好颜色，原样显示
#define M_WATER 8
#define M_LAVA 9
#define M_PBR 10            // 材质包里画了反光的：param 前一半是普通东西的光滑度，后一半是金属的
