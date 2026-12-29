// 画天空那一层的两步（cloud.fsh 搬旧的，skynew.csh 算新的）都要用的：一个像素里有没有天空，被挡住没有
const vec4 LOST = vec4(0.0, 0.0, 0.0, -1000.0), WANTED = vec4(0.0, 0.0, 0.0, -2000.0);              // 被挡着、从来没画过的；露着、但没有旧画面可用，马上要算的
vec3 towards(vec2 at) { return normalize(worldFromView(viewFromScreen(vec3(at, 1.0))) - gbufferModelViewInverse[3].xyz); }
/** at 是屏幕上的位置，px 是第几个像素。limit 是算到多远为止，kind 是把它记成 0 到 1 的一个数，half.fsh 也这样记。人飞到云上面时，云会盖住地面，地面上的也算，只算到地面为止。
    不跟着抗锯齿抖：抖的话，上一帧的画面每帧都要偏一点点再混一次，站着不动云也越来越糊。 */
bool skyOpen(vec2 at, ivec2 px, out float limit, out float kind) {
#ifdef CLOUDS_FULL
    vec4 four = vec4(texelFetch(depthtex0, px, 0).r);
#else
    vec4 four = textureGather(depthtex0, at);
#endif
    float depth = min(min(four.x, four.y), min(four.z, four.w));
#ifdef DISTANT_HORIZONS
#ifdef CLOUDS_FULL
    vec4 there = vec4(texelFetch(dhDepthTex0, px, 0).r);
#else
    vec4 there = textureGather(dhDepthTex0, at);
#endif
    four = min(four, there);
#endif
    limit = 1e9;
    kind = 1.0;
    if (any(greaterThanEqual(four, vec4(1.0)))) return true;                                    // 这一格里有天空
#ifdef MIXED_CLOUDS
    if (!aboveClouds(weatherNow())) return false;
    vec3 world = worldFromView(viewFromScreen(vec3(at, depth)));
#ifdef DISTANT_HORIZONS
    there.x = min(min(there.x, there.y), min(there.z, there.w));
    if (depth >= 1.0) world = worldFromView(viewFromDistant(vec3(at, there.x)));
#endif
    limit = length(world);
    kind = 0.9 * limit / (limit + 150.0);
    return true;
#else
    return false;
#endif
}
