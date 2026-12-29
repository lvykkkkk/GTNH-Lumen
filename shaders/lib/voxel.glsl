// 彩色灯光。人周围 128×64×128 格（“彩色灯光范围”调大就是 256×128×256），每格记着有没有方块、亮什么颜色的灯，光每帧往旁边传一格。
// 只管颜色：有多亮还是看游戏自己的方块光，所以不会漏光，模组的灯也不会对不上。
// 格子跟着世界坐标走（取余数），人走动时不用搬数据。

#if LAMP_RANGE == 1
const ivec3 VOX = ivec3(256, 128, 256);
#else
const ivec3 VOX = ivec3(128, 64, 128);
#endif

bool nearEnough(vec3 p) { return all(lessThan(abs(p), vec3(VOX) * 0.5 - 1.5)); }                    // p 以人为原点
ivec3 voxelCell(vec3 p) { return ivec3(floor(p + cameraPosition)) & (VOX - 1); }
uint voxelStamp() { return uint(frameCounter) & 255u; }

// 每格 32 位：0-1 有没有实心方块、是不是灯；2-5 多亮（不是灯却写着 1 的是染色玻璃，写着 2 的是甘蔗、竹子，写着 3 的是水，写着 4 的是地上薄薄一层雪，写着 5 的是树叶，写着 6 的是石油这类浓稠的液体）；6-23 颜色；24-31 什么时候记的
uint packVoxel(bool solid, int level, vec3 c) {
    uint v = (solid ? 1u : 0u) | voxelStamp() << 24;
    if (level > 0) {
        uvec3 q = uvec3(saturate(c) * 63.0 + 0.5);
        v |= 2u | uint(min(level, 15)) << 2 | q.r << 6 | q.g << 12 | q.b << 18;
    }
    return v;
}
uint packGlass(vec3 c) { uvec3 q = uvec3(saturate(c) * 63.0 + 0.5); return 4u | q.r << 6 | q.g << 12 | q.b << 18 | voxelStamp() << 24; }
bool isGlass(uint v) { return (v & 63u) == 4u; }
uint packStalk() { return 8u | voxelStamp() << 24; }                    // 一节一节往上叠的植物：甘蔗、竹子
bool isStalk(uint v) { return (v & 63u) == 8u; }
uint packWater() { return 12u | voxelStamp() << 24; }                   // 水面，标刷怪的地方时要知道哪里在水底
bool isWater(uint v) { return (v & 63u) == 12u; }
uint packSnow() { return 16u | voxelStamp() << 24; }                    // 原版那层薄雪
bool isSnow(uint v) { return (v & 63u) == 16u; }
uint packLeaf() { return 20u | voxelStamp() << 24; }                    // 树叶：上面的薄雪要留着厚度
bool isLeaf(uint v) { return (v & 63u) == 20u; }
uint packThick(vec3 c) { uvec3 q = uvec3(saturate(c) * 63.0 + 0.5); return 24u | q.r << 6 | q.g << 12 | q.b << 18 | voxelStamp() << 24; }              // 浓稠的液体：人泡在里面时，要知道是什么颜色
bool isThick(uint v) { return (v & 63u) == 24u; }
const float NO_GLASS = -9999.0;
/** 附近最高的一块染色玻璃在多高，没有就是 NO_GLASS。每帧只查一半的格子，所以两帧合起来看。 */
float highestGlass(usampler2D at, vec3 lightColor) {                 // at 是 notes_at
    uint top = max(texelFetch(at, ivec2((frameCounter & 3) + GLASS_NOTES, 0), 0).r, texelFetch(at, ivec2(((frameCounter + 3) & 3) + GLASS_NOTES, 0), 0).r);
    return top > 0u && dot(lightColor, vec3(1.0)) > 1e-4 ? float(top) - 4096.0 : NO_GLASS;
}

/** 这盏灯是什么颜色。常见的写死，其他的看贴图的平均色 c，所以模组的彩灯不用一个个登记。 */
vec3 lampColor(int id, vec3 c) {
    if (id == 10021) return max(mix(vec3(1.0), vec3(1.00, 0.70, 0.44), TORCH_WARMTH), vec3(0.02));         // 火把，和 light.glsl 的 TORCH_COLOR 一样
    if (id == 10011) return vec3(1.00, 0.36, 0.08);         // 岩浆
    if (id == 10022) return vec3(1.00, 0.42, 0.12);         // 火、炉子
    if (id == 10023) return vec3(1.00, 0.10, 0.05);         // 红石
    if (id == 10024) return vec3(0.22, 0.72, 1.00);         // 灵魂火
    if (id == 10025) return vec3(0.55, 0.18, 1.00);         // 传送门
    c = max(mix(vec3(luma(c)), c, 1.25), vec3(0.0));
    if (c.r >= c.g) c.g = min(c.g, c.r * 0.62 + c.b * 0.38);                    // 黄灯偏暖一点，暗处才不会发绿
    return c / max(max(c.r, max(c.g, c.b)), 1e-3);
}
/** 阳光穿过这种玻璃剩下多少。c 是贴图的平均色。 */
vec3 glassColor(vec3 c) {
    float peak = max(c.r, max(c.g, c.b));
    return c / max(peak, 0.05) * mix(0.25, 0.95, smoothstep(0.02, 0.35, peak));
}

vec3 voxelColor(uint v) { return vec3(uvec3(v >> 6, v >> 12, v >> 18) & 63u) / 63.0; }
