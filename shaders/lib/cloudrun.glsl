// 低处的云飘多快。画云要用，抗锯齿跟着云挪旧画面时也要用
#ifndef CLOUDRUN_READY
#define CLOUDRUN_READY
#include "/lib/wind.glsl"
// DAY_ 开头的来自选中的天空预设，和菜单里调的乘在一起
const float PUFF = CLOUD_SIZE * DAY_SIZE, SPAN = 760.0 * PUFF, LOW_FAR = 28.6 * CLOUD_SPEED * SPAN
#ifdef MIXED_CLOUDS
    * 2.5                                                                                                      // 写实的云又高又远，照原来的速度飘就像没动
#endif
    ;            // 大团的噪声一圈多大；低处的云一小时走多少格
#if WIND_SHIFT > 0
/** 云现在每秒走几格，往负的方向。 */
vec2 cloudRun() { return DOWNWIND * (-WIND_PACE * LOW_FAR / 3600.0); }
#else
#ifdef MIXED_CLOUDS
const float LAP = 33600.0 * PUFF;                                                                              // 花纹一圈多大，见 cumulus.glsl
const vec2 RUN = vec2(floor(1.6 * CLOUD_SPEED + 0.5), 0.0);
#else
const float LAP = SPAN;
const vec2 RUN = 2.0 * floor(vec2(14.0, 3.0) * CLOUD_SPEED + 0.5);                                             // 云一小时走过几圈。取偶数，每小时归零的那一下才接得上
#endif
vec2 cloudRun() { return RUN * LAP / 3600.0; }
#endif
#endif
