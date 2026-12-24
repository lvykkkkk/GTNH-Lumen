// 延迟光照：给每个像素只算一次光，再画天空和远处的雾
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#define WEATHER_GIVEN
#include "/lib/clouds.glsl"
#include "/lib/flash.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#include "/lib/player.glsl"
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform sampler3D glow_at;
/** 这个地方的灯光是什么颜色。 */
vec3 lampAt(vec3 p, bool alone) {
    if (!nearEnough(p)) return plainLamp();
    vec3 at = fract((p + cameraPosition) / vec3(VOX)), l = textureLod(glow_at, at, 0.0).rgb;
    float peak = max(l.r, max(l.g, l.b));
    if (alone && peak < 0.002) return mix(vec3(1.0), plainLamp(), peak * 500.0);            // 附近没有灯却很亮，是东西自己发亮，用白光
    vec3 tint = mix(l, vec3(luma(l)), 0.14) / max(mix(peak, luma(l), 0.35), 1e-6);                            // 深蓝、深红的灯不会显得太暗
    if (LAMP_SATURATION != 1.0) { float was = luma(tint); tint = pow(max(tint, vec3(0.0)), vec3(LAMP_SATURATION)); tint *= was / max(luma(tint), 1e-4); }       // 乘方而不是拉开，再浓也不会变成纯色
    vec3 e = abs(p) / (vec3(VOX) * 0.5);
    return max(mix(plainLamp(), tint, smoothstep(0.0, 0.002, peak) * (1.0 - smoothstep(0.75, 0.95, max(e.x, max(e.y, e.z))))), vec3(0.02));
}
#endif
uniform sampler2D depthtex0, colortex0, colortex1, colortex3, colortex4, colortex6, colortex7, colortex10, colortex11;
uniform sampler2D feather;
uniform int heldBlockLightValue, heldBlockLightValue2, isEyeInWater, moonPhase;
in vec2 uv;
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine, spread;
flat in vec4 flash;                 // 闪电，见 flash.glsl
flat in float outside, glassTop, haze, big, drip, gathered;           // 后两个：雨雪让空气多浑浊，雨有多大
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
    if (dir.y > 0.0 && drawn.g < SKY_DRAWN * 0.5) dir = normalize(vec3(dir.x, 0.0, dir.z));               // 这个世界没画天空，原版到处是雾的颜色
#endif
    vec3 base = skyBase(colortex6, dir, sunDir);
    drawn *= 1.0 - 0.75 * thickFog(far);                        // 浓雾里太阳和星星只剩一点影子
    float cover = saturate(max(drawn.r, max(drawn.g, drawn.b)) * 1.5);
    return base * (1.0 - cover) + drawn;
#elif defined END
    float up = sqrt(dir.y * dir.y + 0.004);
    vec3 c = skyBase(colortex6, dir, sunDir);
    float t = frameTimeCounter * 0.0008, a = textureLod(noisetex, dir.xz / (up + 0.55) * 0.42 + t, 0.0).r, b = textureLod(noisetex, dir.zx / (up + 0.55) * 1.1 - t, 0.0).r;
    c = c * mix(1.0, END_BRIGHTNESS, 0.6) + (vec3(0.30, 0.12, 0.52) * sqr(smoothstep(0.42, 1.0, a)) * (0.3 + b) + vec3(0.06, 0.16, 0.34) * sqr(smoothstep(0.5, 1.0, b)) * a) * END_NEBULA;        // 星云
    return c + stars(vec3(dir.x, abs(dir.y), dir.z), 0.8);
#elif defined NETHER
    return skyBase(colortex6, dir, sunDir);
#else
    vec3 c = skyBase(colortex6, dir, sunDir);
    float clear = 1.0 - gathered * underRain();
    c += sunAndMoon(dir, sunDir, sunShine, moonShine, moonPhase) * clear * open * open * open;            // 光在云里撞几次就散了，所以云稍微厚一点就看不出太阳的圆盘，只剩一片亮
    float dark = saturate(-sunDir.y * 5.0 - 0.1) * clear;
    if (dark > 0.0) {
        c += stars(dir, dark) + milkyWay(cloud_noise, dir, dark);
        if (SHOOTING_STARS > 0) c += shootingStars(dir) * dark;
    }
