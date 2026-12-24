// 一块表面最后有多亮。延迟光照和半透明物体用同一套，免得颜色对不上

/** 露天的程度。末地没有天光数值，到处都算露天。 */
float openSky(float sky) {
#ifdef END
    return 1.0;
#else
    return sky;
#endif
}

struct Sun {                    // 这一帧的光源，在顶点着色器里算好
    vec3 dir;                   // 影子的方向（白天是太阳，夜里是月亮）
    vec3 color;
    vec3 sky;                   // 天空照下来的光
    vec3 bounce;                // 地面反弹上来的光
    vec3 lamp;                  // 附近的灯是什么颜色
};

const vec3 TORCH_COLOR = vec3(1.0, 0.60, 0.30);     // 不知道是什么灯的时候，当成火把
vec3 plainLamp() { return max(mix(vec3(1.0), TORCH_COLOR, TORCH_WARMTH), vec3(0.02)); }

/** 方块光：离灯越近越亮。近处颜色淡一些，远处更浓，火把就是近处偏黄、远处偏红。 */
vec3 torchLight(float level, vec3 lamp) {
    level = pow(level, 0.84 / TORCH_REACH);                                 // 夜里离灯远一点的墙也要有暖色
    float x = level * level;
    float near = x * x * x * 2.4 + x * 1.05 * level;                        // 前一项管灯跟前，后一项管远处；夜里的墙要照得暖
    if (FLICKER > 0.0) {                    // 只有偏红的火光会晃，电灯不晃
        float t = frameTimeCounter, wave = sin(t * 11.3) + sin(t * 17.9 + 1.3) * 0.7 + sin(t * 5.7 + 0.4) * 0.9;
        near *= 1.0 + 0.055 * FLICKER * wave * smoothstep(0.2, 0.6, lamp.r - lamp.b);
    }
    return pow(lamp, vec3(mix(1.9, 0.75, level))) * near * 1.35 * TORCH_BRIGHTNESS;
}

vec3 caveLight() { return vec3(0.0150, 0.0165, 0.0215) * CAVE_BRIGHTNESS * MODE_CAVE * (0.5 + 1.2 * screenBrightness); }

/** 从背后透过来的光：逆光看花草树叶时会发亮。 */
float throughLeaf(vec3 viewDir, vec3 lightDir) { return 0.32 + 1.9 * pow4(saturate(dot(viewDir, lightDir))); }

/** 光滑表面的反光。r 是粗糙度。 */
float specular(vec3 n, vec3 v, vec3 l, float r) {
    vec3 h = l - v;
    h /= max(length(h), 1e-4);
    float a = r * r, d = saturate(dot(n, h));
    d = d * d * (a * a - 1.0) + 1.0;
    float k = max(dot(l, h), 0.1);
    return a * a / (12.566 * d * d * k * k * (r + 0.5)) * saturate(dot(n, l)) * 3.1416;
}

/** shadow 是太阳有没有照到，ao 是角落变暗。返回这块表面往外发的光。 */
vec3 lightSurface(vec3 albedo, vec3 n, vec2 lm, int mat, float param, float shadow, float ao, vec3 viewDir, Sun sun) {
    float NoL = dot(n, sun.dir);
    float direct = saturate(NoL), through = 0.0, deep = 0.0;
    if (mat == M_PLANT) {
        direct = 0.55 * saturate(sun.dir.y * 1.4 + 0.12);
        through = throughLeaf(viewDir, sun.dir) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.55;
    } else if (mat == M_LEAF) {
        through = throughLeaf(viewDir, sun.dir) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.5 * (1.0 - direct * 0.6);
        deep = (0.10 + throughLeaf(viewDir, sun.dir)) * LIGHT_THROUGH_LEAVES * saturate(sun.dir.y * 6.0) * 0.95 * param * (1.0 - shadow);          // 树冠里面：阳光穿过外面几层叶子剩下的，越往里越暗
    }
#if defined NETHER
    const float open = 1.0;
#elif defined END
    const float open = 0.9;
#else
    float open = lm.y * lm.y * (0.35 + 0.65 * lm.y);
#endif
    vec3 ambient = mix(sun.bounce, sun.sky, n.y * 0.5 + 0.5) * open;
    float side = mat == M_PLANT || mat == M_LEAF ? 1.0 : 0.80 + 0.20 * n.y * n.y + 0.08 * n.z * n.z - 0.06 * n.x * n.x;       // 四面墙的明暗错开一点，屋里和背阴处才不会一片平
    vec3 light = sun.color * (shadow * direct + (shadow * through + deep) * (mat == M_PLANT || mat == M_LEAF ? albedo * 0.6 + 0.4 : vec3(1.0)));
    light += (ambient + torchLight(lm.x, sun.lamp) + caveLight()) * ao * side;
    vec3 color = albedo * light;
    if (mat == M_GLOW) {                                              // 亮的地方才发光，灯框、炉身这些暗处不跟着亮
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        color += albedo * (0.10 + 7.5 * smoothstep(0.10, 0.85, peak) * peak) * param * GLOW_STRENGTH * 1.5;
    }
    else if (mat == M_LAVA) {                                         // 岩浆：暗处橙红，最亮的地方发黄
        float peak = max(albedo.r, max(albedo.g, albedo.b));
        color = (albedo * (1.5 + 2.6 * peak) + mix(vec3(peak), albedo, 0.85) * smoothstep(0.35, 0.95, peak) * 1.1) * vec3(1.06, 0.80, 0.52) * LAVA_BRIGHTNESS;
    }
    return color;
}
