// 雪、冰、沙子上一闪一闪的小亮点
#define M_GLINT 14                          // 材质编号：这一小格正好把太阳照进眼睛里，param 是有多亮

/** 这一小格闪不闪，0 到 1。每一小格都当成一片朝着随便哪边的小镜子，太阳、镜子、眼睛刚好对上的才亮；人一走动，对上的就换了一批。
    place 以人为原点，n 是这个面朝哪边，dir 是视线，light 是往太阳（月亮）去的方向。coarse 是一个屏幕像素盖住几小格，much 是亮点有多密：夜里周围都暗，一样密的话像噪点。 */
float glintAt(vec3 place, vec3 n, vec3 dir, vec3 light, float coarse, float much) {
    float near = smoothstep(1.10, 0.55, coarse);                       // 一小格还不到一个屏幕像素的地方会闪成噪点，不画
    if (near <= 0.0 || dot(n, light) < 0.05) return 0.0;
    vec3 base = floor(cameraPosition);
    ivec3 c = ivec3(floor((place + (cameraPosition - base) - n * 0.02) * 16.0)) + ivec3(base) * 16;
    uint h = uint(c.x) * 2654435769u ^ uint(c.y) * 1597334677u ^ uint(c.z) * 2246822519u;                 // 用整数算，走到多远的地方都准
    h ^= h >> 15; h *= 3266489917u; h ^= h >> 13; h *= 2246822519u; h ^= h >> 16;
    if (float(h & 255u) >= 72.0 * SNOW_SPARKLE * much) return 0.0;
    vec3 lean = vec3(float(h >> 8 & 255u), float(h >> 16 & 255u), float(h >> 24 & 255u)) / 127.5 - 1.0;
    return smoothstep(0.9930, 0.9975, dot(normalize(n + lean * 0.8), normalize(light - dir))) * near;
}
const float GLINT_LIGHT = 4.0;              // 亮点比晒着太阳的白墙亮几倍
