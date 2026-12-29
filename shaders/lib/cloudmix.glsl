// 人在云上面时，云的那张半分辨率图里有两种格子：盖在天上的，和盖在地面上的（只算到地面为止）。合成时各取各的，不然山的轮廓外面会有一圈白边
#ifndef FRAG_AT
#define FRAG_AT gl_FragCoord.xy               // 计算着色器里没有这个，由那边自己定
#endif
#include "/lib/blocks.glsl"
vec4 cloudAt(sampler2D clouds, sampler2D halves, sampler2D kinds, bool sky, float z) {
#ifdef FRESH_CLOUDS
    return blocksAt(ivec2(FRAG_AT));
#elif defined CLOUDS_FULL
    return texelFetch(clouds, ivec2(FRAG_AT), 0);
#else
    vec2 p = FRAG_AT * 0.5 - 0.5, f = fract(p);
    ivec2 from = ivec2(floor(p)), last = textureSize(clouds, 0) - 1;
    vec4 sum = vec4(0.0);
    float all_ = 0.0;
    for (int i = 0; i < 4; i++) {
        ivec2 o = ivec2(i & 1, i >> 1), q = clamp(from + o, ivec2(0), last);
        if ((texelFetch(kinds, q, 0).a > 0.95) != sky) continue;
        float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y) + 1e-3;
        if (!sky) w *= exp(-abs(texelFetch(halves, q, 0).z - z) / (z * 0.10 + 1.0)) + 1e-4;
        sum += texelFetch(clouds, q, 0) * w;
        all_ += w;
    }
    return all_ > 0.0 ? sum / all_ : vec4(0.0, 0.0, 0.0, 1.0);
#endif
}
