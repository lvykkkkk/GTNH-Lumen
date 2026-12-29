// 写实云的立体图第二步：每一格朝太阳、朝头顶各隔着多厚的云。照着第一步（heaps.csh）刚更新好的图算
#include "/lib/common.glsl"
#ifndef MIXED_CLOUDS
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#define FIELD_MAKER
#include "/lib/atmosphere.glsl"
#include "/lib/clouds.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
const ivec3 workGroups = ivec3(8, 8, 2);                   // 一根柱子分成两段，同时算
layout(rg16f) writeonly uniform image3D dusk_img;
layout(r32ui) uniform uimage2D notes_img;
uniform vec3 shadowLightPosition;
#define HEAP_IMG dusk_img
#define HEAP_SEAT 1
#include "/lib/heapput.glsl"
/** 从 at 往一个方向走，一共要穿过多厚的云。edge 是图的边在哪，走出去就不算了：再走就绕回对面去了。 */
float through(vec3 at, vec3 way, int steps, float grow, float step_, vec4 edge) {
    float sum = 0.0, far_ = 0.0, s = 90.0 * PUFF;
    for (int i = 0; i < steps; i++) {
        vec3 p = at + way * (far_ + 0.5 * s);
        if (p.y > step_ * 29.5 || any(lessThan(p.xz, edge.xy)) || any(greaterThan(p.xz, edge.zw))) break;
        sum += part(textureLod(cloud_at, heapSpot(p.xz, p.y, step_), 0.0).r, s) * s;
        far_ += s; s *= grow;
    }
    return sum;
}
/** 从人这里朝太阳（月亮）看过去，有没有云挡着，1 是没有，记下来给光柱用。照太阳真正的方向走：它低的时候，这张图是按高一些的太阳算的（见 LEAST_SUN），走的是另一条路，太阳明明露着也说挡住了。 */
void watchSun(vec3 light, float drop, float step_) {
    const float ROUND = 840000.0;                              // 和 cloudMarch 一样，远处的云往下弯
    float y = cameraPosition.y + drop - CLOUD_LOW, rise = max(light.y, 0.03), t = y < 0.0 ? -2.0 * y / (rise + sqrt(rise * rise - 4.0 * y / ROUND)) : 0.0, thick = 0.0;
    vec2 at = cameraPosition.xz + carried();
    for (int i = 0; i < 48; i++) {
        float h = y + rise * t + t * t / ROUND;
        if (t > HEAP_FAR || h > step_ * 29.5 || thick > 600.0 * PUFF) break;
        float d = textureLod(cloud_at, heapSpot(at + light.xz * t, h, step_), 0.0).r, go = clamp(abs(d) * 0.9, 50.0 * PUFF + t * 0.015, 900.0 * PUFF);
        thick += go * smoothstep(-60.0 * PUFF, 60.0 * PUFF, d) * (1.0 - t / HEAP_FAR);              // 远处的云融进天空了，挡不住多少
        t += go;
    }
    float now = exp(-thick / (90.0 * PUFF)), was = uintBitsToFloat(imageLoad(notes_img, ivec2(SUN_NOTE, 0)).r);
    imageStore(notes_img, ivec2(SUN_NOTE, 0), uvec4(floatBitsToUint(was >= 0.0 && was <= 1.0 ? mix(now, was, exp2(-6.0 * frameTime)) : now)));
}

void main() {
    Weather w = weatherNow();
    vec3 light = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition), toSun = shadeWay(light);
    if (gl_GlobalInvocationID == uvec3(0)) {
        watchSun(light, w.drop, heapStep(w));
        if (stalled()) imageStore(notes_img, ivec2(STALL_NOTE, 0), uvec4(frameCounter));
    }
    ivec2 mid = heapMid();
    vec4 edge = vec4(vec2(mid - 126), vec2(mid + 126)) * HEAP_CELL;
    float step_ = heapStep(w);
    int part_ = int(gl_GlobalInvocationID.z);
    for (int k = 0; k < 16; k++) {
        ivec2 i, cell;
        if (!heapDue(k, part_, mid, w, i, cell)) continue;
        for (int y = part_ * 16; y < part_ * 16 + 16; y++) {
            vec3 p = vec3((float(cell.x) + 0.5) * HEAP_CELL, (float(y) - 1.0) * step_, (float(cell.y) + 0.5) * HEAP_CELL);
            put(i, y, vec4(through(p, toSun, 9, 1.42, step_, edge), through(p, vec3(0.0, 1.0, 0.0), 6, 1.6, step_, edge), 0.0, 0.0));
        }
    }
}
#endif
