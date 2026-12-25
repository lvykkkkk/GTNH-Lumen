#ifdef THINGS
#include "/lib/settings.glsl"
#endif
uniform sampler2D gtexture;
in vec2 uv;
#if defined THINGS && defined CREATURE_SHADOWS && !defined OWN_SHADOW
#define HIDE_SELF                       // 生物有影子、自己没有。加载器把玩家和生物一起画，分不开，只好按位置认出自己
in vec3 self;
#endif
layout(location = 0) out vec4 color;
void main() {
#ifdef HIDE_SELF
    if (max(abs(self.x), abs(self.z)) < 0.9 && self.y > -0.1 && self.y < 2.5) discard;
#endif
#ifndef SOLID
    if (textureLod(gtexture, uv, 0.0).a < 0.1) discard;
#endif
    color = vec4(1.0);
}