#if RAINBOW > 0
    float bow = clear * smoothstep(0.02, 0.10, sunDir.y) * smoothstep(0.72, 0.55, sunDir.y) * (RAINBOW == 1 ? smoothstep(0.04, 0.35, rain_wet) * (1.0 - rainStrength) * (1.0 - rain_snow) * (1.0 - rain_dry) : 1.0);        // 太阳太高时彩虹在地平线以下
    if (bow > 0.0) c *= mix(vec3(1.0), rainbow(dir, sunDir), bow);
#endif
#ifdef CLOUDS
    if (dir.y > 0.03) {
        Weather w = weatherNow();
        vec2 thin = highClouds(feather, dir, lightDir, w) * vec2(clear, 1.0);
        c = mix(c, (lightColor * (0.17 + 0.8 * phaseMie(dot(dir, lightDir), 0.6)) + skyLight * 0.5 + duskGlow(dir, sunDir)) * thin.y, min(thin.x * 0.50, 0.85));
        if (w.veil > 0.01) c += lightColor * iceHalo(dir, lightDir, w) * 0.050 * clear;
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
    vec4 cloud = textureLod(colortex3, uv, 0.0);
#ifdef CLOUDS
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
    // 天空前面已经画过半透明的东西（光束、力场、玻璃似的机器）：盖住的部分按四周的光照亮，叠加发光的直接加上去
    float cover = texelFetch(colortex7, px, 0).r;
    if (lightningBoltPosition.w > 0.5 && cover < 0.004) drawn = pow(min(drawn, 5.0) / 4.9, vec3(3.0)) * 4.0;                 // 闪电。游戏是一层套一层画的粗管子，只留中间一道亮芯，边上淡下去
    sky = sky * (1.0 - cover) + drawn * (cover > 0.004 ? skyLight + lightColor * 0.45 + 0.05 : vec3(2.0));
#endif
    return sky;
}

/** 从半分辨率的结果里取角落变暗和光柱，只用和这个像素差不多远的那几个。 */
vec2 fromHalf(float z, out vec3 glass) {
    vec2 size = vec2(textureSize(colortex4, 0)), p = uv * size - 0.5, f = fract(p);
    vec2 base = (floor(p) + 1.0) / size;
    vec4 zs = textureGather(colortex4, base, 2), a = textureGather(colortex4, base, 0);
    vec4 w = vec4((1.0 - f.x) * f.y, f.x * f.y, f.x * (1.0 - f.y), (1.0 - f.x) * (1.0 - f.y));
    w *= 1.0 / (0.02 + abs(zs - z) / z * 12.0) + 1e-3;
    w /= dot(w, vec4(1.0));
    glass = glassTop > -9000.0 ? vec3(dot(textureGather(colortex10, base, 0), w), dot(textureGather(colortex10, base, 1), w), dot(textureGather(colortex10, base, 2), w)) : vec3(1.0);
    return vec2(dot(a, w), dot(min(textureGather(colortex4, base, 3), vec4(1.0)), w));
}

/** 已经是屏幕上该看到的颜色，换算成光照以后的亮度：抵消最后那一步的色调曲线，看起来和关光影时一样。 */
vec3 asSeen(vec3 screen) {
    vec3 c = toLinear(saturate(screen));
    float l = luma(c);
    return c * (1.4 + 0.9 * exp(-l * 14.0) + 1.9 * smoothstep(0.5, 1.0, l));
}

void paint() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depthtex0, px, 0).r;
    vec2 at = uv - jitter() * 0.5;
    vec3 eyeOffset = gbufferModelViewInverse[3].xyz;
    bool away = false;                          // 近处没有东西，但是有 Distant Horizons 画的远景
    vec3 there = vec3(0.0);
