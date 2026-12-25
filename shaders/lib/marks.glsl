// 标出会刷怪的地面：怪物站得住、灯光又不够亮的方块顶面，画上斜纹。1.7.10 里方块光 7 级以下就会刷
#if SPAWN_MARKS > 0
#define MARKED
#endif

#ifdef MARKED
uniform int heldBlockLightValue, heldBlockLightValue2;

/** 现在要不要画。 */
bool marking() {
#if SPAWN_MARKS == 1
    return max(heldBlockLightValue, heldBlockLightValue2) > 4;             // 手里拿着灯才画
#else
    return true;
#endif
}

/** 这块地面要画什么：rgb 是颜色，a 是有多浓。place 以人为原点，lm 是方块光和天光；px、py、lx、ly 是这两样往右、往下挪一个屏幕像素变多少。
    亮度在一格里是慢慢变的，直接拿来比的话，记号会从格子中间断开；所以先推出这一格正中间有多亮，一格只有一个结果。 */
vec4 spawnMark(vec3 place, vec2 lm, vec3 px, vec3 py, vec2 lx, vec2 ly) {
    float dist = length(place), det = px.x * py.z - px.z * py.x;
    if (dist > SPAWN_RANGE || abs(det) < 1e-9) return vec4(0.0);
    vec2 p = fract(place.xz + (cameraPosition.xz - floor(cameraPosition.xz))), to = 0.5 - p;
    vec2 level = (lm + (lx * (to.x * py.z - to.y * py.x) + ly * (px.x * to.y - px.z * to.x)) / det) * 15.0;
    if (level.x > 7.6) return vec4(0.0);
    ivec2 c = ivec2(p * 16.0), e = min(c, 15 - c);
    int ring = min(e.x, e.y);
    float much = ring == 1 && max(e.x, e.y) < 5 ? 0.80 : ring > 2 && (c.x + c.y) % 8 == 7 ? 0.75 : 0.05;               // 四个角各画一个直角，中间是斜纹，其余的只染上一点点
    much = mix(much, 0.24, smoothstep(0.5, 1.2, max(length(px), length(py)) * 16.0));                        // 远处一小格不到一个屏幕像素，斜纹会闪，换成均匀的一层
    return vec4(level.y > 7.6 ? vec3(1.00, 0.66, 0.02) : vec3(0.95, 0.05, 0.03), much * smoothstep(1.0, 0.75, dist / SPAWN_RANGE));              // 照得到天的只有夜里刷，标黄；白天也刷的标红
}
#endif
