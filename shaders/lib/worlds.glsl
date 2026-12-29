// 末地的天空和天上的黑洞；没有空气的地方，太阳的眩光。要先引入 sky.glsl，noisetex 也要有。各个维度换色调用的数在 settings.glsl
#ifdef END
/** 平滑地查噪声图。加载器给这张图的取法是不平滑的，别处花纹细，看不出来；星云放得很大，会露出一格一格的硬边。 */
float softNoise(vec2 p) {
    p = p * 256.0 - 0.5;
    ivec2 i = ivec2(floor(p)); vec2 f = fract(p); f *= f * (3.0 - 2.0 * f);
    return mix(mix(texelFetch(noisetex, i & 255, 0).r, texelFetch(noisetex, i + ivec2(1, 0) & 255, 0).r, f.x), mix(texelFetch(noisetex, i + ivec2(0, 1) & 255, 0).r, texelFetch(noisetex, i + 1 & 255, 0).r, f.x), f.y);
}
/** 末地的天：底色、星云、星星，上下对称。starry 是星星要乘多少。 */
vec3 endSky(sampler2D lut, vec3 dir, vec3 sunDir, float starry) {
    float up = sqrt(dir.y * dir.y + 0.004);
    vec3 c = skyBase(lut, dir, sunDir);
    vec2 t = hourly(vec2(3.0)); float a = softNoise(dir.xz / (up + 0.55) * 0.42 + t), b = softNoise(dir.zx / (up + 0.55) * 1.1 - t);
    c = c * mix(1.0, END_BRIGHTNESS, 0.6) + (END_CLOUD_A * sqr(smoothstep(0.42, 1.0, a)) * (0.3 + b) + END_CLOUD_B * sqr(smoothstep(0.5, 1.0, b)) * a) * END_NEBULA;        // 星云
    return c + stars(vec3(dir.x, abs(dir.y), dir.z), 0.8 * END_STARS * starry);
}

#if END_HOLE > 0
// ---------- 黑洞 ----------
// 长度都以黑洞的半径为 1。光线绕着它走的路线有现成的方程：u 是离中心多远的倒数，a 是绕过去的角度，u'' = 1.5u² - u。
// 顺着视线倒着走，走到气体盘那个平面就看看那里有没有气体；掉进去的是黑的，绕出来的去看背后的星空。
// 所以盘子的后半圈会从上面和下面冒出来，不用专门去画
const float HOLE_SIZE = END_HOLE == 3 ? 0.085 : END_HOLE == 2 ? 0.052 : 0.021;                // 黑洞的半径看上去是多少弧度。因为光会弯，看到的黑影有它的 2.6 倍大
const float DISC_LAPS = max(floor(225.0 * HOLE_SPIN + 0.5), 1.0);        // 一小时换几轮花纹，整数才接得上
const float DISC_IN = 2.7, DISC_OUT = 11.0, DISC_LEAN = 0.17, DISC_ROLL = 0.30;               // 气体盘从多远到多远，我们从它上面多高看过去，整个歪了多少
const float BEND_FAR = 2.0 * sqrt(2.0 / HOLE_SIZE);                    // 弯到这么远为止，再远的星星不动