#ifdef DISTANT_HORIZONS
    if (depth >= 1.0) {
        float d = texelFetch(dhDepthTex0, px, 0).r;
        away = d < 1.0;
        there = viewFromDistant(vec3(at, d));
    }
#endif
    if (depth >= 1.0 && !away) {
        vec3 dir = normalize(worldFromView(viewFromScreen(vec3(at, 1.0))) - eyeOffset);
        color = vec4(skyBehind(dir, px), 1.0);
#if !defined NETHER && !defined END && !defined OTHER
        if (MIST > 0.0 && dir.y > -0.2) {                                                    // 薄雾也要遮住贴着地平线的天空
            float d = min(SIGHT * 2.0, max(GROUND_FOG_TOP + 12.0 - cameraPosition.y, 2.0) / max(dir.y, 0.004));
            color.rgb = mix(color.rgb, mistColor(dir, lightDir, lightColor, skyLight), mist(d, dir) * outside);
        }
#endif
        return;
    }
    vec3 albedo = texelFetch(colortex0, px, 0).rgb;
    vec4 data = texelFetch(colortex1, px, 0);
    vec3 n;
    vec2 lm;
    int mat;
    float param;
    bool mine = readSurface(data, n, lm, mat, param);
#if DEBUG_VIEW == 1                              // 材质编号，每种一个颜色；不认识的闪白
    vec3 paint[11] = vec3[11](vec3(1.0, 0.0, 1.0), vec3(0.25), vec3(0.1, 0.7, 0.1), vec3(0.0, 0.35, 0.05), vec3(1.0, 0.85, 0.2), vec3(0.2, 0.5, 1.0), vec3(0.9, 0.35, 0.1), vec3(1.0), vec3(0.0, 0.8, 0.9), vec3(1.0, 0.1, 0.0), vec3(0.6, 0.6, 1.0));
    color = vec4(mine && mat < 11 ? paint[mat] * (0.4 + 0.6 * param) : vec3(4.0), 1.0); return;
#elif DEBUG_VIEW == 2                            // 法线
    color = vec4(pow(n * 0.5 + 0.5, vec3(2.2)), 1.0); return;
#elif DEBUG_VIEW == 3                            // 方块光、天光
    color = vec4(lm.x, lm.y, 0.0, 1.0); return;
#elif DEBUG_VIEW == 4                            // 材质本色
    color = vec4(albedo, 1.0); return;
#endif
    if (dot(data, vec4(1.0)) == 0.0) {          // 半透明的东西画在天空前面，写了深度，但没有材质
        color = vec4(skyBehind(normalize(worldFromView(viewFromScreen(vec3(at, 1.0))) - eyeOffset), px), 1.0);
        return;
    }
    if (!mine) {                                // 模组用自己的着色器画的，颜色已经是最后要看到的样子
        color = vec4(asSeen(albedo), 1.0);
        return;
    }
    if (mat == M_LIT) { color = vec4(albedo, 1.0); return; }

    bool hand = depth < 0.56;
    vec3 view = away ? there : viewFromScreen(vec3(at, hand ? depth * 8.0 - 3.5 : depth)), world = hand ? vec3(0.0, -0.3, 0.0) : worldFromView(view);
    float dist = length(world);
    vec3 dir = hand ? normalize(mat3(gbufferModelViewInverse) * view) : (world - eyeOffset) / max(length(world - eyeOffset), 1e-3);

    vec2 falls = vec2(0.0);                     // 这里下的是雨、是雪
    float lying = 0.0;                          // 盖了多少雪
    int side = carvedSide(data.a);              // 做了立体贴图的，要看方块的面朝哪边，不能看缝的侧壁朝哪边：顶面的缝会被雪填平，侧面的缝里不积雪
    float up = side == 2 ? 1.0 : side == 1 ? 0.0 : mat == M_LEAF && n.y > -0.5 ? max(n.y, 0.56) : n.y;                 // 树冠的侧面也会沾上一些
