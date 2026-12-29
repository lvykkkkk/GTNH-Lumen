// 到处要用的小工具
#include "/lib/settings.glsl"

#define PI 3.14159265
#define saturate(x) clamp(x, 0.0, 1.0)
// 自带的 smoothstep 规定前一个数要比后一个小，倒着写的结果没有定义，有的显卡会出错。这里到处都有倒着写的，换成自己的
float ramp(float a, float b, float x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec2 ramp(float a, float b, vec2 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec3 ramp(float a, float b, vec3 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec4 ramp(float a, float b, vec4 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec2 ramp(vec2 a, vec2 b, vec2 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec3 ramp(vec3 a, vec3 b, vec3 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec4 ramp(vec4 a, vec4 b, vec4 x) { x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
#define smoothstep ramp

uniform int frameCounter;
uniform float viewWidth, viewHeight, far, near, frameTimeCounter, rainStrength, wetness;
#include "/lib/notes.glsl"
uniform mat4 gbufferProjection, gbufferProjectionInverse, gbufferModelView, gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float screenBrightness;          // 游戏设置里的“亮度”，0 到 1，洞里和夜里有多亮跟着它走

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
// 游戏的计时每小时归零一次。会动的东西都要在一小时里刚好转整圈，不然到了那一刻会突然跳一下
/** 贴图往前滚：k 是一小时滚多少圈（取整），返回现在滚到哪。 */
vec2 hourly(vec2 k) { return fract(frameTimeCounter * (floor(k + 0.5) / 3600.0)); }
/** 来回摆：w 是一秒转多少弧度，凑成一小时整圈，返回现在的相位。 */
float swingAt(float w) { return frameTimeCounter * (floor(w * 572.9578 + 0.5) / 572.9578); }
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
float packSnowTop(float lit) { return 1.0 - (1.0 - lit) * 0.0015 - 0.009; }                  // 真的雪块、薄雪的顶面，carvedSide 是 3：上面不用再画一层积雪
int carvedSide(float a) { return int((1.0 - a) / 0.003 + 0.02); }
float unpackCarve(float a) { return saturate(1.0 - (1.0 - a - float(carvedSide(a)) * 0.003) / 0.0015); }
/** 读出来。返回 false 就是乱码。 */
bool readSurface(vec4 data, out vec3 n, out vec2 lm, out int mat, out float param) {
    uint z = uint(data.z * 65535.0 + 0.5), f = uint(data.x * 65535.0 + 0.5);
    mat = int(z & 15u);
    param = float(z >> 4 & 31u) / 31.0;
    lm = unpack2(data.y);
    n = octDecode(unpack2(data.x));
    return z >> 9 == ((f ^ f >> 7 ^ (z & 511u) * 37u ^ 85u) & 127u) && data.a > 0.9885;                 // 和 surfaceTag 同一套算式
}

// ---------- 坐标 ----------

vec3 viewFromScreen(vec3 screen) {
    vec3 ndc = screen * 2.0 - 1.0;
    vec4 v = vec4(gbufferProjectionInverse[0].x * ndc.x + gbufferProjectionInverse[3].x, gbufferProjectionInverse[1].y * ndc.y + gbufferProjectionInverse[3].y, gbufferProjectionInverse[3].z, gbufferProjectionInverse[2].w * ndc.z + gbufferProjectionInverse[3].w);
    return v.xyz / v.w;
}
vec3 worldFromView(vec3 view) { return mat3(gbufferModelViewInverse) * view + gbufferModelViewInverse[3].xyz; }     // 以人为原点
#ifdef LIFELIKE
/** 现实风格：贴图里的草木绿得发亮，真的草偏黄、偏暗、没那么艳。别的颜色只收一点点。 */
vec3 natural(vec3 c) {
    float l = luma(c), green = saturate((c.g - max(c.r, c.b)) / max(c.g, 1e-3) * 1.7);
    return mix(c, l * mix(vec3(1.0), vec3(1.16, 1.0, 0.62), green), 0.10 + 0.42 * green) * (1.0 - 0.16 * green);
}
#else
vec3 natural(vec3 c) { return c; }
#endif
#if defined PIXEL_SHADE || defined PIXEL_WAVES
/** 像素风格：把一个点挪到它那一小格的正中间，同一格里光照就都一样。face 是那个面朝哪边，顺着这个方向不动。size 是一格方块分成几份。world 以人为原点。 */
vec3 toPixel(vec3 world, vec3 face, float size) {
    vec3 a = abs(face), hold = a.y >= max(a.x, a.z) ? vec3(0.0, 1.0, 0.0) : a.x >= a.z ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0), base = cameraPosition - floor(cameraPosition), p = world + base;         // 只加人在这一格里的零头，走到再远的地方也算得准
    return mix((floor(p * size) + 0.5) / size, p, hold) - base;
}
/** 离得远的，一小格不到两个屏幕像素就会闪，改用大一些的格子。 */
float pixelSize(float dist) { return 16.0 / exp2(clamp(floor(log2(max(dist, 1.0) * 1440.0 / max(viewHeight, 480.0) / 26.0)) + 1.0, 0.0, 4.0)); }
/** 一小格一个随机数。沿着面往外挪一点点再取整，正好落在整数上的面才不会一会儿算这格、一会儿算那格。 */
float pixelNoise(vec3 world, vec3 face, float size, int frame) { vec3 p = floor((world + cameraPosition - floor(cameraPosition) + face * 0.02) * size); return fract(fract(dot(p, vec3(0.7548777, 0.5698403, 0.4338837))) * 47.0 + float(frame & 63) * 0.6180340); }
#endif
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

/** 这一帧挪几分之几个像素，八帧一轮。八个位置压在两个整数里，每个占四位：写成数组的话，显卡每画一个点都要先把整个数组搬进一块很慢的内存，再从那里查。 */
vec2 jitterStep(int frame) { int k = (frame & 7) << 2; return vec2(float(0xFB135D79u >> k & 15u), float(0xF17D39B5u >> k & 15u)) * 0.125 - 1.0; }
vec2 jitterAt(int frame) {
#ifdef TAA
    return jitterStep(frame) / vec2(viewWidth, viewHeight);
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
