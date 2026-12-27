// 风。花草、树叶的顶点怎么摆；人走过时，草怎么让开。影子和画面用同一个函数，影子才对得上
#include "/lib/season.glsl"
#ifdef COLORED_LIGHT
#include "/lib/voxel.glsl"
uniform usampler3D voxel_at;
#endif

#include "/lib/tracks.glsl"
#include "/lib/wind.glsl"
uniform float rain_wind;                 // 下雨、打雷时风大多少
uniform vec3 relativeEyePosition;        // 第三人称时，人在镜头的哪边
uniform bool firstPersonCamera;

/** 一阵阵的风：大片的田里能看到风吹过去的波纹。 */
float gust(vec2 xz) {
#if WIND_SHIFT > 0
    vec2 far_ = WIND_LOW * (43000.0 * SWAY_SPEED);                                   // 波纹和云往同一边走，一秒十二格上下
    float a = sin(dot(xz + far_, vec2(0.083, 0.047))), b = sin(dot(xz + far_ * 0.78, vec2(-0.031, 0.069)) + a * 0.6);
#else
    float a = sin(dot(xz, vec2(0.083, 0.047)) + swingAt(1.15 * SWAY_SPEED)), b = sin(dot(xz, vec2(-0.031, 0.069)) - swingAt(0.71 * SWAY_SPEED) + a * 0.6);
#endif
    return mix(0.553, (0.35 + 0.65 * sqr(0.5 + 0.25 * (a + b))) * (0.65 + 0.35 * WIND_PACE), GUSTS);              // 0.553 是平均有多大：“阵风”只改一阵强一阵弱，总的风力不变。云走得快的时候，草也摆得大一些
}

/** at 是方块中心（世界坐标），high 是这个顶点离根部多高（0 到 1，两格高的植物到 2）。 */
vec3 swayPlant(vec3 at, float high) {
    float g = gust(at.xz) * (1.0 + rain_wind * 0.8 * STORM_WIND) * WAVE_AMOUNT;
    float lean = 0.10 + 0.20 * g;
    float quick = sin(swingAt(3.1 * SWAY_SPEED) + dot(at.xz, vec2(1.7, 2.3))) * 0.055 * (0.4 + g), side = sin(swingAt(2.3 * SWAY_SPEED) + dot(at.xz, vec2(2.9, -1.3))) * 0.05 * (0.4 + g);
    vec2 push = (DOWNWIND * ((lean * 0.55 * g + quick) * 0.93) + vec2(-DOWNWIND.y, DOWNWIND.x) * (side * 0.93)) * high;          // 往下风头倒
    return vec3(push.x, -dot(push, push) * 0.35, push.y);
}

vec3 swayLeaf(vec3 p) {
    float g = gust(p.xz) * (1.0 + rain_wind * STORM_WIND) * WAVE_AMOUNT;
    return vec3(sin(swingAt(1.9 * SWAY_SPEED) + p.x * 1.3 + p.y * 2.1 + p.z * 0.7), sin(swingAt(2.3 * SWAY_SPEED) + p.x * 0.9 - p.z * 1.7) * 0.6, sin(swingAt(1.7 * SWAY_SPEED) - p.x * 0.8 + p.y * 1.5 + p.z * 1.9)) * (0.012 + 0.032 * g);
}

/** 人的眼睛在哪，以镜头为原点。第三人称时镜头正对着人，沿着视线往前就是（和 player.glsl 一样）。 */
vec3 walker() {
    if (firstPersonCamera) return vec3(0.0);
    float back = length(relativeEyePosition);
    return -gbufferModelViewInverse[2].xyz * (abs(back - 4.0) < 0.3 ? 4.0 : back);          // 人的位置一秒只更新 20 次，走动时距离会来回差一点。镜头平时离人正好 4 格，直接取整，草才不抖
}
/** 人走过草地，身边的草往外倒、往下压。at 是这一格的中心，以镜头为原点；root 是根部有多高，high 是这个顶点离根部多高。
    倒得最厉害的是半步以外的。正脚下的只往下压，不往哪边倒，不然人从草上走过去时它会突然换一边。 */
