// 生物、掉落物、箱子之类单独画的机器、手里的东西。粒子和雨雪在 air.fsh。
// 延迟光照之前画的，只记下材质，统一打光；之后才画的，自己算光。
//   BLENDED        开着半透明混合的
//   ALWAYS_AFTER   一定在延迟光照之后的（手里的半透明物品）
//   EYES           会发光的眼睛
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
uniform sampler2D gtexture, colortex6;
uniform vec4 entityColor;
uniform ivec4 blendFunc;
uniform int blockEntityId, currentRenderedItemId;
#ifdef CREATURE
uniform int entityId;                           // entity.properties 里的编号，没登记的是 -1
#endif
uniform int isEyeInWater;
#include "/lib/sky.glsl"
#include "/lib/haze.glsl"
#include "/lib/portal.glsl"
in vec2 uv, lm;
in vec4 tint;
in vec3 world, normal;
flat in float after;                            // 1：这一帧的延迟光照已经做过了
flat in vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat in float outside;
#ifdef EARLY
/* RENDERTARGETS: 0,1,7 */
layout(location = 2) out vec4 cover;            // 盖住了多少，后面是天空的时候要用。第二个数是水和粒子的记号，不能动
#else
/* RENDERTARGETS: 0,1 */
#endif
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;             // 最后一项是 0 时不改下面那层（见 shaders.properties 里的混合方式）

void main() {
    caveEyes = 1.0 - outside;
    vec4 c = texture(gtexture, uv) * tint;
#ifndef HAND
    if (blockEntityId >= 10050 && blockEntityId <= 10052 && (blockEntityId == 10050 || blendFunc.x != 0)) {     // 10050 末地门，10051 星空创造仪，10052 末影箱（只有里面是星空）
        if (blendFunc.x != 0 && blendFunc.y == 1) discard;                     // 原来一层层叠上去的星星，用不着了
        vec3 face = cross(dFdx(world), dFdy(world));
        face = dot(face, face) > 1e-16 ? normalize(face) : vec3(0.0, 1.0, 0.0);
        vec3 one = vec3(0.10, 0.85, 0.72), two = vec3(0.30, 0.22, 1.00);
        if (blockEntityId == 10051) { one = hue(frameTimeCounter * 0.02); two = hue(frameTimeCounter * 0.02 + 0.22); }
        color = vec4(starPortal(world, face, one, two) * (blockEntityId == 10050 ? max(PORTAL_GLOW, 0.1) : 1.0), 1.0);
        data.xy = vec2(pack2(octEncode(face)), pack2(lm));
        data.zw = vec2(surfaceTag(data.x, M_LIT, 0.0), 1.0);
#ifdef EARLY
        cover = vec4(1.0, 0.0, 0.0, 1.0);
#endif
        return;
    }
#endif
#ifdef BLENDED
    if (c.a < 0.004) discard;
    bool solid = c.a > 0.95;                    // 几乎不透明才算自己的材质；真正半透明的留着背后那层的材质，跟着背后一起受光
#else
    if (c.a < 0.1) discard;
    bool solid = true;
#endif
#ifdef EARLY
    cover = vec4(c.a, 0.0, 0.0, c.a);
#endif
#ifndef HAND
    c.rgb = mix(c.rgb, entityColor.rgb, entityColor.a);                        // 受伤变红、苦力怕变白
#endif
    vec3 n = normal;
    if (dot(n, n) < 0.01) n = cross(dFdx(world), dFdy(world));                 // 有的模组不给法线
    n = dot(n, n) > 1e-12 ? normalize(n) : vec3(0.0, 1.0, 0.0);
    if (!gl_FrontFacing && dot(n, world) > 0.0) n = -n;
    vec3 albedo = toLinear(c.rgb);
#ifdef BLENDED
    if (blendFunc.y == 772) c.a = pow(c.a, 1.6);                                // TNT 快爆时一闪一闪的白。原版是在显示用的亮度上加，这里加在材质上，同样的量会亮得多
#endif
    // 叠加上去的光效、按最亮画的部分，算自己发光
    vec2 at = lm;
    float shine = 0.9;
    bool glow = false;
    if (currentRenderedItemId == 20010) { glow = true; shine = 0.8; }                // 火把、灯笼：亮的地方自己发光，木棍、灯架还是照着周围的光
#ifdef BLENDED
    if (!glow && lm.x > 0.985) {
#else
    if (!glow && blendFunc.x != 0 && blendFunc.y == 1) glow = solid = max(albedo.r, max(albedo.g, albedo.b)) * (blendFunc.x == 770 ? c.a : 1.0) > 0.15;       // 只叠上去淡淡一层的，不改下面那层的材质
    if (!glow && lm.x > 0.985 && lm.y > 0.985) {
#endif
        glow = true;                            // 很多模组图省事，普通物品也按最亮来画。只当成不受光照影响，别再加一层灯光，不然灰的会亮成白的
        shine = 0.45;
        at.x = 0.55;
    }
#if defined BLENDED && !defined EARLY && !defined ALWAYS_AFTER
    if (glow) shine *= PARTICLE_GLOW;           // 模组自己画的光效、粒子
    if (blendFunc.y == 1) albedo *= PARTICLE_GLOW;
#endif
#ifdef EYES
    glow = true;
    shine = min(0.9 * EYE_GLOW, 1.0);
    albedo *= max(EYE_GLOW, 1.0);
#endif
#ifdef CREATURE
    // 暗处的生物、掉落物补一点光，大白天的露天不用补。画、展示框、船和矿车不算（30001），掉落物和经验球是 30002
    float lift = entityId == 30001 ? 0.0 : entityId == 30002 ? ITEM_LIGHT : MOB_LIGHT;
    if (lift > 0.0) at.x = max(at.x, 0.40 * sqrt(lift) * (1.0 - lm.y * smoothstep(0.0, 0.04, sunAngle) * smoothstep(0.50, 0.46, sunAngle)));
#endif
    data.xy = vec2(pack2(octEncode(n)), pack2(at));
    data.zw = vec2(surfaceTag(data.x, after > 0.5 ? M_LIT : glow ? M_GLOW : M_ENTITY, shine), solid ? 1.0 : 0.0);
    if (after < 0.5) { color = vec4(albedo, c.a); return; }

    float dist = length(world);
    vec3 dir = world / max(dist, 1e-3);
#ifdef BLENDED
    n = normalize(n * 0.4 + vec3(0.0, 0.7, 0.0));          // 手里的半透明物品有很多薄侧面，受光差太多会出一道道亮纹，压平一些
#endif
    float shadow = smoothstep(0.75, 0.95, openSky(lm.y)) * 0.75 * ridgeLit(world);
    float torch = glow && currentRenderedItemId != 20010 ? 0.0 : handLight(world);
    vec2 aim = handAim(world, n, at.x, torch);
    at.x = max(at.x, torch);
    vec3 lit = lightSurface(albedo, n, at, glow ? M_GLOW : M_ENTITY, shine, shadow, 1.0, dir, Sun(lightDir, lightColor, skyLight, bounce, lampWith(aim.x), aim));
    if (isEyeInWater == 0) { vec4 fog = hazeAt(colortex6, gl_FragCoord.xy / vec2(viewWidth, viewHeight), hillsNow(), dist, dir, sunDir, outside, lm.y, rainHaze(rainNow()), lightDir, lightColor, skyLight); lit = mix(lit, fog.rgb, fog.a); }
    color = vec4(lit, c.a);
}
