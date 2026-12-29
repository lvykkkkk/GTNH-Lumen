// 光在格子里传开。这一帧看得见的地方，灯和墙刚由地形的顶点着色器记下来。
// 每帧只算一半的格子，像棋盘那样两帧轮完。直接在原图上改：谁先谁后都会收敛到同一个结果
#include "/lib/common.glsl"
#ifndef COLORED_LIGHT
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
void main() { }
#else
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
#if LAMP_RANGE == 1
const ivec3 workGroups = ivec3(32, 16, 32);
#else
const ivec3 workGroups = ivec3(16, 8, 16);
#endif
layout(r32ui) uniform uimage3D voxel_img;
layout(r11f_g11f_b10f) uniform image3D glow_img;
layout(r32ui) uniform uimage2D notes_img;
uniform vec3 previousCameraPosition;
uniform sampler2D depthtex0;

vec3 before(ivec3 c) { return imageLoad(glow_img, c & (VOX - 1)).rgb; }

void main() {
    if (gl_GlobalInvocationID == uvec3(0)) for (int i = 0; i < 8; i += 4) imageStore(notes_img, ivec2(((frameCounter + 1) & 3) + GLASS_NOTES + i, 0), uvec4(0u));      // 下一帧要写的那两格先清掉
    uvec3 g = gl_WorkGroupID;
    if (((g.x + g.y + g.z + uint(frameCounter)) & 1u) == 0u && floor(cameraPosition) == floor(previousCameraPosition)) return;       // 人刚走过一格的话全算，新进来的格子要清掉旧数据
    ivec3 c = ivec3(gl_GlobalInvocationID), low = ivec3(floor(cameraPosition)) - VOX / 2;
    ivec3 block = low + ((c - low) & (VOX - 1)), was = block - (ivec3(floor(previousCameraPosition)) - VOX / 2);
    bool fresh = any(lessThan(was, ivec3(0))) || any(greaterThanEqual(was, VOX));        // 人走动后新进来的格子，里面是别处的旧数据
    uint v = imageLoad(voxel_img, c).r, age = (voxelStamp() - (v >> 24)) & 255u;
    if (v != 0u && age > 0u) {                              // 这一帧没人记这一格
        if (fresh) { v = 0u; imageStore(voxel_img, c, uvec4(0u)); }
        else if (age > 20u) {
            // 好一阵没人记了。明明看得到那个地方却没有方块，说明已经拆了；看不到（背后、墙后）只是没画，留着
            vec3 view = (gbufferModelView * vec4(vec3(block) + 0.5 - cameraPosition, 1.0)).xyz, s = screenFromView(view);
            float past = (v & 1u) != 0u ? 0.35 : 1.8;                                                      // 实心方块挡得住视线，看到它中心后面一点点就说明没了；火把、玻璃这些挡不住，要多看远一些
            if (isSnow(v)) past = -0.9;                                                                    // 薄雪下面就是地面，等不到看见它后面；它自己每帧都会记，看得见却好一阵没记，就是没了
            bool gone = view.z < -1.5 && all(lessThan(abs(s.xy - 0.5), vec2(0.48))) && -view.z + past < -viewFromScreen(vec3(s.xy, textureLod(depthtex0, s.xy, 0.0).r)).z;
            v = gone ? 0u : (v & 0x00FFFFFFu) | voxelStamp() << 24;
            imageStore(voxel_img, c, uvec4(v));
        }
    }
    if (isSnow(v)) imageAtomicMax(notes_img, ivec2((frameCounter & 3) + SNOW_NOTES, 0), 1u);                      // 附近有原版的薄雪
    if (isGlass(v)) imageAtomicMax(notes_img, ivec2((frameCounter & 3) + GLASS_NOTES, 0), uint(block.y + 4096));         // 告诉后面：附近有染色玻璃，最高的在多高
    vec3 light = vec3(0.0);
    if ((v & 1u) == 0u && !fresh) {
        light = before(c + ivec3(1, 0, 0)) + before(c - ivec3(1, 0, 0)) + before(c + ivec3(0, 1, 0)) + before(c - ivec3(0, 1, 0)) + before(c + ivec3(0, 0, 1)) + before(c - ivec3(0, 0, 1));
        light *= 0.98 / 6.0;
    }
    if ((v & 2u) != 0u) light = max(light, voxelColor(v) * sqr(float(v >> 2 & 15u) / 15.0) * 48.0);
    imageStore(glow_img, c, vec4(light, 1.0));
}
#endif