#if !defined NETHER && !defined END
    if (max(rain_wet, rain_white * SNOW_COVER) > 0.01 && up > 0.3 && lm.y > 0.85 && !hand && mat != M_LAVA && mat != M_GLOW && mat != M_ENTITY) {
        falls = fallsAt(world);
        float white = rain_white * falls.y * SNOW_COVER;
        if (white > 0.01) {                     // 露天朝上的面慢慢变白：先是一块一块的，后来连成片。灯旁边积不住
            vec2 p = (world + cameraPosition).xz;
            float rough = textureLod(noisetex, p / 41.0, 0.0).b * 0.50 + textureLod(noisetex, p.yx / 9.0, 0.0).b * 0.32 + textureLod(noisetex, p / 2.3, 0.0).b * 0.18;
            lying = smoothstep(rough - 0.10, rough + 0.14, white * 1.15) * smoothstep(0.945, 0.985, lm.y) * smoothstep(0.35, 0.80, up) * (1.0 - smoothstep(0.62, 0.75, lm.x));
            // 花草从尖上往下白；机器顶上的图案要认得出来；选中方块的框、挖掘的裂纹（colortex7 记着）要露在雪上面
            lying *= mat == M_PLANT ? 0.10 + 0.55 * smoothstep(0.30, 0.95, fract(world.y + cameraPosition.y - 0.02)) : mat == M_METAL || mat == M_PBR && param > 0.5 ? 0.70 : 0.94;
            lying *= 1.0 - texelFetch(colortex7, px, 0).r;
            float lift = fract(world.y + cameraPosition.y + 0.004);
            lying *= 1.0 - 0.80 * smoothstep(0.012, 0.018, lift) * smoothstep(0.100, 0.080, lift) * smoothstep(36.0, 18.0, dist);              // 铁轨、红石线、压力板这些贴着地的薄片少盖一点，远了量不准就不管
            albedo = mix(albedo, vec3(0.80, 0.84, 0.90), lying);
            n = normalize(mix(n, vec3(0.0, 1.0, 0.0), side == 2 ? lying : lying * 0.7));
            if (lying > 0.35 && (mat == M_METAL || mat == M_PBR)) mat = M_BLOCK;
        }
    }
#endif

    float held = HAND_LIGHT > 0.0 ? min(float(max(heldBlockLightValue, heldBlockLightValue2)) / 15.0, 1.0) : 0.0;                 // 手里拿着的光源
    float torch = held * saturate(1.0 - (firstPersonCamera ? dist : length(world - relativeEyePosition)) / (held * 13.0 * HAND_LIGHT + 1.0));       // 第三人称时从玩家身上算起
    vec3 lamp = plainLamp();
#ifdef COLORED_LIGHT
    if (lm.x > 0.02) lamp = mix(lampAt((hand ? vec3(0.0) : world) + n * 0.55, mat == M_ENTITY || mat == M_GLOW), lamp, saturate((torch - lm.x) * 4.0 + 0.3) * step(0.01, torch));
