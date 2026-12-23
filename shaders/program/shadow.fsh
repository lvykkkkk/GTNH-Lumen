uniform sampler2D gtexture;
in vec2 uv;
layout(location = 0) out vec4 color;
void main() {
#ifndef SOLID
    if (textureLod(gtexture, uv, 0.0).a < 0.1) discard;
#endif
    color = vec4(1.0);
}
