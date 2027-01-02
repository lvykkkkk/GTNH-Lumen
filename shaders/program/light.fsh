// 延迟光照：给每个像素只算一次光，再画天空和远处的雾
#define MAP_GIVEN                       // 模组那张天气图从哪里读起，顶点里算好了（weather.glsl）
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#define WEATHER_GIVEN
#if defined NETHER || defined END
#define NO_WET                          // 地上不会湿、不会白
#endif
#include "/lib/clouds.glsl"
#include "/lib/flash.glsl"
#include "/lib/worlds.glsl"
#include "/lib/light.glsl"
#define FOG_GIVEN
#include "/lib/fog.glsl"
#include "/lib/haze.glsl"
#include "/lib/player.glsl"
#include "/lib/lamp.glsl"
#include "/lib/planet.glsl"
#include "/lib/season.glsl"
#include "/lib/sparkle.glsl"
flat in float snowNear, soaked, wintry;     // 附近有没有原版的薄雪；地上湿了、白了多少，都没有就不用管雨雪；冬天那层薄雪有多白
#include "/lib/tracks.glsl"
#include "/lib/snowmap.glsl"
uniform usampler2D snow_at;                 // 平地上的积雪，见 snow.csh
uniform sampler2D depthtex0, colortex0, colortex3, colortex4, colortex6, colortex10;
// DX12 那条路一个着色器最多 16 张贴图。只用 texelFetch 读的，Angelica 会挪到别处不占名额，但要单独写一行才认得出来
uniform sampler2D colortex1;
uniform sampler2D colortex7;
uniform sampler2D colortex11;
uniform sampler2D feather;
uniform int isEyeInWater, moonPhase;
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine, spread;
flat in vec4 flash;                 // 闪电，见 flash.glsl
flat in float hills;
flat in float outside, glassTop, haze, big, drip, gathered, cloudHere;           // 后两个：雨雪让空气多浑浊，雨有多大
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