/** 气体盘上一点有多亮、多实。r 离中心多远，turn 是绕着中心的角度，shift 是气体冲着我们来（大于 1，更亮更白）还是离开。 */
vec4 discAt(float r, float turn, float shift) {
    float inner = DISC_IN / r, spin = pow(inner, 1.5) * 6.4;                      // 里圈转得快，外圈转得慢
    // 一直这么转下去，花纹会越卷越细。所以两份轮流来：一份转够了淡出，另一份从头开始
    float now = hourly(vec2(DISC_LAPS)).x, gas = 0.0;
    for (int i = 0; i < 2; i++) {
        float t = fract(now + 0.5 * float(i)), round_ = mod(floor(frameTimeCounter * (DISC_LAPS / 3600.0) + 0.5 * float(i)), DISC_LAPS);
        vec2 q = vec2((turn - spin * (t - 0.5)) / 6.2831853, log(r) * 1.3) + vec2(0.37, 0.61) * round_;
        gas += (1.0 - abs(2.0 * t - 1.0)) * (textureLod(noisetex, q, 0.0).b * 0.58 + textureLod(noisetex, q * vec2(3.0, 2.7) + 0.31, 0.0).b * 0.42);
    }
    float outer = smoothstep(DISC_OUT, DISC_OUT * 0.40, r), thick = smoothstep(DISC_IN, DISC_IN + 0.5, r) * smoothstep(0.62 - 0.55 * outer, 1.02 - 0.55 * outer, gas) * min(outer * 3.0, 1.0);          // 越往外越稀，只剩一缕一缕的
    float hot = min(shift * pow(inner, 0.75), 1.02);                                         // 多热：里面淡金，外面橙红
    vec3 color = exp(-vec3(0.05, 0.52, 1.35) * (1.0 / max(hot, 0.2) - 0.75));
#if END_COLOR == 4
    color = vec3(luma(color));
#endif
    return vec4(color * pow(inner, 1.2) * pow(shift, 1.25) * (0.18 + 2.9 * sqr(smoothstep(0.22, 0.85, gas))) * 2.1 * HOLE_GLOW, thick);
}

/** 黑洞在哪个方向：挂在影子的反方向，像是它照亮了这里。 */
vec3 holeAt(vec3 lightDir) { vec2 flat_ = normalize(lightDir.xz + vec2(0.0, 1e-3)); return vec3(flat_.x * 0.848, 0.530, flat_.y * 0.848); }

/** 天上的黑洞。dir 是看的方向，bent 是光真正从哪个方向来；返回盖在星空前面的发光气体，最后一个数是星空还透过来多少。 */
vec4 blackHole(vec3 dir, vec3 lightDir, out vec3 bent) {
    bent = dir;
    vec3 front = holeAt(lightDir), side = normalize(vec3(-front.z, 0.0, front.x)), up = cross(side, front);
    if (dot(dir, front) < 0.5) return vec4(0.0, 0.0, 0.0, 1.0);
    vec2 q = vec2(dot(dir, side), dot(dir, up)) / HOLE_SIZE;
    float b = length(q);
    if (b > BEND_FAR) return vec4(0.0, 0.0, 0.0, 1.0);
    vec2 e = q / max(b, 1e-4);
    float c_ = cos(DISC_ROLL), s_ = sin(DISC_ROLL);
    vec2 d = vec2(e.x * c_ + e.y * s_, e.y * c_ - e.x * s_);                      // 转正，盘子左右平放
    vec4 sum = vec4(0.0, 0.0, 0.0, 1.0);
    float out_ = PI + 2.0 / b + 2.95 / (b * b);                                   // 离得远的只弯一点点，不用一步步走
    if (b < 11.6) {
        const float H = 0.20, LC = cos(DISC_LEAN), LS = sin(DISC_LEAN);
        float u = 0.0, w = 1.0 / max(b, 0.05), a = 0.0, next = atan(LS, -d.y * LC);
        bool fell = true;
        for (int i = 0; i < 40; i++) {
            float k1 = u * (1.5 * u - 1.0), v2 = u + 0.5 * H * w, k2 = v2 * (1.5 * v2 - 1.0), v3 = v2 + 0.25 * H * H * k1, k3 = v3 * (1.5 * v3 - 1.0), v4 = u + H * w + 0.5 * H * H * k2, k4 = v4 * (1.5 * v4 - 1.0);
            float u1 = u + H * w + H * H / 6.0 * (k1 + k2 + k3), w1 = w + H / 6.0 * (k1 + 2.0 * k2 + 2.0 * k3 + k4);
            if (a + H > next) {                                                   // 这一步穿过了盘子
                float t = (next - a) / H, n = 1.0 - t, at = (1.0 + 2.0 * t) * n * n * u + t * n * n * H * w + t * t * (3.0 - 2.0 * t) * u1 - t * t * n * H * w1, r = 1.0 / max(at, 1e-3);
                if (r > DISC_IN && r < DISC_OUT) {
                    float cn = cos(next), sn = sin(next), x = d.x * sn, z = d.y * sn * LS - cn * LC, turn = atan(z, x), grow = -mix(w, w1, t) * r;                  // 在盘子里的位置；光线在这里是往外走还是往里走
                    vec3 way = normalize(vec3(d * (grow * sn + cn), sn - grow * cn)), go = vec3(-z, x * LS, x * LC);                 // 光线的方向，气体转的方向
                    float shift = sqrt(1.0 - 1.5 / r) / (1.0 + sqrt(0.5 / r) * dot(go, way) / max(length(go), 1e-3));
                    vec4 gas = discAt(r, turn, shift);
                    sum.rgb += sum.a * gas.a * gas.rgb;
                    sum.a *= 1.0 - gas.a;
                }
                next += PI;
            }
            if (u1 > 1.0 || u1 < 0.0) { fell = u1 > 1.0; out_ = a + H * u / max(u - u1, 1e-5); break; }
            u = u1; w = w1; a += H;
        }
        float thin = max(0.05, 1.3 / (gbufferProjection[1].y * viewHeight * HOLE_SIZE));
        sum.rgb += sum.a * (END_COLOR == 4 ? vec3(0.87) : vec3(1.0, 0.86, 0.66)) * exp(-sqr((b - 2.64) / thin)) * (1.05 - 0.65 * d.x);                    // 贴着黑影的一圈细光：绕了一整圈才出来的
        if (fell) { sum.a = 0.0; return sum; }
    }
    float far_ = 1.0 - smoothstep(0.5, 1.0, b / BEND_FAR);
    out_ = PI + (out_ - PI) * far_;
    bent = normalize(dir - front * (cos(out_) + 1.0) + (side * e.x + up * e.y) * sin(out_));
    return sum;
}
#endif

