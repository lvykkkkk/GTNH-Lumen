#include "/lib/common.glsl"
#include "/lib/wave.glsl"
attribute vec4 mc_Entity;
attribute vec2 mc_midTexCoord;
attribute vec4 at_midBlock;
uniform mat4 shadowModelView, shadowModelViewInverse;
const float SHADOW_NEAR = 0.88;
out vec2 uv;
#if defined THINGS && defined CREATURE_SHADOWS && !defined OWN_SHADOW
#define HIDE_SELF
out vec3 self;                          // 离玩家的脚多远
#endif
void main() {
#if SNOW_LAYER == 1 && defined COLORED_LIGHT
    if (int(mc_Entity.x + 0.5) == 10036) { uv = vec2(0.0); gl_Position = vec4(-10.0, -10.0, -10.0, 1.0); return; }          // 薄雪在画面里压到贴地了，影子也不要，不然它自己全黑
#endif
#ifndef PLANT_SHADOWS
    int kind = int(mc_Entity.x + 0.5);
    if (kind >= 10001 && kind <= 10003 || kind == 10006 || kind == 10007) { uv = vec2(0.0); gl_Position = vec4(-10.0, -10.0, -10.0, 1.0); return; }
#endif
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
#ifdef HIDE_SELF
    self = (shadowModelViewInverse * view).xyz + vec3(0.0, 1.62, 0.0) + (firstPersonCamera ? vec3(0.0) : gbufferModelViewInverse[2].xyz * length(relativeEyePosition));
#endif
    vec2 trunk;
    bool shy;
    int id = blockId(mc_Entity.x, trunk, shy);
    if (id >= 10001 && id <= 10005 || id == 10007) {                   // 风里摆、给人让路，都要和画面里挪得一样
        vec3 world = (shadowModelViewInverse * view).xyz;
        float sky = saturate(((gl_TextureMatrix[1] * gl_MultiTexCoord1).y - 0.03125) * 1.0667);
        view.xyz += mat3(shadowModelView) * sway(id, world + cameraPosition, at_midBlock.xyz / 64.0, uv.y < mc_midTexCoord.y, sky, gl_Color.rgb);
    }
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy /= length(gl_Position.xy) * SHADOW_NEAR + (1.0 - SHADOW_NEAR);
    gl_Position.z *= 0.2;
}