#ifdef GLOSSY_REFLECTIONS
const float SHINE_MOST = 0.9;                  // 两面亮的东西对着照，每一轮都要暗一点，不然一帧比一帧亮
#else
const float SHINE_MOST = 4.0;
#endif
#ifdef GLOSSY_REFLECTIONS
uniform sampler2D colortex2;                    // 上一帧的画面
uniform mat4 gbufferPreviousProjection, gbufferPreviousModelView;
#include "/lib/trace.glsl"
/** 光滑的表面映出画面里的东西：沿着反射的方向找过去，找到了就用上一帧那里的颜色。越粗糙偏得越乱，叠上许多帧就是糊的。最后一个数是找到没有。 */
vec4 sceneIn(vec3 view, vec3 r, vec3 n, float rough) {
    float noise = ign(gl_FragCoord.xy + 7.0, frameCounter), turn = noise * 6.2831853, loose = rough * rough * 0.55 * sqrt(fract(noise * 43.7));
    vec3 side = normalize(cross(r, abs(r.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    r = normalize(r + (side * cos(turn) + cross(side, r) * sin(turn)) * loose);
    if (dot(r, n) < 0.02) return vec4(0.0);
    vec2 hit;
    float got = traceScreen(view + mat3(gbufferModelView) * n * (0.01 - 0.002 * view.z), mat3(gbufferModelView) * r, noise, vec3(0.0), -1.0, hit);
    if (got <= 0.0) return vec4(0.0);
    vec3 spot = worldFromView(viewFromScreen(vec3(hit - jitter() * 0.5, textureLod(depthtex0, hit, 0.0).r))) + (cameraPosition - previousCameraPosition);
    vec4 q = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(spot, 1.0));
    vec2 was = q.xy / max(q.w, 1e-3) * 0.5 + 0.5;
    if (q.w < 1e-3 || abs(was.x - 0.5) > 0.5 || abs(was.y - 0.5) > 0.5) return vec4(0.0);                     // 上一帧还没在画面里
    vec3 c = textureLod(colortex2, was, 0.0).rgb;
    return dot(c, c) < 1e8 ? vec4(min(c, vec3(12.0)), got) : vec4(0.0);
}
#endif

/** 表面映出来的周围，rough 越大越糊。粗糙的东西映不出地平线，只是上面亮、下面暗，慢慢过渡；一刀切的话，墙上会有一条和眼睛一样高的色带，人一跳它就跟着跑。 */
vec3 around(vec3 r, float rough) {
    float wide = 0.12 + 0.90 * rough;
    vec3 up = vec3(r.x, abs(r.y) * (1.0 - rough) + wide * 0.5, r.z);                  // 往上偏一点取，躲开地平线上那条亮带
    return mix(skyColorAt(colortex6, normalize(up), sunDir), skyLight, saturate(rough * 1.3)) * mix(0.35, 1.0, smoothstep(-wide, wide, r.y));
}

/** open 是这个方向的云能透过来多少光。 */
vec3 skyPicture(vec3 dir, vec3 drawn, float open) {
#if defined OTHER
    // 底色按模组给的雾和天空颜色做渐变，上面叠模组画的太阳、行星、星星
#ifndef TWILIGHT
    bool painted = drawn.g >= SKY_DRAWN * 0.5;
    if (dir.y > 0.0 && !painted) dir = normalize(vec3(dir.x, 0.0, dir.z));               // 这个世界没画天空，原版到处是雾的颜色
#endif
    vec3 base = skyBase(colortex6, dir, sunDir);
#ifndef TWILIGHT
    float thin = painted ? 1.0 - saturate(luma(base) * 20.0) : 0.0;                         // 空气有多稀薄，1 是真空
    if (SPACE_MILKY_WAY > 0.0 && thin > 0.0) base += milkyWay(cloud_noise, dir, thin) * 2.2 * SPACE_MILKY_WAY;
    if (SPACE_GLARE > 0.0 && thin > 0.0 && dot(lightColor, vec3(1.0)) > 1e-4) drawn += bareSun(dir, sunDir) * thin;
#endif
    drawn *= 1.0 - 0.75 * thickFog(far);                        // 浓雾里太阳和星星只剩一点影子
    float cover = saturate(max(drawn.r, max(drawn.g, drawn.b)) * 1.5);
    return base * (1.0 - cover) + drawn;
#elif defined END
    return endPicture(colortex6, dir, sunDir, lightDir);
#elif defined NETHER
    return skyBase(colortex6, dir, sunDir);
#else
    vec3 c = skyBase(colortex6, dir, sunDir);
    float clear = 1.0 - gathered * underRain();
    vec3 orbs = sunAndMoon(dir, sunDir, sunShine, moonShine, moonPhase) * clear * open * open * open;            // 光在云里撞几次就散了，所以云稍微厚一点就看不出太阳的圆盘，只剩一片亮
#ifdef PLANET_READY
    vec4 ball = extraPlanet(dir, sunDir, moonShine, moonPhase) * clear * besideMoon(dir, sunDir);                     // 多的那颗行星。它挡住太阳，月亮挡住它
    if (EXTRA_PLANET == 4) ball.rgb *= open * open * open;                                          // 第二颗月亮也一样，薄薄一层云就挡得住
    if (dot(dir, sunDir) > 0.0) orbs *= 1.0 - ball.a;
    c += ball.rgb;
#endif
    c += orbs;
#if MOON_FACE == 1 && !defined SQUARE_SKY
    c += moonFace(dir, sunDir, moonShine, moonPhase) * clear * open * open * open;
#endif
    float dark = saturate(-sunDir.y * 5.0 - 0.1) * clear * besideMoon(dir, sunDir);
    if (dark > 0.0) {
        vec3 night = stars(dir, dark) + milkyWay(cloud_noise, dir, dark);
        if (COMET > 0) night += comet(dir, sunDir) * dark;
#ifdef PLANET_READY
        night *= 1.0 - ball.a;
#endif
        c += night;
        if (SHOOTING_STARS > 0) c += shootingStars(dir) * dark;
    }
    if (NIGHT_SHINE > 0.0) c += nightShine(dir, sunDir) * clear;
#if RAINBOW > 0
    float bow = clear * smoothstep(0.02, 0.10, sunDir.y) * smoothstep(0.72, 0.55, sunDir.y) * (RAINBOW == 1 ? smoothstep(0.04, 0.35, rain_wet) * (1.0 - rainStrength) * (1.0 - rain_snow) * (1.0 - rain_dry) : 1.0);        // 太阳太高时彩虹在地平线以下
    if (bow > 0.0) c *= max(mix(vec3(1.0), rainbow(dir, sunDir), bow * RAINBOW_STRENGTH), 0.0);
#endif
#ifdef CLOUDS
    if (dir.y > 0.03) {
        Weather w = weatherNow();
        vec2 thin = highClouds(feather, dir, lightDir, w) * vec2(clear * mix(0.50, 1.0, smoothstep(-0.12, 0.04, sunDir.y)), 1.0);              // 夜里淡一半：月光照着满天的小碎云，会把星星搅乱
        c = mix(c, thinLight(dir, sunDir, lightDir, lightColor, skyLight) * thin.y, min(thin.x * 0.50, 0.85));
        if (w.veil > 0.01) c += lightColor * iceHalo(dir, lightDir, w) * 0.050 * clear * mix(0.30, 1.0, smoothstep(-0.12, 0.04, sunDir.y));          // 月晕淡得多：夜里天黑，一样浓的话像画错了一个圆
    }
#endif
    return c;
#endif
}

#ifdef CLOUDS
#include "/lib/cloudmix.glsl"
#endif
vec3 skyBehind(vec3 dir, ivec2 px) {
    vec3 drawn = texelFetch(colortex0, px, 0).rgb;
#ifdef SKY_LAYER
#ifdef CLOUDS_FULL
    vec4 cloud = texelFetch(colortex3, px, 0);
#else
    vec4 cloud = textureLod(colortex3, uv, 0.0);
#endif
    if (cloud.a < 0.0) cloud = vec4(0.0, 0.0, 0.0, 1.0);                    // 还没画过的
#ifdef FRESH_CLOUDS
    vec4 front = blocksAt(px);                                              // 方块云是现画的，上面那张里只有光柱和极光
    cloud = vec4(cloud.rgb + front.rgb, front.a);
#elif defined CLOUDS
    if (aboveClouds(weatherNow())) cloud = cloudAt(colortex3, colortex4, colortex10, true, 0.0);
#endif
    vec3 sky = skyPicture(dir, drawn, cloud.a) * cloud.a + cloud.rgb;
#ifdef CLOUDS
    if (flash.w > 0.004) sky += zapCloud(cloud, dir, flash, skyLight) * mix(0.40, 1.70, smoothstep(0.32, 0.68, textureLod(cloud_noise, vec3(dir.xz / (max(dir.y, 0.0) + 0.18) * 0.22, 0.43).xzy + blown(vec3(30.0, 0.0, 6.0) * GALE), 0.0).r));       // 云有厚有薄，透出来的光才有一块一块的层次
#endif
#else
    vec3 sky = skyPicture(dir, drawn, 1.0);
#endif
#ifndef OTHER
    sky = dustSky(sky, dir, outside, lightDir, lightColor, skyLight);
    // 天空前面已经画过半透明的东西（光束、力场、玻璃似的机器）：盖住的部分按四周的光照亮，叠加发光的直接加上去
    float cover = texelFetch(colortex7, px, 0).r;
    if (lightningBoltPosition.w > 0.5 && cover < 0.004) drawn = pow(min(drawn, 5.0) / 4.9, vec3(3.0)) * 4.0;                 // 闪电。游戏是一层套一层画的粗管子，只留中间一道亮芯，边上淡下去
    sky = sky * (1.0 - cover) + drawn * (cover > 0.004 ? skyLight + lightColor * 0.45 + 0.05 : vec3(2.0));
#endif
    return sky;
}

/** 从半分辨率的结果里取角落变暗和光柱，只用和这个像素差不多远的那几个。 */
vec2 fromHalf(vec2 uv, float z, out vec3 glass) {
    vec2 size = vec2(textureSize(colortex4, 0)), p = uv * size - 0.5, f = fract(p);
    vec2 base = (floor(p) + 1.0) / size;
    vec4 zs = textureGather(colortex4, base, 2), a = textureGather(colortex4, base, 0);
    vec4 w = vec4((1.0 - f.x) * f.y, f.x * f.y, f.x * (1.0 - f.y), (1.0 - f.x) * (1.0 - f.y));
    w *= 1.0 / (0.02 + abs(zs - z) / z * 12.0) + 1e-3;
    w /= dot(w, vec4(1.0));
    glass = glassTop > -9000.0 ? vec3(dot(textureGather(colortex10, base, 0), w), dot(textureGather(colortex10, base, 1), w), dot(textureGather(colortex10, base, 2), w)) : vec3(1.0);
    return vec2(dot(a, w), dot(clamp(textureGather(colortex4, base, 3), 0.0, 1.0), w));
}

/** 已经是屏幕上该看到的颜色，换算成光照以后的亮度：抵消最后那一步的色调曲线，看起来和关光影时一样。 */
vec3 asSeen(vec3 screen) {
    vec3 c = toLinear(saturate(screen));
    float l = luma(c);
    return c * (1.4 + 0.9 * exp(-l * 14.0) + 1.9 * smoothstep(0.5, 1.0, l));
}

/** 天空，和画在天空前面的半透明东西。 */
vec3 skyThere(vec2 at, ivec2 px, bool sky) {
    vec3 dir = normalize(mat3(gbufferModelViewInverse) * viewFromScreen(vec3(at, 1.0))), c = dyed(skyBehind(dir, px), dir);
#if !defined NETHER && !defined END && !defined OTHER
    if (MISTY && sky && dir.y > -0.2) {                                                  // 薄雾也要遮住贴着地平线的天空
        float d = min(SIGHT * 2.0, max(GROUND_FOG_TOP + 3.0 * GROUND_FOG_SOFT - cameraPosition.y, 2.0) / max(dir.y, 0.004));
        c = mix(c, mistColor(dir, lightDir, lightColor * airLit(at, d, hills), skyLight), mist(d, dir) * outside);
    }
#endif
    return c;
}

/** 一块实心的表面：太阳、天光、灯光，加上反光、雨雪和雾。view 是它在哪（手里的东西已经摆到眼前），data 是材质那张图，后面几个是从里面读出来的。
    先后次序是照着显卡怎么快来排的：它按整个程序最挤的那一处分寄存器，所以占地方的事（积雪、影子）放在最前面做，那时手里的东西还少；贴图的颜色最后才取。 */
vec3 solid(ivec2 px, vec3 view, bool hand, bool away, vec4 data, vec3 n, vec2 lm, int mat, float param) {
    vec3 eyeOffset = gbufferModelViewInverse[3].xyz, ray = mat3(gbufferModelViewInverse) * view, world = hand ? vec3(0.0, -0.3, 0.0) : ray + eyeOffset, dir = ray * inversesqrt(max(dot(ray, ray), 1e-6));
    float dist = length(world), noise = ign(gl_FragCoord.xy, frameCounter);
    vec2 spot = uv;                             // 到半分辨率的结果里去哪里取
    int side = carvedSide(data.a);              // 做了立体贴图的，要看方块的面朝哪边，不能看缝的侧壁朝哪边：顶面的缝会被雪填平，侧面的缝里不积雪
    bool leafy = mat == M_PLANT || mat == M_LEAF;
#ifdef PIXEL_SHADE
    if (!hand && !away && !leafy && dist < 160.0) {                      // 花草树叶在摆，格子对不上，不管
        vec3 face = n;
        if (side >= 2) face = vec3(0.0, 1.0, 0.0);
        else if (side == 1) { vec3 q = world + cameraPosition; q = abs(q - round(q)); face = q.x < q.z ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0); }                 // 立体贴图的侧壁，法线朝着别处
        float cells = pixelSize(dist);
        world = toPixel(world, face, cells);
        noise = pixelNoise(world, face, cells, frameCounter);
        view = mat3(gbufferModelView) * (world - eyeOffset);
        dist = length(world);
        dir = (world - eyeOffset) / max(length(world - eyeOffset), 1e-3);
        vec2 to = screenFromView(view).xy + jitter() * 0.5;
        if (view.z < -0.1 && abs(to.x - 0.5) < 0.5 && abs(to.y - 0.5) < 0.5) spot = to;
    }
#endif
    float up = side >= 2 ? 1.0 : side == 1 ? 0.0 : mat == M_LEAF && n.y > -0.5 ? max(n.y, 0.56) : n.y;                 // 树冠的侧面也会沾上一些

    // ---- 雨雪 ----
    float lying = 0.0, tone = 1.0, trod = 0.0, pitLit = 1.0, pitOpen = 1.0, damp = 0.0;             // 盖了多少雪、这一小格雪的深浅、踩下去几小格、晒不晒得到太阳、看得见多少天、地面有多湿
#ifndef NO_WET
    if ((soaked > 0.01 && lm.y > 0.85 || snowNear > 0.5) && side != 3 && up > 0.3 && !hand && mat != M_LAVA && mat != M_GLOW && mat != M_ENTITY) {                 // 真的雪（side 是 3）上面不再画一层
        bool ground = snowGround(n, mat, side) && !away, some = false;
        float close = smoothstep(70.0, 25.0, dist), bit = 0.5, seen = 0.0;
        vec3 dent = vec3(0.0, 1.0, 0.0);
        vec2 p = (world + cameraPosition).xz;
        if (ground && snowNear <= 0.5 && max(rain_white * SNOW_COVER, winterSnow()) <= 0.01) ;          // 只是下雨，没有雪
        else if (ground) {                               // 平地上的，snow.csh 已经算好
            uvec2 told = texelFetch(snow_at, px, 0).rg;
            some = told.x != 0u;
            if (some) {
                unpackLaid(told, lying, bit, trod, pitLit, pitOpen, dent);
                seen = smoothstep(30.0, 22.0, dist);
                trod *= seen;
                pitLit = mix(1.0, pitLit, seen);
                pitOpen = mix(1.0, pitOpen, seen);
                dent = normalize(mix(vec3(0.0, 1.0, 0.0), dent, seen));
            }
        } else if (soaked > 0.01 && lm.y > 0.85) {  // 树叶、花草、斜面
            float white = whiteAt(fallsAt(world), lm, mat == M_LEAF && n.y < 0.5 ? 0.0 : wintry);
            some = white > 0.01;
            if (some) {
                float level = levelAt(close > 0.0 ? mix(p, (floor(p * 16.0) + 0.5) / 16.0, close) : p, white), over = 0.0;                      // 雪的边和贴图的像素对齐，连成一片一片的
                if (close < 1.0) over = overAt(textureLod(snow_cover, p / 64.0, 0.0).r, level);
                if (close > 0.0) { ivec2 c = snowCell(world); bit = flakes(c).a; over = mix(over, overAt(ownAt(c), level), close); }
                lying = smoothstep(-mix(0.14, 0.005, close), mix(0.10, 0.005, close), over) * smoothstep(0.35, 0.80, up);
            }
        }
        if (some) {
            // 花草从尖上往下白；机器顶上的图案要认得出来；选中方块的框、挖掘的裂纹（colortex7 记着）要露在雪上面
            lying *= mat == M_PLANT ? param > 0.5 ? 0.0 : 0.10 + 0.55 * smoothstep(0.30, 0.95, fract(world.y + cameraPosition.y - 0.02)) : mat == M_METAL || mat == M_PBR && param > 0.5 ? 0.70 : mix(0.94, 1.0, seen);
            lying *= 1.0 - texelFetch(colortex7, px, 0).r;
            float lift = fract(world.y + cameraPosition.y + 0.004);
            lying *= 1.0 - 0.80 * smoothstep(0.012, 0.018, lift) * smoothstep(0.100, 0.080, lift) * smoothstep(36.0, 18.0, dist);              // 铁轨、红石线、压力板这些贴着地的薄片少盖一点，远了量不准就不管
            if (trod > 0.0) lying *= 1.0 - min(trod, 2.0) * mix(0.10, 0.03, smoothstep(0.25, 0.90, rain_white * SNOW_COVER));               // 坑底的雪压实了，发青。雪薄的地方，坑底透出一点底下的颜色
            tone = 1.0 + (bit - 0.5) * mix(0.24, 0.10, seen * min(SNOW_RELIEF, 1.0)) * close;
            if (lying > 0.0) {
                if (side != 1 && seen < 1.0) {                    // 雪面不是一张平纸：风吹出来的缓缓起伏，太阳斜照时看得出来
                    vec2 wind = p / 13.0, step_ = vec2(0.045, 0.0);
                    float here = textureLod(noisetex, wind, 0.0).b;
                    vec2 lean = vec2(textureLod(noisetex, wind + step_, 0.0).b - here, textureLod(noisetex, wind + step_.yx, 0.0).b - here) * 0.75 + (trod > 0.0 ? vec2(0.0) : vec2(bit - 0.5, fract(bit * 57.0) - 0.5) * 0.05 * close) * (1.0 - seen);
                    n = normalize(n - vec3(lean.x, 0.0, lean.y) * lying);
                }
                n = normalize(mix(n, dent, side == 2 || ground && dist < 30.0 ? lying : lying * 0.7));
                if (lying > 0.35 && (mat == M_METAL || mat == M_PBR)) mat = M_BLOCK;
            }
        }
        if (rain_wet > 0.01 && lm.y > 0.85 && n.y > 0.7 && up > 0.7 && !leafy) damp = rain_wet * fallsAt(world).x * (1.0 - lying) * smoothstep(0.85, 0.95, lm.y);
    }
#endif

    // ---- 太阳照到多少 ----
    float shadow = 0.0, NoL = dot(n, lightDir), open = openSky(lm.y);
    bool sunny = open > 0.02 && (NoL > 0.0 || leafy) && dot(lightColor, vec3(1.0)) > 1e-4;
    if (sunny) {
#ifdef SHADOWS
        shadow = sunShadow(world, leafy ? vec3(0.0, 1.0, 0.0) : n, leafy ? 0.8 : NoL, noise, leafy ? 1.0 : 0.0);
        shadow *= smoothstep(0.02, 0.25, open + (dist < shadowDistance * 0.8 ? 0.25 : 0.0));
#if !defined CREATURE_SHADOWS && defined OWN_SHADOW
        if (!hand && dist < 24.0 && shadow > 0.0) {
            float turn = ign(gl_FragCoord.xy, frameCounter) * 6.2831853, r = sqrt(ign(gl_FragCoord.yx + 17.0, frameCounter)) * 0.016 * SHADOW_SOFTNESS;
            vec3 side = normalize(cross(lightDir, vec3(0.0, 0.0, 1.0)));
            shadow *= playerShadow(world, normalize(lightDir + (side * cos(turn) + cross(side, lightDir) * sin(turn)) * r));
        }
#endif
#else
        shadow = smoothstep(0.82, 0.94, open);
#endif
    }
    vec3 glass;
    vec2 small = fromHalf(spot, -view.z, glass);              // 角落变暗；近处的影子和云影
    if (hand) { small = vec2(1.0, cloudHere); glass = vec3(1.0); }
    float spark = 0.0;                                        // 真的晒到多少，给太阳的反光用
    if (sunny) {
        float cloudy = small.y;
        spark = shadow;
        if (LEAKS) {                                          // 影子里要漏光的话，近处的影子和云影得分开：半分辨率那步只算了近处的影子，云影在这里现算
            if (!hand) spark *= small.y;
            shadow = mix(leaked(open, lightDir, sunDir), 1.0, spark);
            cloudy = shadow > 0.0 || mat == M_LEAF ? cloudShadow(world + cameraPosition, lightDir) : 0.0;
        }
        if (mat == M_LEAF) param = exp(-behindBy * 0.62) * open * open * cloudy * (away ? 0.4 : 1.0);                 // 树叶没有光泽，这一格拿来记光还剩多少
        cloudy *= mix(mix(1.0, unpackCarve(data.a), CARVE_SHADE), 1.0, lying) * pitLit;
        shadow *= cloudy;
        spark *= cloudy;
    } else if (mat == M_LEAF) param = 0.0;

    // ---- 灯 ----
    float torch = handLight(world);
    vec2 aim = vec2(0.0, 0.74);
    vec3 fire = vec3(0.0);                      // 灯光。白天露天的地方大多一点也没有
    if (max(lm.x, torch) > 0.0) {
        aim = handAim(world, n, lm.x, torch);
        vec3 lamp = lampHere((hand ? vec3(0.0) : world) + n * 0.55, lm.x, aim.x, mat == M_ENTITY || mat == M_GLOW);
        lm.x = max(lm.x, torch);
        fire = torchLight(lm.x, lamp) * handBoost(aim.x);
    }

    // ---- 合起来 ----
    vec3 albedo = natural(texelFetch(colortex0, px, 0).rgb);
    if (lying > 0.0) albedo = mix(albedo, vec3(0.76, 0.81, 0.89) * tone * (trod > 0.0 ? troddenTint(trod, true) : vec3(1.0)), lying);
    float ao = small.x, pale = luma(albedo);
    if (side > 0 && lying > 0.0) ao = mix(ao, max(ao, 0.90), min(lying * 1.3, 1.0));              // 凹凸的缝被雪填平了，别再从雪里露出一道道黑线
    ao = mix(ao, ((1.30 * ao - 3.19) * ao + 2.89) * ao, smoothstep(0.35, 0.60, pale));                  // 雪、石英这些很白的东西，光在角落里来回弹，角落没有深色的那么黑。Jimenez 等人 2016 年拟合的式子
    ao *= pitOpen;
    Sun sun = Sun(lightDir, lightColor * glass, skyLight + spread, bounce, vec3(1.0), aim);
    if (pale > 0.45 && spark > 0.0) albedo *= mix(1.0, pow(pale / 0.95, 1.8) * mix(0.66, 0.54, smoothstep(0.70, 0.86, pale)), smoothstep(0.40, 0.80, pale) * spark * saturate(dot(n, lightDir)) * smoothstep(0.02, 0.30, sunDir.y));           // 雪、石英、砂岩晒着大太阳时，亮处会被压成一片白：先把贴图自己的深浅拉开一些
    vec3 c = surfaceLight(albedo, n, lm, mat, param, shadow, ao, dir, sun, fire), sunSpot = lightColor * glass * spark * METAL_STRENGTH * sqr(1.0 - gathered * underRain());           // 光滑的东西上太阳的亮点，雨云盖过来就没了
    float twinkle = mat == M_GLINT ? param : SNOW_SPARKLE > 0.0 && lying > 0.5 && !hand ? glintAt(world, vec3(0.0, 1.0, 0.0), dir, lightDir, dist * 32.0 / (gbufferProjection[1].y * viewHeight * max(abs(dir.y), 0.03)), mix(0.35, 1.0, smoothstep(-0.05, 0.10, sunDir.y))) * lying : 0.0;
    if (twinkle > 0.0) c += lightColor * glass * spark * twinkle * GLINT_LIGHT * mix(0.40, 1.0, smoothstep(0.0, 0.10, sunDir.y)) * sqr(1.0 - gathered * underRain());                       // 雪、冰、沙子上的亮点

#ifdef METAL_SHINE
    if (mat == M_METAL) {
        vec3 r = reflect(dir, n);
        float f = min((0.04 + param * 0.30 + (0.96 - param * 0.30) * grazing(dot(dir, n)) * 0.5) * METAL_STRENGTH, 0.95), rough = mix(0.50, 0.26, param) / METAL_SMOOTH;
        vec3 mirror = around(r, rough) * lm.y * lm.y + fire * 0.25;
#ifdef GLOSSY_REFLECTIONS
        if (param > 0.45 && !hand) { vec4 s = sceneIn(view, r, n, 0.35); mirror = mix(mirror, s.rgb, s.a); }                // 只有金属块这样亮的才映得出东西，机器外壳太糙
#endif
        c = mix(c, mirror * min(mix(vec3(1.0), albedo * 2.2, 0.6), vec3(SHINE_MOST)), f * ao);
        if (spark > 0.0) c += sunSpot * specular(n, dir, lightDir, rough) * 0.64 * param * param * mix(vec3(1.0), albedo * 2.0, 0.7);          // 机器外壳只是微微有光泽，太强的话深色的机器顶会被太阳晃成一片白
    }
#endif
#ifdef PBR_PACK
    if (mat == M_PBR) {                         // 材质包里写了这一点有多光滑、是不是金属
        float v = floor(param * 31.0 + 0.5);
        bool metal = v > 15.5;
        float smooth_ = (metal ? v - 16.0 : v) / 15.0;
        if (metal || smooth_ > 0.20) {                          // 石头、砖、泥土这些粗糙的不反光
            vec3 r = reflect(dir, n), f0 = metal ? albedo * 0.92 + 0.03 : vec3(0.04);                          // 金属的反光带着自己的颜色
            vec3 f = f0 + (max(vec3(smooth_), f0) - f0) * (grazing(dot(dir, n)) * (0.25 + 0.75 * smooth_));
            vec3 mirror = around(r, 1.0 - smooth_) * lm.y * lm.y + fire * 0.30 + caveLight();
#ifdef GLOSSY_REFLECTIONS
            float clear = smoothstep(0.50, 0.72, smooth_);
            if (clear * f.g > 0.02 && !hand) { vec4 s = sceneIn(view, r, n, 1.0 - smooth_); mirror = mix(mirror, s.rgb, s.a * clear); }
#endif
            float keep = metal ? mix(0.70, 0.36, smooth_) : 1.0 - f.g;                                          // 越亮的金属，自己的底色越少，主要靠反光
            c = c * mix(1.0, keep, min(METAL_STRENGTH, 1.0)) + mirror * min(f * ao * (0.35 + 0.65 * smooth_) * METAL_STRENGTH, vec3(SHINE_MOST));
            if (spark > 0.0) c += sunSpot * specular(n, dir, lightDir, mix(0.60, 0.16, smooth_)) * (metal ? f0 * 0.60 : vec3(0.08) + f) * smooth_;
        }
    }
#endif
#ifndef NO_WET
    if (damp > 0.01) {                       // 下雨时地面积水反光，雨越大水洼越多
        vec2 where = (world + cameraPosition).xz;
        float pools = PUDDLES * mix(0.50, 1.20, big), puddle = saturate(pools * smoothstep(0.55 - 0.10 * pools, 0.72, textureLod(noisetex, where / (46.0 * PUDDLE_SIZE), 0.0).b)) * smoothstep(0.85, 0.95, lm.y) * damp;
        vec3 level = vec3(0.0, 1.0, 0.0), rings = vec3(0.0);
        if (dist < 22.0 && drip > 0.02) rings = drips(where, drip, puddle > 0.05 ? 8.0 : 1.8) * (1.0 - dist / 22.0);                  // 积了水的地方散成一圈，硬地上只溅起一小点
        level = normalize(vec3(rings.xy * 0.12 * step(0.05, puddle), 1.0).xzy);
        vec3 r = reflect(dir, level);
        r.y = abs(r.y);
        float f = 0.02 + 0.98 * grazing(dir.y);
        vec3 above = skyColorAt(colortex6, r, sunDir);
#ifdef GLOSSY_REFLECTIONS
        if (puddle > 0.1) { vec4 s = sceneIn(view, r, vec3(0.0, 1.0, 0.0), 0.05); above = mix(above, s.rgb, s.a); }
#endif
        c = mix(c * (1.0 - (1.0 - exp(-0.40 * WET_SURFACES * WET_DARK)) * damp), above, saturate(f * (0.25 * WET_SURFACES + 0.75 * puddle) + 0.10 * puddle * PUDDLES) * damp) + skyLight * rings.z * mix(0.19, 0.22, puddle) * damp;
    }
    if (flash.w > 0.004) c += albedo * zapOn(leafy ? normalize(n + vec3(0.0, 0.5, 0.0)) : n, flash) * ao * open * open;
#endif

    if (!hand && isEyeInWater == 0) {
        dustLies = smoothstep(0.30, 0.85, up);
        vec4 fog = hazeAt(colortex6, uv, hills, dist, dir, sunDir, outside, lm.y, haze, lightDir, lightColor, skyLight);
        if (flash.w > 0.004) fog.rgb += zapOn(vec3(0.0, 1.0, 0.0), flash) * 0.12 * max(outside, open);
        if (!away) fog.a = max(fog.a, bareRim(world, px));
        c = veil(c, fog);
#if !defined NETHER && !defined END
        if (DEEP_FOG > 0.0) c *= mix(exp(-dist * 0.022 * DEEP_FOG), 1.0, max(outside, lm.y));
#endif
    }
    return c;
}

void paint() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depthtex0, px, 0).r;
    vec2 at = uv - jitter() * 0.5;
    bool away = false;                          // 近处没有东西，但是有 Distant Horizons 画的远景
    vec3 there = vec3(0.0);
