// 朝上的面四个角各有多少灯光、天光（后两个数是多高、第几帧记的，只有 terrain.vsh 自己用）。terrain.vsh 每帧记（只在有雪的时候），算积雪的地方读。
// 雪盖到哪，要看灯光和天光。照着屏幕上每个像素自己的亮度算，同一小格里也深浅不一，隔壁那格更对不上，雪边就碎成一片片小渣；从这里读，同一小格处处一样，旁边的小格也查得到
#ifndef TOPLIGHT_READY
#define TOPLIGHT_READY
/** 灯旁边、屋檐下积不住雪：这么亮的地方留得下几成。lm 是灯光、天光。 */
float keeps(vec2 lm) { return smoothstep(0.945, 0.985, lm.y) * (1.0 - smoothstep(0.56, 0.80, lm.x)); }
const ivec3 TOPS = ivec3(256, 64, 256);                 // 人周围 128 格见方。一格方块横竖各占两个像素，一个角一个；跟着世界坐标走（取余数），人走动时不用搬
/** 这个角记在哪。p 是方块中心，以人为原点；to 是从这个角往方块中心去的方向。 */
ivec3 topCorner(vec3 p, vec3 to) { ivec3 b = ivec3(floor(p + cameraPosition)); return ivec3((b.x & 127) * 2 + (to.x < 0.0 ? 1 : 0), b.y & 63, (b.z & 127) * 2 + (to.z < 0.0 ? 1 : 0)); }
#ifdef TOPS_READ
uniform sampler3D top_at;
/** 一小格正中间的灯光（x）、天光（y）。cell 见 snowCell，storey 是方块在第几层。 */
vec2 topLight(ivec2 cell, int storey) {
    vec2 at = vec2((cell >> 4 & 127) * 2) + 0.5 + (vec2(cell & 15) + 0.5) / 16.0;
    return textureLod(top_at, vec3(at.x, float(storey & 63) + 0.5, at.y) / vec3(TOPS), 0.0).rg;
}
#endif
#endif
