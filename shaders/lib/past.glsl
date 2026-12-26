// 抗锯齿叠好的画面怎么存进 colortex2。一个像素只占 32 位，读写都比半精度浮点省一半带宽，抗锯齿、泛光、最后那几步全是卡在带宽上的。
// 先压到 0 到 1（再亮的也装得下），再开方，让暗处分得细：一级不到屏幕上的三分之一级。存的时候掺一点噪声再取整，
// 不然一帧只改百分之几的那点变化会被抹掉，渐变的天空会停在一道道色带上。
// 开了景深（要一级级缩小着读）、金属的倒影（光照那一步直接读上一帧）时，还是原样存成浮点。格式在 settings.glsl 里跟着变
#ifdef SCENE_PACKED
/** 存。c 已经压到 0 到 1 了，noise 是这个像素这一帧的噪声。 */
vec3 packScene(vec3 squeezed, float noise) { return sqrt(max(squeezed, vec3(0.0))) + (noise - 0.5) * vec3(1.0, -1.0, 1.0) / 1023.0; }
/** 取出来，还是压着的。 */
vec3 openSqueezed(vec3 e) { return e * e; }
/** 取出来，换回原来的亮度。 */
vec3 openScene(vec3 e) { e *= e; return e / max(1.0 - max(e.r, max(e.g, e.b)), 1e-3); }
#else
vec3 packScene(vec3 squeezed, float noise) { return max(squeezed, vec3(0.0)) / max(1.0 - max(squeezed.r, max(squeezed.g, squeezed.b)), 1e-3); }
vec3 openSqueezed(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 openScene(vec3 c) { return c; }
#endif