vec3 pushedBy(vec2 away, float lift, float wide, float high) {
    float near = sqr(saturate(1.0 - dot(away, away) / wide)) * smoothstep(1.7, 0.7, abs(lift));
    return vec3(away * 1.10 * near * STEP_ASIDE, exp(-0.68 * near * STEP_ASIDE) - 1.0).xzy * high;
}
vec3 stepAside(vec3 at, float root, float high) {
    vec3 me = walker(), move = pushedBy(at.xz - me.xz, root - me.y + 1.62, 2.3, high);
    if (tracked() && dot(at, at) < 700.0) {                                       // 别的玩家、动物走过也一样，配套模组记着离得最近的几个
        int count = trackInfo(0).a;
        if (count > 0) {
            vec2 here = vec2(trackBase()) + fract(cameraPosition.xz) + at.xz;
            for (int i = 0; i < min(count, 8); i++) {
                vec2 o = trackAway(here, trackInfo(16 + 2 * i));
                if (dot(o, o) > 9.0) continue;
                ivec4 b = trackInfo(17 + 2 * i);
                float up = mod(root + cameraPosition.y - float(b.a * 256 + b.r) / 256.0 + 128.0, 256.0) - 128.0;
                move += pushedBy(o, up, 2.3 * clamp(float(b.g) / 32.0 / 0.6, 0.5, 3.0), high);
            }
        }
    }
    return move;
}

/** 甘蔗、竹子是一节一节叠起来的，每节都是单独的方块。这个顶点离整根的底部有多高（几格）；数不出来（太远，或者关了彩色灯光）就是 -1。
    p 是这一节的中心，以人为原点。sure 是有多大把握，到了记录范围的边上慢慢变成 0，免得一下子变样。 */
float stalkHeight(vec3 p, vec3 toCenter, out float sure) {
    sure = 0.0;
#ifdef COLORED_LIGHT
    float below = 0.0;
    for (int i = 1; i < 16; i++) {
        vec3 q = p - vec3(0.0, float(i), 0.0);
        if (!nearEnough(q) || !isStalk(texelFetch(voxel_at, voxelCell(q), 0).r)) break;
        below += 1.0;
    }
    vec3 far3 = abs(p - vec3(0.0, below, 0.0)) / (vec3(VOX) * 0.5);                 // 拿根部的位置算，整根的把握一样大，节和节才接得上
    sure = 1.0 - smoothstep(0.75, 0.93, max(far3.x, max(far3.y, far3.z)));
    return min(below + saturate(0.5 - toCenter.y), 15.0);
#else
    return -1.0;
#endif
}

/** id 是 block.properties 里的编号，tint 是游戏给它染的颜色。返回这个顶点要挪多少。 */
vec3 sway(int id, vec3 world, vec3 toCenter, bool top, float skyLight, vec3 tint) {
    float calm = mix(INDOOR_SWAY, 1.0, smoothstep(0.3, 0.8, skyLight));                       // 屋里没有风
    vec3 at = world + toCenter, move = vec3(0.0);
    float high = id == 10003 ? (top ? 1.8 : 0.9) : !top ? 0.0 : id == 10001 ? 1.0 : id == 10002 ? 0.9 : 0.0;          // 草和花：这个顶点离根部多高
    if (high > 0.0) {
#ifdef WAVING_PLANTS
        if (calm > 0.0) move = swayPlant(at, high) * calm;
#endif
        if (STEP_ASIDE > 0.0) move += stepAside(at - cameraPosition, at.y - cameraPosition.y - (id == 10003 ? 1.5 : 0.5), high);
        if (GRASS_HEIGHT != 1.0 && grassy(tint)) { move *= GRASS_HEIGHT; move.y += (GRASS_HEIGHT - 1.0) * (id == 10001 ? 1.0 : id == 10002 || !top ? 1.0 : 2.0); }
        return move;
    }
    if (id == 10007) {                                                 // 整根一起弯：越往上弯得越多，节和节接得上
        float sure, h = stalkHeight(at - cameraPosition, toCenter, sure);
        if (sure <= 0.0) return move;
#ifdef WAVING_PLANTS
        if (calm > 0.0) move = swayPlant(at, 2.4 * (1.0 - exp(-h * h / (h + 3.0) / 2.4))) * calm * sure;
#endif
        if (STEP_ASIDE > 0.0) {                                        // 杆子硬，倒得少，也不往下压
            float feet = walker().y - 1.62;
            move += stepAside(at - cameraPosition, feet, clamp(min(h, world.y - cameraPosition.y - feet), 0.0, 1.6)) * vec3(0.5, 0.1, 0.5) * sure;
        }
        return move;
    }
#ifdef WAVING_LEAVES
    if (calm > 0.0 && id == 10004) return swayLeaf(world) * calm;
    if (calm > 0.0 && id == 10005) return swayLeaf(world) * calm * 0.7;
#endif
    return move;
}
