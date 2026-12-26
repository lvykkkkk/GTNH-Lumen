// 画水第四步：没有水、只有粒子和雨雪的小块。比画水的程序小得多，下雨时满屏都是雨丝也跑得快
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/distant.glsl"
#include "/lib/pool.glsl"
layout(local_size_x = 16, local_size_y = 8) in;
const vec2 workGroupsRender = vec2(1.0, 1.0);
layout(r11f_g11f_b10f) uniform writeonly image2D pool_img;
uniform sampler2D depthtex0, colortex0, colortex4, colortex7, colortex8, colortex9;
#ifdef LAMP_AIR
uniform sampler2D colortex12;        // 灯周围发亮的空气（half.fsh）
#endif
vec4 toward, light_;                 // 往太阳去的方向和光柱多亮；阳光的颜色
void paint(ivec2 px) {
    if (texelFetch(colortex7, px, 0).g <= 0.0) return;                         // 画面外面读出来也是 0
    vec2 uv = (vec2(px) + 0.5) / vec2(viewWidth, viewHeight), at = uv - jitter() * 0.5;
    vec3 c = texelFetch(colortex0, px, 0).rgb;
    float front = texelFetch(depthtex0, px, 0).r;
    vec3 view = viewFromScreen(vec3(at, front));
    vec4 air = front < 0.56 ? vec4(0.0) : texelFetch(colortex8, px, 0);                         // 手挡在它们前面
    bool behind = front < 1.0 && texelFetch(colortex9, px, 0).r > length(worldFromView(view)) * 1.004 + 0.1;             // 隔着玻璃、冰看到的：不知道有多透，取一半
    if (behind) c = c * (1.0 - air.a * 0.5) + air.rgb * 0.5;
#ifdef LIGHT_SHAFTS
#ifdef CLOUD_BEAMS
    bool solid = front < 1.0;                                                                 // 天空的光柱已经和云一起画了
#ifdef DISTANT_HORIZONS
    solid = solid || texelFetch(dhDepthTex0, px, 0).r < 1.0;
#endif
    if (solid)
#endif
    c += light_.rgb * textureLod(colortex4, uv, 0.0).y * dustPhase(dot(mat3(gbufferModelViewInverse) * normalize(view), toward.xyz)) * toward.w;
#endif
#ifdef LAMP_AIR
    c += textureLod(colortex12, uv, 0.0).rgb;
#endif
    if (!behind) c = c * (1.0 - air.a) + air.rgb;
    imageStore(pool_img, px, vec4(max(c, vec3(0.0)), 1.0));
}
void main() {
    uint i = poolCrew();
    if (i >= poolJobs(1)) return;
    toward = poolFrame(1);
    light_ = poolFrame(2);
    paint(poolCorner(poolTile(POOL_LAST - i)) + ivec2(gl_LocalInvocationID.xy));
}