#ifdef DISTANT_HORIZONS
    if (depth >= 1.0) {
        float d = texelFetch(dhDepthTex0, px, 0).r;
        away = d < 1.0;
        there = viewFromDistant(vec3(at, d));
    }
#endif
    bool sky = depth >= 1.0 && !away;
    vec4 data = texelFetch(colortex1, px, 0);
    if (sky || dot(data, vec4(1.0)) == 0.0) color = vec4(skyThere(at, px, sky), 1.0);                      // 天空。半透明的东西画在天空前面，写了深度，但没有材质，也算。整套天空只在这里算一处：写成两处的话程序大一倍，整屏都慢
    else {
        vec3 n;
        vec2 lm;
        int mat;
        float param;
        bool mine = readSurface(data, n, lm, mat, param);
#if DEBUG_VIEW > 0
        vec3 albedo = natural(texelFetch(colortex0, px, 0).rgb);
#endif
#if DEBUG_VIEW == 1                              // 材质编号，每种一个颜色；不认识的闪白
        vec3 paint[11] = vec3[11](vec3(1.0, 0.0, 1.0), vec3(0.25), vec3(0.1, 0.7, 0.1), vec3(0.0, 0.35, 0.05), vec3(1.0, 0.85, 0.2), vec3(0.2, 0.5, 1.0), vec3(0.9, 0.35, 0.1), vec3(1.0), vec3(0.0, 0.8, 0.9), vec3(1.0, 0.1, 0.0), vec3(0.6, 0.6, 1.0));
        color = vec4(mine && mat < 11 ? paint[mat] * (0.4 + 0.6 * param) : vec3(4.0), 1.0);
#elif DEBUG_VIEW == 2                            // 法线
        color = vec4(pow(n * 0.5 + 0.5, vec3(2.2)), 1.0);
#elif DEBUG_VIEW == 3                            // 方块光、天光
        color = vec4(lm.x, lm.y, 0.0, 1.0);
#elif DEBUG_VIEW == 4                            // 材质本色
        color = vec4(albedo, 1.0);
#else
        if (!mine) color = vec4(asSeen(natural(texelFetch(colortex0, px, 0).rgb)), 1.0);                                // 模组用自己的着色器画的，颜色已经是最后要看到的样子
        else if (mat == M_LIT) color = vec4(natural(texelFetch(colortex0, px, 0).rgb), 1.0);
        else {
            bool hand = depth < 0.56;
            color = vec4(solid(px, away ? there : viewFromScreen(vec3(at, hand ? depth * 8.0 - 3.5 : depth)), hand, away, data, n, lm, mat, param), 1.0);
        }
#endif
    }
}

