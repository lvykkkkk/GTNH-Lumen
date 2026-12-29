// 远处的山挡住太阳。光影拿不到整张地形，就从每帧的深度图里攒：看见哪里，就记下哪里有多高。
//   notes_img  从 RIDGE_NOTES 起 256 见方，一格管 16 格见方的地：高 16 位是见过的最高处，低 16 位认是世界里的哪一块（人走远了，同一格会换成别处的地）
//   ridge_img  左上角 258 见方，也是一格管 16 格地：r 是低于多少格就晒不到太阳，g 是那里的山有多高。首尾相接，最外一圈是对面那一排的复制品，插值才接得上
//              从第 AIR_ROW 行起是眼前的空气：画面分成 96×54 块，由近到远 32 层，每层一张小图。记的是从眼睛到那里，路上有几成空气晒得到太阳；r 是这一层开头，g 是末尾，取一次就能插出中间
// 都由 ridge.csh 写。
// 装了配套模组和远景模组时，高度由模组写（Hills.java）：四面八方真正的地面，树不算；这时候地面、水面也照它算晒不晒得到。自己攒的分不清山和树，只拿来算空气。
#ifndef RIDGE_READY
#define RIDGE_READY
#if defined DISTANT_HORIZONS && !defined NETHER && !defined END && !defined OTHER
#define RIDGES
#endif
#ifdef RIDGES
const float RIDGE_CELL = 16.0, AIR_FAR = 2400.0;
const int AIR_ROW = 258, AIR_LAYERS = 32, AIR_ACROSS = 8, RIDGE_FLAG = 31;                    // RIDGE_FLAG：notes_img 第 0 行第几个数是“模组写好了”的记号
const ivec2 RIDGE_NOTES = ivec2(768, 513), AIR_TILE = ivec2(96, 54), RIDGE_GIVEN = ivec2(300, 0);          // RIDGE_GIVEN：ridge_img 的这一点，r 是上面那个记号，g 见 hillsNow
uniform sampler2D ridge_at;
uniform ivec3 cameraPositionInt;                    // 离出生点三万格以外，加载器会把 cameraPosition 挪掉一截；这两个是原样的，才和模组写的对得上
uniform vec3 cameraPositionFract;
ivec2 ridgeMid() { return cameraPositionInt.xz >> 4; }
/** 这一处低于多少格就在山影里，和地面有多高。at 以人为原点。 */
vec2 ridgeAt(vec2 at) { return textureLod(ridge_at, (fract((vec2(cameraPositionInt.xz & 4095) + cameraPositionFract.xz + at) / 4096.0) * 256.0 + 1.0) / vec2(textureSize(ridge_at, 0)), 0.0).rg; }
/** 这一点有没有被远处的山挡住太阳，1 是没有。world 以人为原点。图里一格 16 格宽，高低有出入，拿不准的都算晒得到。 */
float ridgeLit(vec3 world) {
    if (MOUNTAIN_SHADE <= 0.0 || texelFetch(ridge_at, RIDGE_GIVEN, 0).r < 0.5) return 1.0;
    return 1.0 - MOUNTAIN_SHADE * (1.0 - max(smoothstep(-18.0, 0.0, world.y + cameraPosition.y - ridgeAt(world.xz).r), smoothstep(1700.0, 1950.0, max(abs(world.x), abs(world.z)))));
}
/** 眼前这片空气里有没有哪里在山影里，乘上菜单里的强度。ridge.csh 每帧数一遍：大白天、月亮高挂、下雨的时候多半一处也没有，是 0，整个画面都不用查 airLit。
    全屏的程序在顶点里问一次就够。 */
float hillsNow() { return MOUNTAIN_SHADE > 0.0 ? MOUNTAIN_SHADE * texelFetch(ridge_at, RIDGE_GIVEN, 0).g : 0.0; }
/** 从眼睛往画面上 at 这个位置（0 到 1）看出去 dist 格，路上的空气有几成晒得到太阳。much 是 hillsNow。 */
float airLit(vec2 at, float dist, float much) {
    if (much <= 0.0) return 1.0;
    float s = sqrt(clamp(dist / AIR_FAR, 0.0, 0.9999)) * float(AIR_LAYERS), k = floor(s);
    vec2 tile = vec2(mod(k, float(AIR_ACROSS)), floor(k / float(AIR_ACROSS))) * vec2(AIR_TILE) + vec2(0.0, float(AIR_ROW));
    vec2 two = textureLod(ridge_at, (tile + clamp(at * vec2(AIR_TILE), vec2(0.5), vec2(AIR_TILE) - 0.5)) / vec2(textureSize(ridge_at, 0)), 0.0).rg;
    return 1.0 - much * (1.0 - mix(two.x, two.y, s - k));
}
#else
float ridgeLit(vec3 world) { return 1.0; }
float hillsNow() { return 0.0; }
float airLit(vec2 at, float dist, float much) { return 1.0; }
#endif
#endif
