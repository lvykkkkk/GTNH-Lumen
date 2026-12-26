// 积雪那张图（snow_at）怎么存、怎么读。snow.csh 写，light.fsh 读
/** 哪些面归它管：朝上的平地，立体贴图的顶面也算。真的雪（side 是 3）上面不再画一层。 */
bool snowGround(vec3 n, int mat, int side) { return (n.y > 0.9 || side == 2) && side != 3 && mat != M_LEAF && mat != M_PLANT && mat != M_ENTITY && mat != M_LAVA && mat != M_GLOW && mat != M_LIT; }
/** laid 是这里盖着雪没有（远处是盖了几成），grain 是这一小格的深浅，deep 是脚印把它踩下去几小格，lit、open 是晒不晒得到太阳、看得见多少天，n 是雪面朝哪边（总是朝上的）。全是 0 就是这里不用管。 */
uvec2 packLaid(float laid, float grain, float deep, float lit, float open, vec3 n) {
    uvec4 q = uvec4(saturate(vec4(laid, grain, lit, open)) * 255.0 + 0.5);
    uvec2 way = uvec2(saturate(n.xz * 0.5 + 0.5) * 4095.0 + 0.5);
    return uvec2(1u | uint(min(deep * 20.0, 127.0) + 0.5) << 1 | q.x << 8 | q.y << 16 | q.z << 24, way.x | way.y << 12 | q.w << 24);
}
void unpackLaid(uvec2 v, out float laid, out float grain, out float deep, out float lit, out float open, out vec3 n) {
    laid = float(v.x >> 8 & 255u) / 255.0;
    grain = float(v.x >> 16 & 255u) / 255.0;
    deep = float(v.x >> 1 & 127u) / 20.0;
    lit = float(v.x >> 24) / 255.0;
    open = float(v.y >> 24) / 255.0;
    n.xz = vec2(v.y & 4095u, v.y >> 12 & 4095u) / 4095.0 * 2.0 - 1.0;
    n.y = sqrt(max(1.0 - dot(n.xz, n.xz), 0.0));
}
