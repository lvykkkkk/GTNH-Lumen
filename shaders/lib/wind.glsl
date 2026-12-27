// 风往哪边吹。云、雨丝、风雪、草木都用这一份，方向才对得上
// 低处和高处各有一股风，方向差着几十度，都在慢慢地转，也一阵快一阵慢（算式在 shaders.properties 的“风”那一段）。设成固定的，就一直往西，和原版的云一样
#ifndef WIND_READY
#define WIND_READY
#if WIND_SHIFT > 0
uniform float wind_low_x, wind_low_z, wind_high_x, wind_high_z;            // 到现在各吹了多少小时，分成往东、往南。一小时正好回到起点，计时归零那一下接得上
uniform float wind_way_x, wind_way_z, wind_held_x, wind_held_z, wind_pace;
#define WIND_LOW vec2(wind_low_x, wind_low_z)
#define WIND_HIGH vec2(wind_high_x, wind_high_z)
#define DOWNWIND vec2(wind_way_x, wind_way_z)                               // 低处的云往哪边走，长度是 1
#define HELD_WIND vec2(wind_held_x, wind_held_z)                            // 沙尘、风雪往哪边刮：刮着的时候不变
#define WIND_PACE wind_pace                                                // 风比平常快多少，1 是平常
/** 花纹被风带着挪了几圈。wind 是上面两个里的一个；m 的两列，是风往东、往南吹满一小时，花纹各挪几圈。 */
vec2 windborne(vec2 wind, mat2 m) { return m * wind; }
#else
const vec2 WIND_LOW = vec2(0.978, 0.210), WIND_HIGH = vec2(0.860, 0.510);
const vec2 DOWNWIND = vec2(-0.978, -0.210), HELD_WIND = DOWNWIND;
const float WIND_PACE = 1.0;
/** 一小时挪的圈数取整，计时归零那一下才接得上。 */
vec2 windborne(vec2 wind, mat2 m) { return fract(frameTimeCounter / 3600.0 * floor(m * wind + 0.5)); }
#endif
vec2 windborne(vec2 wind, float turns) { return windborne(wind, mat2(turns)); }
#define CROSSWIND vec2(-DOWNWIND.y, DOWNWIND.x)
#endif
