// 游戏刚卡了一下没有（载区块、清内存）。变天时，云在这一下里跳了一大步，这一帧得把立体图和整片天一起补上，不然跳前跳后的小块拼在一起，像棋盘。
// 补一次本身也要花时间，显卡慢的话会被当成又卡了一下：所以补过以后歇八帧。上次是第几帧补的，记在 STALL_NOTE（dusk.csh 写）
#include "/lib/notes.glsl"
uniform float frameTime, frame_usual;                              // 上一帧用了多久；平常一帧多久
bool stalled() {
    if (frameTime <= max(0.03, 2.5 * frame_usual)) return false;
    uint age = (uint(frameCounter) + 720720u - texelFetch(notes_at, ivec2(STALL_NOTE, 0), 0).r) % 720720u;
    return age == 0u || age > 8u;                                  // 0 是这一帧刚记的：几步都得照同一个答案做
}
