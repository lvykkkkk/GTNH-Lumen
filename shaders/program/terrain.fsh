#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec3 tint;
flat in vec2 surface;
flat in vec4 sprite;
in vec3 place;
/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 data;
void main() {
#ifdef TAA
    vec4 c = texture(gtexture, uv, -0.6);
#else
    vec4 c = texture(gtexture, uv);
#endif
#ifdef CUTOUT
    if (c.a < 0.1) discard;
#endif
    color = vec4(toLinear(c.rgb * tint), 1.0);
    data = vec4(surface.x, pack2(lm), surface.y, 1.0);
#ifndef CUTOUT
    if (RELIEF > 0.0 && sprite.z > 0.0) {
        // 亮的像素当成高一点，和旁边的比，算出斜面。远了一个屏幕像素里挤着好几个贴图像素，就不做
        vec2 size = vec2(textureSize(gtexture, 0)), dx = dFdx(uv), dy = dFdy(uv);
        float near = saturate(1.6 - 2.2 * max(length(dx * size), length(dy * size)));
        if (near > 0.0) {
            vec2 e = 1.0 / size, room = max(sprite.zw - e * 0.5, vec2(0.0)), at = uv - sprite.xy;
            float h = luma(c.rgb), hx = luma(textureLod(gtexture, sprite.xy + clamp(at + vec2(e.x, 0.0), -room, room), 0.0).rgb), hy = luma(textureLod(gtexture, sprite.xy + clamp(at + vec2(0.0, e.y), -room, room), 0.0).rgb);
            vec3 n = octDecode(unpack2(surface.x)), px = dFdx(place), py = dFdy(place), a = cross(py, n), b = cross(n, px);
            vec3 t = a * dx.x + b * dy.x, s = a * dx.y + b * dy.y;
            float k = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-12));
            n = normalize(n + (t * (h - hx) + s * (h - hy)) * k * RELIEF * 1.7 * near);
            uint z = uint(surface.y * 65535.0 + 0.5);
            data.x = pack2(octEncode(n));
            data.z = surfaceTag(data.x, int(z & 15u), float(z >> 4 & 31u) / 31.0);
        }
    }
#endif
}
