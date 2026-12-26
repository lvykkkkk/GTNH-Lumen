// 地形的每个面有一些处处一样的数，顶点着色器算一次，记成几位数交给像素：传给像素的数每一个都要花显卡时间，能并的都并在一起。
// 只有第 0、2 个顶点的会被用到（一个面分成两个三角形，各认自己的最后一个顶点）。
// face：低 16 位是法线（pack2(octEncode)），再往上 9 位是材质编号和参数，和 surfaceTag 里的一样
// wall：下面这些记号
#define GOES 1u             // 0 到 3 位：同一面墙接着往外长。依次是贴图的左、右、上、下
#define RIMS 16u            // 4 到 7 位：墙到头了，外面是空的。顺序一样
#define LEVELS 256u         // 8 到 11 位：贴图缩小了几级
#define RAISED 4096u        // 普通方块和金属：做凹凸、看材质包
#define MAPPED 8192u        // 材质包里有这张贴图
#define CARVED 16384u       // 贴图够大，做得了视差
#define SNOWY 32768u        // 真的雪
#define SANDY 65536u        // 沙子

/** 两个 16 位的数并成一个，和拆开。 */
uint fold(ivec2 v) { return uint(v.x) & 65535u | uint(v.y) << 16; }
ivec2 unfold(uint v) { return ivec2(int(v & 65535u), int(v >> 16)); }
/** 材质加上校验码，和 surfaceTag 算出来的一样。f 是法线，k 是材质编号和参数。 */
float sealed(uint f, uint k) { return float(k | ((f ^ f >> 7 ^ k * 37u ^ 85u) & 127u) << 9) / 65535.0; }
/** 法线并成 16 位，和 pack2(octEncode(n)) 一样。 */
uint foldNormal(vec3 n) { vec2 e = floor(saturate(octEncode(n)) * 255.0 + 0.5); return uint(e.x) | uint(e.y) << 8; }
vec3 unfoldNormal(uint f) { return octDecode(vec2(float(f & 255u), float(f >> 8 & 255u)) / 255.0); }
uint material(int mat, float param) { return uint(mat) | uint(saturate(param) * 31.0 + 0.5) << 4; }
