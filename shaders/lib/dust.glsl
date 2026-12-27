// 风卷起来的沙和雪。干旱的地方（沙漠、恶地），别处下雨时这里刮沙尘；下大雪时一阵阵的风雪。两样是同一段，只是颜色不同。
// 由 fog.glsl 引进来，盖在雾上面。不刮的时候只多一次判断；菜单里都关掉就整段不要了
uniform float rain_wind;
#include "/lib/wind.glsl"
#define DUST_WAY HELD_WIND                                           // 往哪边刮
#define DUST_SIDE vec2(-HELD_WIND.y, HELD_WIND.x)

/** 现在刮得多凶，x 是沙，y 是雪。 */
vec2 blowing() {
#if defined NETHER || defined END || defined OTHER
    return vec2(0.0);
#else
    float gust = 0.80 + 0.20 * sin(swingAt(0.31)) * sin(swingAt(0.13) + 1.0);                 // 整片一起忽强忽弱
    return vec2(SANDSTORM * rain_dry, BLIZZARD * rain_snow * smoothstep(0.20, 0.80, rain_size) * rainStrength) * smoothstep(0.10, 0.70, rain_gather) * (0.60 + 0.45 * rain_wind * min(STORM_WIND, 2.0)) * gust * MODE_RAIN;
#endif
}

float dustLies = 1.0;                       // 看到的这个面有多平：1 是朝上的地面，0 是墙。贴着地面流的那些不往墙上画，由调用的地方填
/** 把沙尘加到雾里。dist 是看到多远，open 是露不露天。脚边几格不算，才看得清路。 */
vec4 dustOver(vec4 fog, float dist, vec3 dir, float open, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
    if (SANDSTORM + BLIZZARD <= 0.0 || rain_gather < 0.08) return fog;
    vec2 now = blowing() * open;
    float power = now.x + now.y;
    if (power < 0.01) return fog;
    // 底子：一整层，离地越高越稀，抬头还看得见天。地面多高不知道，拿人的脚当地面；飞高了就在脚下
    const float H = 26.0;
    float ground = min(cameraPosition.y - 2.0, 104.0);
    vec2 y = vec2(cameraPosition.y, cameraPosition.y + dir.y * dist) - ground, sum = mix(y, H * (1.0 - exp(-max(y, 0.0) / H)), step(0.0, y));
    float deep = max(dist - 3.0, 0.0) * 0.0135 * (abs(y.y - y.x) > 0.05 ? (sum.y - sum.x) / (y.y - y.x) : exp(-max(y.x, 0.0) / H));
    // 一股一股横着飞过去的：在三个距离上各看一眼，近的在画面上走得快，远的走得慢
    float puff = 0.0, stream = 0.0;
    for (int i = 0; i < 3; i++) {
        float d = i == 0 ? 7.0 : i == 1 ? 17.0 : 40.0;
        if (dist < d) break;
        vec3 p = cameraPosition + dir * d;
        vec2 q = vec2(dot(p.xz, DUST_WAY), p.y * 2.2 + dot(p.xz, DUST_SIDE) * 0.5);
        float n = textureLod(noisetex, vec2(q.x / 52.0, q.y / 26.0) - hourly(vec2(1038.0, 0.0)), 0.0).b * 0.64 + textureLod(noisetex, vec2(q.x / 21.0, q.y / 11.3 + 0.3) - hourly(vec2(3214.0, 0.0)), 0.0).r * 0.36;
        puff += smoothstep(0.40, 0.66, n) * saturate((dist - d) / d) * exp(-max(p.y - ground, 0.0) / 9.0) * (i == 0 ? 0.34 : i == 1 ? 0.62 : 1.0);
    }
    // 贴着地面的：细长的一条条，弯弯曲曲地往下风头流。只有比脚低的地方才有，不然墙上也会流
    float low = smoothstep(0.7, 1.4, -dir.y * dist) * smoothstep(2.5, 10.0, dist) * exp(-dist / 55.0) * dustLies;
    if (low > 0.01) {
        vec3 p = cameraPosition + dir * dist;
        vec2 q = vec2(dot(p.xz, DUST_WAY), dot(p.xz, DUST_SIDE) + p.y);
        q.y += (textureLod(noisetex, q / vec2(74.0, 47.0) - hourly(vec2(243.0, 0.0)), 0.0).r - 0.5) * 16.0;
        float line = textureLod(noisetex, q / vec2(40.0, 9.0) - hourly(vec2(1170.0, 0.0)), 0.0).b * 0.6 + textureLod(noisetex, q / vec2(17.0, 3.7) - hourly(vec2(3600.0, 0.0)), 0.0).r * 0.4;
        stream = smoothstep(0.44, 0.74, line) * low * min(0.8 / max(abs(dir.y), 0.02), 5.0) * 0.20;
    }
    float m = 1.0 - exp(-(deep + puff + stream) * power), all = 1.0 - (1.0 - fog.a) * (1.0 - m);
    vec3 color = (vec3(1.36, 0.94, 0.50) * now.x + vec3(0.98, 0.995, 1.02) * now.y) / power * (skyLight * 0.80 + lightColor * (0.10 + 0.25 * phaseMie(dot(dir, lightDir), 0.5)));
    color *= (0.84 + 0.22 * puff / (1.0 + 0.35 * puff)) * (1.0 + 0.75 * stream / (deep + puff + stream + 0.15)) * (1.0 - 0.16 * min(power, 2.0));             // 厚的地方亮一点，才看得出是一股一股的；刮得越凶天越沉
    return vec4((fog.rgb * fog.a * (1.0 - m) + color * m) / max(all, 1e-4), all);
}
/** 天空前面也有沙尘。 */
vec3 dustSky(vec3 sky, vec3 dir, float open, vec3 lightDir, vec3 lightColor, vec3 skyLight) {
    if (SANDSTORM + BLIZZARD <= 0.0) return sky;
    vec4 d = dustOver(vec4(0.0), 1000.0, dir, open, lightDir, lightColor, skyLight);
    return mix(sky, d.rgb, d.a);
}