/** 末地的整片天空。 */
vec3 endPicture(sampler2D lut, vec3 dir, vec3 sunDir, vec3 lightDir) {
#if END_HOLE > 0
    vec3 bent;
    vec4 hole = blackHole(dir, lightDir, bent);
    if (hole.a <= 0.0) return hole.rgb;
    vec3 front = holeAt(lightDir);
    float long_ = length(cross(bent, front)) / max(length(cross(dir, front)), 1e-3);                       // 越小，星星被拉得越长。拉成长弧的要暗下去，不然像一圈圈画上去的线
    return endSky(lut, bent, sunDir, 0.20 + 0.80 * saturate(long_ * 1.5)) * hole.a + hole.rgb;
#else
    return endSky(lut, dir, sunDir, 1.0);
#endif
}
#endif

#if defined OTHER && !defined TWILIGHT
/** 没有空气的地方，太阳直接晃眼睛：一圈白光，加上几道细细的光芒。 */
vec3 bareSun(vec3 dir, vec3 sunDir) {
    float c = dot(dir, sunDir);
    if (c < 0.5) return vec3(0.0);
    vec3 side = normalize(cross(sunDir, vec3(0.0, 0.0, 1.0))), up = cross(side, sunDir);
    vec2 p = vec2(dot(dir, side), dot(dir, up));
    float r = length(p) + 1e-4, glow = 0.0016 / (r * r + 0.004) + 0.10 * exp(-r * 9.0), rays = 0.0;
    for (int i = 0; i < 3; i++) {                                               // 三条直线，六道光芒
        float a = 0.35 + float(i) * 1.0471976, off = abs(p.x * sin(a) - p.y * cos(a));
        rays += exp(-off / (0.0016 + 0.010 * r)) * exp(-r * 11.0);
    }
    return vec3(1.0, 0.97, 0.93) * (glow + rays * 0.55) * SPACE_GLARE * smoothstep(0.5, 0.75, c) * smoothstep(-0.05, 0.02, sunDir.y);
}
#endif