#endif
    lm.x = max(lm.x, torch);

    vec3 glass;
    vec2 small = fromHalf(-view.z, glass);
    if (hand) glass = vec3(1.0);
    float ao = hand ? 1.0 : small.x;
    float shadow = 0.0, cloudy = 0.0;
    float NoL = dot(n, lightDir);
    bool leafy = mat == M_PLANT || mat == M_LEAF;
    float open = openSky(lm.y);
    if (open > 0.02 && (NoL > 0.0 || leafy) && dot(lightColor, vec3(1.0)) > 1e-4) {
#ifdef SHADOWS
        shadow = sunShadow(world, leafy ? vec3(0.0, 1.0, 0.0) : n, leafy ? 0.8 : NoL, ign(gl_FragCoord.xy, frameCounter), leafy ? 1.0 : 0.0);
        shadow *= smoothstep(0.02, 0.25, open + (dist < shadowDistance * 0.8 ? 0.25 : 0.0));
#ifdef CONTACT_SHADOWS
        if (!hand) shadow *= small.y;
#endif
#ifndef CREATURE_SHADOWS
        if (!hand && dist < 24.0 && shadow > 0.0) {
            float turn = ign(gl_FragCoord.xy, frameCounter) * 6.2831853, r = sqrt(ign(gl_FragCoord.yx + 17.0, frameCounter)) * 0.016 * SHADOW_SOFTNESS;
            vec3 side = normalize(cross(lightDir, vec3(0.0, 0.0, 1.0)));
            shadow *= playerShadow(world, normalize(lightDir + (side * cos(turn) + cross(side, lightDir) * sin(turn)) * r));
        }
#endif
#else
        shadow = smoothstep(0.82, 0.94, open);
#endif
        if (shadow > 0.0 || mat == M_LEAF) cloudy = cloudShadow(world + cameraPosition, lightDir);            // 本来就晒不到太阳的，不用再看天上
        shadow *= cloudy * mix(unpackCarve(data.a), 1.0, lying);
    }
    if (mat == M_LEAF) param = exp(-behindBy * 0.62) * open * open * cloudy * (away ? 0.4 : 1.0);                 // 树叶没有光泽，这一格拿来记光还剩多少
    Sun sun = Sun(lightDir, lightColor * glass, skyLight + spread, bounce, lamp);
    vec3 c = lightSurface(albedo, n, lm, mat, param, shadow, ao, dir, sun);

#ifdef METAL_SHINE
    if (mat == M_METAL) {
        vec3 r = reflect(dir, n);
        float f = min((0.04 + param * 0.30 + (0.96 - param * 0.30) * pow(saturate(1.0 + dot(dir, n)), 5.0) * 0.5) * METAL_STRENGTH, 0.95), rough = mix(0.50, 0.26, param);
        vec3 mirror = around(r, rough) * lm.y * lm.y + torchLight(lm.x, lamp) * 0.25;
#ifdef GLOSSY_REFLECTIONS
        if (param > 0.45 && !hand) { vec4 s = sceneIn(view, r, n, 0.35); mirror = mix(mirror, s.rgb, s.a); }                // 只有金属块这样亮的才映得出东西，机器外壳太糙
#endif
        c = mix(c, mirror * min(mix(vec3(1.0), albedo * 2.2, 0.6), vec3(SHINE_MOST)), f * ao) + lightColor * glass * specular(n, dir, lightDir, rough) * shadow * 0.64 * METAL_STRENGTH * param * param * mix(vec3(1.0), albedo * 2.0, 0.7);          // 机器外壳只是微微有光泽，太强的话深色的机器顶会被太阳晃成一片白
    }
#endif
#ifdef PBR_PACK
    if (mat == M_PBR) {                         // 材质包里写了这一点有多光滑、是不是金属
        float v = floor(param * 31.0 + 0.5);
        bool metal = v > 15.5;
        float smooth_ = (metal ? v - 16.0 : v) / 15.0;
        if (metal || smooth_ > 0.20) {                          // 石头、砖、泥土这些粗糙的不反光
            vec3 r = reflect(dir, n), f0 = metal ? albedo * 0.92 + 0.03 : vec3(0.04);                          // 金属的反光带着自己的颜色
            vec3 f = f0 + (max(vec3(smooth_), f0) - f0) * pow(saturate(1.0 + dot(dir, n)), 5.0) * (0.25 + 0.75 * smooth_);
            vec3 mirror = around(r, 1.0 - smooth_) * lm.y * lm.y + torchLight(lm.x, lamp) * 0.30 + caveLight();
#ifdef GLOSSY_REFLECTIONS
            float clear = smoothstep(0.50, 0.72, smooth_);
            if (clear * f.g > 0.02 && !hand) { vec4 s = sceneIn(view, r, n, 1.0 - smooth_); mirror = mix(mirror, s.rgb, s.a * clear); }
#endif
            float keep = metal ? mix(0.70, 0.36, smooth_) : 1.0 - f.g;                                          // 越亮的金属，自己的底色越少，主要靠反光
            c = c * mix(1.0, keep, min(METAL_STRENGTH, 1.0)) + mirror * min(f * ao * (0.35 + 0.65 * smooth_) * METAL_STRENGTH, vec3(SHINE_MOST));
            c += lightColor * glass * specular(n, dir, lightDir, mix(0.60, 0.16, smooth_)) * shadow * METAL_STRENGTH * (metal ? f0 * 0.60 : vec3(0.08) + f) * smooth_;
        }
    }
