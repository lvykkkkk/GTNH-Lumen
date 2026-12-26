// 画水分成四小步，都是计算着色器，挨个挂在 composite 上：
//   pool1  这一帧到处都一样的数，算一次存在这里
//   pool2  把画面分成 16×8 的小块，找出哪些有水、哪些只有粒子和雨雪，记成两张单子
//   water2 只画有水的那些小块
//   pool3  只画有粒子、没有水的那些小块
// 画好的放在 pool_at，下一步抗锯齿读画面时，照着 colortex7 上的记号挑。眼前没有水、没有粒子时，几步加起来几乎不花时间；
// 以前是整屏跑一个大程序，没有水的地方也要照着画水的那一大段占寄存器排队
// 单子和这些数存在两张小图里，不用缓冲区：缓冲区可能放在内存而不是显存，每个像素都去读的话，湖边一帧要多花二十几毫秒
//   pool_frame  16×1，这一帧到处都一样的数，见 pool1
//   pool_list   第一行头两个数是两张单子各有几块，从第二行起是单子：有水的从前往后记，只有粒子的从后往前记。一块一个数：低 16 位横着第几块，高 16 位竖着第几块
ivec2 poolSeat(uint i) { return ivec2(int(i & 1023u), 1 + int(i >> 10)); }
#ifndef POOL_WRITES_FRAME
uniform sampler2D pool_frame_at;
#define poolFrame(i) texelFetch(pool_frame_at, ivec2(i, 0), 0)
#endif
#ifndef POOL_WRITES_LIST
uniform usampler2D pool_list_at;
uint poolJobs(int i) { return texelFetch(pool_list_at, ivec2(i, 0), 0).r; }
uint poolTile(uint i) { return texelFetch(pool_list_at, poolSeat(i), 0).r; }
#endif
const ivec2 POOL_TILE = ivec2(16, 8);
// 画的时候按画面大小派活，一组只管一小块，第几组就领单子上的第几块，领不到的一开工就结束。
// 不能少派几组、让每组一块接一块地领：显卡干不满，湖边要慢二十多倍。也不照着单子的长度派（间接派发）：加载器没等前一步写完，读到的长度是旧的
uint poolCrew() { return gl_WorkGroupID.y * gl_NumWorkGroups.x + gl_WorkGroupID.x; }
/** 单子上的一块从哪个像素开始。 */
ivec2 poolCorner(uint tile) { return ivec2(tile & 65535u, tile >> 16) * POOL_TILE; }
const uint POOL_LAST = 524287u;     // 和 shaders.properties 里 pool_list 的大小对得上，够 8K 的画面用
const float POOL_AIR = 1.0 / 255.0, POOL_WATER = 0.6;         // colortex7 第二个数上的记号：粒子和雨雪每盖一层加 1/255，水加 0.6