/** 光照算出来的亮度，到屏幕上大概是什么颜色；和反过来。只求一去一回正好抵消。 */
vec3 toScreen(vec3 c) { c *= 0.5; return min(pow(saturate(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14)), vec3(1.0 / 2.2)), vec3(0.955)); }
vec3 fromScreen(vec3 s) {
    vec3 y = pow(clamp(s, vec3(0.0), vec3(0.955)), vec3(2.2)), b = 0.59 * y - 0.03, a = 2.51 - 2.43 * y;
    return (b + sqrt(b * b + 0.56 * a * y)) / a;
}

uniform int extraLayer;                                                      // 配套小模组填的：这一帧 colortex11 上有没有东西

void main() {
    covered = gathered;
    caveEyes = 1.0 - outside;
    paint();
    if (extraLayer == 0) return;
    vec4 over = texelFetch(colortex11, ivec2(gl_FragCoord.xy), 0);            // 模组自带着色器画的半透明东西，光照算完再叠上去
    if (over.a + over.r + over.g + over.b > 0.004) {                          // 它们的透明度是照着屏幕颜色调的，所以换算到屏幕颜色再混，浓淡才和关光影时一样
        vec3 s = toScreen(color.rgb);
        color.rgb = max(fromScreen(s * (1.0 - over.a) + over.rgb) + (color.rgb - fromScreen(s)) * (1.0 - over.a), vec3(0.0));
    }
}