#endif
    float damp = rain_wet * falls.x * (1.0 - lying) * smoothstep(0.85, 0.95, lm.y), pools = PUDDLES * mix(0.50, 1.20, big);
    if (damp > 0.01 && n.y > 0.7 && up > 0.7 && !leafy) {                       // 下雨时地面积水反光，雨越大水洼越多
        vec2 where = (world + cameraPosition).xz;
        float puddle = saturate(pools * smoothstep(0.55 - 0.10 * pools, 0.72, textureLod(noisetex, where / 46.0, 0.0).b)) * smoothstep(0.85, 0.95, lm.y) * damp;
        vec3 level = vec3(0.0, 1.0, 0.0), rings = vec3(0.0);
        if (puddle > 0.05 && dist < 22.0 && drip > 0.02) rings = drips(where, drip) * (1.0 - dist / 22.0);
        level = normalize(vec3(rings.xy * 0.18, 1.0).xzy);
        vec3 r = reflect(dir, level);
        r.y = abs(r.y);
        float f = 0.02 + 0.98 * pow(saturate(1.0 + dir.y), 5.0);
        vec3 above = skyColorAt(colortex6, r, sunDir);
#ifdef GLOSSY_REFLECTIONS
        if (puddle > 0.1) { vec4 s = sceneIn(view, r, vec3(0.0, 1.0, 0.0), 0.05); above = mix(above, s.rgb, s.a); }
#endif
        c = mix(c * (1.0 - (1.0 - exp(-0.40 * WET_SURFACES)) * damp), above, saturate(f * (0.25 * WET_SURFACES + 0.75 * puddle) + 0.10 * puddle * PUDDLES) * damp) + skyLight * rings.z * puddle * 0.22;
    }
    if (flash.w > 0.004) c += albedo * zapOn(leafy ? normalize(n + vec3(0.0, 0.5, 0.0)) : n, flash) * ao * open * open;

    if (!hand && isEyeInWater == 0) {
        vec4 fog = fogAt(skyBase(colortex6, dir, sunDir), dist, dir, outside, lm.y, haze, lightDir, lightColor, skyLight);
        if (flash.w > 0.004) fog.rgb += zapOn(vec3(0.0, 1.0, 0.0), flash) * 0.12 * max(outside, open);
        if (!away) fog.a = max(fog.a, bareRim(world, px));
        c = veil(c, fog);
#if !defined NETHER && !defined END
        if (DEEP_FOG > 0.0) c *= mix(exp(-dist * 0.022 * DEEP_FOG), 1.0, max(outside, lm.y));
#endif
    }
    color = vec4(c, 1.0);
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
    paint();
    if (extraLayer == 0) return;
    vec4 over = texelFetch(colortex11, ivec2(gl_FragCoord.xy), 0);            // 模组自带着色器画的半透明东西，光照算完再叠上去
    if (over.a + over.r + over.g + over.b > 0.004) {                          // 它们的透明度是照着屏幕颜色调的，所以换算到屏幕颜色再混，浓淡才和关光影时一样
        vec3 s = toScreen(color.rgb);
        color.rgb = max(fromScreen(s * (1.0 - over.a) + over.rgb) + (color.rgb - fromScreen(s)) * (1.0 - over.a), vec3(0.0));
    }
}
