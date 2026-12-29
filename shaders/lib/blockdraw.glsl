// 画方块云要用的：一条视线怎么算。画法分三步（都挂在 deferred1 上）：
// 一、knots.csh：每隔四个像素走一条视线，记下颜色（knot）和多远。二、blocks.csh：四个像素见方的小格，四角差不多的不用再算，用的时候从格点匀（blocks.glsl）；不一样的记进名单。三、edges.csh：名单上的小格（方块的边都在这里）一个像素一个像素地算；很远的两个像素见方算一条。
// 每帧整张现画，不和上一帧混：以前和写实的云一样每帧只算十六分之一，别的从上一帧搬，可方块的边是一刀切的，搬的时候远近稍微估不准，边就拖成一道道毛的，离云越近越糊，还看得出一格格的印子。
// 抗锯齿交给最后那一步（taa.fsh），它照着 block_far 里记的远近，跟着云挪旧画面
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#ifdef FOR_CLOUDS                                // 只有第一步要算这一帧的光
#include "/lib/env.glsl"
#endif
#define WEATHER_HERE
#include "/lib/clouds.glsl"
#ifdef BLOCKS_HALF
const int EACH = 2;                              // block_img 上一格是屏幕上几个像素
#else
const int EACH = 1;
#endif
vec3 sunDir, lightDir, lightColor, skyLight, bounce;
ivec2 screen() { return ivec2(viewWidth, viewHeight) / EACH; }                                        // block_img 有多大
/** 小格的分法每帧错开一点，比四个像素还细的东西才不会老是漏在格点中间。第 c 格从第几个像素开始。 */
ivec2 cellAt(ivec2 c) { return c * 4 - (ivec2(frameCounter * 5, frameCounter * 7) >> 2 & 3); }
vec2 placed(vec2 px) { return (px + 0.5) / vec2(screen()) - jitter() * 0.5; }                   // 跟着抗锯齿抖，叠起来边上才不是锯齿
vec3 lookAt(vec2 px) { vec3 d = normalize(worldFromView(viewFromScreen(vec3(placed(px), 1.0))) - gbufferModelViewInverse[3].xyz); if (abs(d.y) < 1e-4) d.y = 1e-4; return d; }
/** 老老实实算一条视线。limit 是后面的地形有多远；past 是低云最远找到哪。返回颜色和还能透过来多少，away_ 是云有多远。 */
vec4 drawn(vec3 dir, float limit, float past, out float away_) {
    vec4 now = vec4(0.0, 0.0, 0.0, 1.0);
    away_ = NOTHING;
    if (dir.y <= 0.015 && eyeHigh(keptWeather) <= CLOUD_LOW) return now;
    vec3 light, top, low;
    cloudLight(dir, sunDir, lightDir, lightColor, skyLight, bounce, light, top, low);
    now = cloudMarch(cameraPosition, dir, min(limit, past), lightDir, light, top, low, 0.0);
    if (now.a < 0.98) away_ = cloudFirst;
    if (limit > 1e8 && now.a > 0.02 && dir.y > 0.03 && keptWeather.scales > 0.01) {                        // 高处的高积云，在低云后面
        vec4 high = flockMarch(cameraPosition, dir, sunDir, lightDir, lightColor, skyLight, bounce);
        high.a *= mix(0.60, 1.0, smoothstep(-0.12, 0.04, sunDir.y));                                      // 夜里透一些，别把星星全挡了
        if (high.a > 0.02) away_ = min(away_, cloudFirst);
        now = vec4(now.rgb + high.rgb * high.a * now.a, now.a * (1.0 - high.a));
    }
    return now;
}
