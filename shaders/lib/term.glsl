// 气候跟着节气轻轻变：天色、云、雾、阳光各加减一点（菜单里“季节和节气”那一页）。现在是哪一段、到了几成，shaders.properties 照日子算好了
#ifndef TERM_READY
#define TERM_READY
#ifdef SEASONAL
uniform float term_spring, term_summer, term_autumn, term_winter;            // 立春到清明、夏至前后、白露到霜降、小雪到大寒。中间的日子都是 0
const bool TERMED = TERM_CLIMATE > 0.0;
/** 四段各要加减多少，按现在的日子取。 */
float byTerm(float spring, float summer, float autumn, float winter) { return dot(vec4(term_spring, term_summer, term_autumn, term_winter), vec4(spring, summer, autumn, winter)) * TERM_CLIMATE; }
#else
const bool TERMED = false;
float byTerm(float spring, float summer, float autumn, float winter) { return 0.0; }
#endif

/** 太阳、月亮、星空绕着哪根轴转。平常当成正南正北；太阳跟着节气走的时候，这根轴和住得多偏北有关，方的太阳、月亮的圆缺才摆得正。 */
#if defined SEASONAL && defined SUN_SEASON
#if LATITUDE == 2
const vec2 POLE = vec2(0.8192, 0.5736);
#elif LATITUDE == 3
const vec2 POLE = vec2(0.9272, 0.3746);
#else
const vec2 POLE = vec2(0.5736, 0.8192);
#endif
#if HEMISPHERE == 1
const vec3 SKY_AXIS = vec3(0.0, POLE.x, POLE.y);
#else
const vec3 SKY_AXIS = vec3(0.0, 0.0 - POLE.x, POLE.y);
#endif
#else
const vec3 SKY_AXIS = vec3(0.0, 0.0, 1.0);
#endif
#endif
