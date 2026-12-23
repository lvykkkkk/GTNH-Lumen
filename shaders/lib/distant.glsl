// 远景：Distant Horizons 画的远处地形。它有自己的深度图和投影；普通的深度图上，那些地方和天空一样是空的
#ifdef DISTANT_HORIZONS
uniform sampler2D dhDepthTex0, dhDepthTex1;           // 0 包括远处的水面，1 不包括
uniform mat4 dhProjectionInverse, dhProjection;
uniform int dhRenderDistance;
#define SIGHT float(dhRenderDistance)                 // 能看多远，单位是格
vec3 viewFromDistant(vec3 screen) {
    vec3 ndc = screen * 2.0 - 1.0;
    return vec3(dhProjectionInverse[0].x * ndc.x, dhProjectionInverse[1].y * ndc.y, dhProjectionInverse[3].z) / (dhProjectionInverse[2].w * ndc.z + dhProjectionInverse[3].w);
}
/** 近处地形的边缘要淡出多少。远景从里面二十格就开始画，所以边上这一圈看得出那个方向有没有远景：没有的话（还没去过、还没生成），照旧用雾遮住，不然像被刀切了一样。 */
float bareRim(vec3 world, ivec2 px) {
    float rim = smoothstep(far - 18.0, far - 2.0, length(world.xz));
    return rim > 0.0 && texelFetch(dhDepthTex0, px, 0).r >= 1.0 ? rim : 0.0;
}
float distantDepth(sampler2D depth, vec2 at) { float d = textureLod(depth, at, 0.0).r; return d >= 1.0 ? 1e6 : -viewFromDistant(vec3(at, d)).z; }
#else
#define SIGHT far
float bareRim(vec3 world, ivec2 px) { return 0.0; }
#endif
