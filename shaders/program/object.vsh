// 生物、掉落物、箱子之类单独画的机器、手里的东西
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#include "/lib/env.glsl"
uniform sampler2D colortex4, colortex6;
uniform int currentRenderedItemId;
invariant gl_Position;
out vec2 uv, lm;
out vec4 tint;
out vec3 world, normal;
flat out float after;
flat out vec3 sunDir, lightDir, lightColor, skyLight, bounce;
flat out float outside;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667);
    tint = gl_Color;
    normal = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    world = (gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
#ifdef ALWAYS_AFTER
    after = 1.0;
#else
    after = abs(texelFetch(colortex4, ivec2(0), 0).w - float(frameCounter & 1023)) < 0.5 ? 1.0 : 0.0;
#endif
    sunDir = lightDir = lightColor = skyLight = bounce = vec3(0.0);
    outside = 1.0;
    if (after > 0.5) {                          // 之前画的不用自己算光，省下这些
        vec3 sunShine, moonShine;
        frameLight(colortex6, sunDir, lightDir, lightColor, skyLight, bounce, sunShine, moonShine);
#if !defined NETHER && !defined END
        outside = saturate(float(eyeBrightnessSmooth.y) / 240.0);
#endif
    }
    // 附魔光效、星空特效会在原位置再画一遍，而且要求深度一模一样，所以算法必须和它们相同（ftransform）；
    // 星空特效是模组自己的着色器，不会跟着抖，这些物品就都不抖（item.properties 里的 20001）
    gl_Position = ftransform();
    if (currentRenderedItemId != 20001) gl_Position.xy += jitter() * gl_Position.w;
}
