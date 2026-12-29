// 各步之间互相留的记号，零碎的都并在这几张图里。
// 加载器最多只认 16 张自定义图像（Angelica 的 ShaderProperties 里写死的），第 17 张起不建，只在日志里说一句，用到它的地方全读出 0，整屏就是黑的。往 shaders.properties 里再加图像前先数一数，tools/check.py 也会数。
//   notes_img  1024×833，大小不变；开着像素云时更高（远一档的还更宽）。第 0 行是几个数：0、1 画水的两张单子各有几块（pool.glsl）；8、9 方块云的两张名单各有几格（blocks.csh）；28 景深对焦在多远（pool1.csh）；29 从人这里看太阳有没有云挡着、30 上次卡顿后补画是第几帧（dusk.csh）；16 到 23 附近有没有染色玻璃、薄雪（voxels.csh）；24 到 27 眼前的山影有多重，四帧轮着记（ridge.csh）；31 配套模组写好了地面高度（Hills.java）。再往下从 (768, 513) 起 256 见方是地面高度，见 ridge.glsl。
//              第 1 到 512 行是画水的单子。再往下，左边 256 见方是云场每根柱子里装的是哪一格（skyfield.csh），右边 320 见方是方块云每一小片里装的是哪一片（bricks.csh）。
//              第 833 行起，像素云每一竖列哪几层有长满的方块，一位一层：先是第 0 到 31 层，再是第 16 到 47 层，各 WALL+1 见方，最后一行一列重复头一行一列
//   cells_img  跟着画面大小走，从上往下四段，每段高 cellRows()：方块云的名单；每个格点看到的云有多远，存的是浮点数的原样；每个小格要不要一个个像素算（0 不用，1 要，2 很远、粗一些算）；天空那一层哪些小块马上要算（cloud.fsh）；这一段的右边一半记变天时哪些小块变得快
//   frame_img  32×1，这一帧到处都一样的数：0 到 15 画水用（pool1.csh），16 到 24 画方块云用（knots.csh）
//   tops_img   512×832。上面 512 见方是高处的高积云每一列有多鼓；从第 TOPS_LOW 行起，像素云记四格见方里从下到上六个大格各有没有方块（一位一个），光雾方块记四格、十六格见方里最高的有多高（bricks.csh）
#ifndef NOTES_READY
#define NOTES_READY
const int BLOCK_NOTES = 8, GLASS_NOTES = 16, SNOW_NOTES = 20, HILL_NOTES = 24, FOCUS_NOTE = 28, SUN_NOTE = 29, STALL_NOTE = 30, BLOCK_FRAME = 16, TOPS_LOW = 512;
const ivec2 FIELD_NOTES = ivec2(0, 513), BRICK_NOTES = ivec2(256, 513), PILE_NOTES = ivec2(0, 833);
uniform usampler2D notes_at;
int cellRows() { return int(viewHeight) / 4 + 4; }
ivec2 farCell(ivec2 c) { return ivec2(c.x, c.y + cellRows()); }
ivec2 roughCell(ivec2 c) { return ivec2(c.x, c.y + cellRows() * 2); }
ivec2 skyCell(ivec2 c) { return ivec2(c.x, c.y + cellRows() * 3); }
ivec2 rushCell(ivec2 c) { return skyCell(max(c, 0)) + ivec2(int(viewWidth) / 8 + 1, 0); }
// 方块云要一个个像素算的小格（blocks.csh 记在 roughCell 里：1 是近的，2 是很远的），每帧只算一部分像素，其余先抄旁边的，下一帧换一批；抗锯齿只信真正算过的（taa.fsh），叠起来还是每个像素都算过。关了抗锯齿就每个都算。
// 抗锯齿的抖动八帧一轮，这里每八帧多错开一步，不然一个像素老是碰上同样的几种抖动
int cloudBeat() { return frameCounter + (frameCounter >> 3); }
/** 很远的，两个像素见方里这一帧算哪一个。 */
ivec2 farBeat() { int i = cloudBeat() & 3; return ivec2(i == 1 || i == 2 ? 1 : 0, i == 1 || i == 3 ? 1 : 0); }
/** 第 px 个像素这一帧有没有真的算过。按在屏幕上的位置轮，不按小格：小格自己每帧也在错位，两样凑到一起，有的像素会老是轮不上。 */
bool drawnNow(ivec2 px, uint kind) { return kind == 2u ? (px & 1) == farBeat() : (px.x + px.y + cloudBeat() & 1) == 0; }
#endif
