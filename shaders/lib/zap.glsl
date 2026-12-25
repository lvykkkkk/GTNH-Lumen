// 闪电是什么颜色。云里的闪光、照在地上的光、劈下来的那一道一起变。几种颜色一样亮
#if LIGHTNING_COLOR == 1                 // 紫
const vec3 ZAP_TINT = vec3(1.00, 0.58, 1.45), BOLT_TINT = vec3(0.92, 0.74, 1.06);
#elif LIGHTNING_COLOR == 2               // 蓝
const vec3 ZAP_TINT = vec3(0.30, 0.74, 1.90), BOLT_TINT = vec3(0.62, 0.86, 1.12);
#elif LIGHTNING_COLOR == 3               // 金
const vec3 ZAP_TINT = vec3(1.15, 0.66, 0.22), BOLT_TINT = vec3(1.10, 0.90, 0.58);
#elif LIGHTNING_COLOR == 4               // 红
const vec3 ZAP_TINT = vec3(2.10, 0.36, 0.25), BOLT_TINT = vec3(1.16, 0.64, 0.58);
#else                                    // 自然
const vec3 ZAP_TINT = vec3(0.62, 0.74, 1.00), BOLT_TINT = vec3(1.0);
#endif
