// 取方块云画好的图，怎么画的见 blockdraw.glsl。颜色已经乘过盖住多少，第四个数是背后还能透过来多少光
#if defined FRESH_CLOUDS && !defined BLOCKS_READY
#define BLOCKS_READY
uniform sampler2D block_at, knot_at;
uniform usampler2D cells_at;
ivec2 cellShift() { return ivec2(frameCounter * 5, frameCounter * 7) >> 2 & 3; }                       // 小格的分法每帧错开一点，和 blockdraw.glsl 的 cellAt 一样
#ifdef BLOCKS_HALF
const float BLOCK_SCALE = 0.5;
#else
const float BLOCK_SCALE = 1.0;
#endif
/** 屏幕上 at 这个方向的方块云，从格点匀出来：粗一些，但是被地形挡着的地方也有。倒影用。 */
vec4 blocksBehind(vec2 at) { return textureLod(knot_at, ((at * vec2(viewWidth, viewHeight) * BLOCK_SCALE - 0.5 + vec2(cellShift())) * 0.25 + 0.5) / vec2(textureSize(knot_at, 0)), 0.0); }
/** 屏幕上第 px 个像素前面的方块云。 */
vec4 blocksAt(ivec2 px) {
    ivec2 p = min(ivec2(vec2(px) * BLOCK_SCALE), ivec2(vec2(viewWidth, viewHeight) * BLOCK_SCALE) - 1);
    return texelFetch(cells_at, roughCell(p + cellShift() >> 2), 0).r != 0u ? texelFetch(block_at, p, 0) : blocksBehind((vec2(px) + 0.5) / vec2(viewWidth, viewHeight));
}
#endif
