// 所有可以在游戏里调的选项。要加、要改默认值，去 tools/options.py，再跑 tools/build.py
// <<< 选项由 tools/options.py 生成，别直接改这里
// ---------- 画面色彩 ----------
#define LOOK 0                          // [0 1 2 3 4 5 6 7 8 9] 画面风格
#define TONE_CURVE 0                    // [0 1 2 3] 明暗曲线
#define EXPOSURE 1.0                    // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0] 画面亮度
#define CONTRAST 1.0                    // [0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5] 对比度
#define SATURATION 1.0                  // [0.0 0.4 0.6 0.8 0.9 1.0 1.1 1.2 1.35 1.5 2.0] 颜色鲜艳度
#define VIBRANCE 0.0                    // [-0.6 -0.3 0.0 0.25 0.5 0.75 1.0 1.5] 自然饱和度
#define TEMPERATURE 0.0                 // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 冷暖
#define TINT 0.0                        // [-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0] 偏绿 / 偏紫
#define SHADOW_LIFT 0.0                 // [-1.0 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 暗部
#define HIGHLIGHT_SOFT 0.0              // [0.0 0.25 0.5 0.75 1.0] 压低亮部
#define MIDTONE 1.0                     // [0.7 0.8 0.9 1.0 1.1 1.2 1.35] 中间亮度
#define EYE_ADAPT 1.0                   // [0.0 0.5 1.0 1.5 2.0] 眼睛适应
#define VIGNETTE 0.5                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 四角变暗
#define GRAIN 0.0                       // [0.0 0.25 0.5 1.0 1.5 2.0] 胶片颗粒
#define BLACK_BARS 0                    // [0 1 2 3] 电影黑边
#define EDGE_LINES 0                    // [0 1 2] 描边
#define SHARPEN 0.5                     // [0.0 0.25 0.5 0.75 1.0 1.5] 锐化
#define TAA                             // 抗锯齿

// ---------- 镜头效果 ----------
#define BLOOM                           // 泛光
#define BLOOM_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 泛光强度
#define BLOOM_SPREAD 1.0                // [0.5 0.75 1.0 1.5 2.0] 泛光大小
#define SUN_STAR 0.0                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 太阳星芒
#define LENS_FLARE 0.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 镜头光斑
#define DOF_MODE 0                      // [0 1 2] 景深
#define DOF_STRENGTH 1.0                // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 虚化程度
#define DOF_DISTANCE 48.0               // [16.0 24.0 32.0 48.0 64.0 96.0 128.0] 从多远开始虚
#define MOTION_BLUR 0                   // [0 1 2 3 4] 动态模糊
#define CHROMA 0.0                      // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 边缘色散
#define RAIN_LENS 0.0                   // [0.0 0.25 0.5 0.75 1.0 1.5] 镜头水珠
#define UNDERWATER_WOBBLE 0.5           // [0.0 0.25 0.5 1.0 1.5 2.0] 水下画面晃动

// ---------- 光线和灯 ----------
#define SUN_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 阳光亮度
#define SUN_WARMTH 0.0                  // [-1.0 -0.5 0.0 0.5 1.0 1.5] 阳光冷暖
#define SHADE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0] 阴影里有多亮
#define SUN_TILT -32.0                  // [-60.0 -45.0 -32.0 -20.0 -10.0 0.0 10.0 20.0 32.0 45.0 60.0] 太阳倾斜角度
#define NIGHT_BRIGHTNESS 1.0            // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 夜晚亮度
#define MOON_COLOR 0                    // [0 1 2 3 4] 月光颜色
#define CAVE_BRIGHTNESS 1.0             // [0.0 0.25 0.5 1.0 1.5 2.0 3.0 5.0] 洞里最低亮度
#define TORCH_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 灯光亮度
#define TORCH_REACH 1.0                 // [0.6 0.8 1.0 1.25 1.5 2.0] 灯光照多远
#define TORCH_WARMTH 1.0                // [0.0 0.5 0.75 1.0 1.25] 火把颜色
#define FLICKER 0.0                     // [0.0 0.5 1.0 1.5 2.0] 火光摇曳
#define HAND_LIGHT 1.0                  // [0.0 0.5 0.75 1.0 1.25 1.5] 手持光源
#define COLORED_LIGHT                   // 彩色灯光
#define LAMP_RANGE 0                    // [0 1] 彩色灯光范围
#define LAMP_SATURATION 1.0             // [0.25 0.5 0.75 1.0 1.25 1.5] 彩灯浓度
#define GLASS_LIGHT                     // 染色玻璃透光
#define GLASS_TINT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5] 玻璃染色浓度
#define GLOW_STRENGTH 1.0               // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 发光方块的亮度

// ---------- 影子 ----------
#define SHADOWS                         // 太阳和月亮的影子
#define CONTACT_SHADOWS                 // 近处的细小影子
const int shadowMapResolution = 2048;   // [1024 1536 2048 3072 4096 6144 8192] 影子清晰度
const float shadowDistance = 112.0;     // [64.0 80.0 96.0 112.0 128.0 160.0 192.0 256.0 320.0] 影子距离
#define SHADOW_SAMPLES 4                // [2 3 4 6 8 12 16] 影子边缘取样次数
#define SHADOW_SOFTNESS 1.0             // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 影子柔和度
//#define CREATURE_SHADOWS              // 生物的影子
//#define MACHINE_SHADOWS               // 特殊机器的影子
#define PLANT_SHADOWS                   // 花草的影子
#define CLOUD_SHADOWS                   // 云的影子
#define CLOUD_SHADOW_DARK 1.0           // [0.25 0.5 0.75 1.0 1.3] 云影深浅
#define AO_SAMPLES 5                    // [0 4 5 6 8 12 16 24] 角落阴影取样次数
#define AO_STRENGTH 1.0                 // [0.5 0.75 1.0 1.25 1.5 2.0 3.0] 角落阴影强度
#define AO_RADIUS 1.0                   // [0.5 0.75 1.0 1.5 2.0] 角落阴影范围
//#define FINE_EFFECTS                  // 特效按全分辨率算

// ---------- 天空 ----------
#define SKY_DEPTH 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 天空蓝的深浅
#define SUNSET 1.0                      // [0.0 0.5 1.0 1.5 2.0 3.0] 晚霞浓度
#define SUN_SIZE 1.0                    // [0.5 0.75 1.0 1.5 2.0 3.0] 太阳大小
#define SUN_HALO 1.0                    // [0.0 0.5 1.0 2.0 3.0] 太阳光晕
#define MOON_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0 4.0] 月亮大小
#define STARS 1.0                       // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度
#define STAR_COUNT 1.0                  // [0.5 1.0 1.5 2.0 3.0] 星星数量
#define MILKY_WAY 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0 4.0] 银河亮度
#define SHOOTING_STARS 1                // [0 1 2 4] 流星
#define AURORA 1                        // [0 1 2] 极光
#define AURORA_COLOR 0                  // [0 1 2 3] 极光颜色
#define AURORA_BRIGHTNESS 1.0           // [0.5 0.75 1.0 1.5 2.0 3.0] 极光亮度
#define RAINBOW 1                       // [0 1 2] 彩虹

// ---------- 云 ----------
#define CLOUD_TYPE 0                    // [0 1 2 3 4 5 6 7] 云的种类
#define CLOUDS                          // 立体云
#define CLOUD_COVER 1.0                 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.7 2.0 2.5] 云量
#define CLOUD_SIZE 1.0                  // [0.5 0.75 1.0 1.4 2.0 3.0] 云朵大小
#define CLOUD_HEIGHT 190.0              // [130.0 160.0 190.0 230.0 280.0 350.0 450.0] 云有多高
#define CLOUD_THICKNESS 140.0           // [60.0 100.0 140.0 200.0 280.0] 云有多厚
#define CLOUD_DENSITY 1.0               // [0.3 0.5 0.75 1.0 1.5 2.0] 云的浓密程度
#define CLOUD_DETAIL 1.0                // [0.0 0.5 0.75 1.0 1.3 1.6 2.0] 云边细节
#define CLOUD_BRIGHTNESS 1.0            // [0.5 0.75 1.0 1.25 1.5] 云的亮度
#define CLOUD_SHADE 1.0                 // [0.25 0.5 1.0 1.5 2.0 3.0] 云的明暗对比
#define CLOUD_SPEED 1.0                 // [0.0 0.5 1.0 2.0 4.0 8.0 16.0] 风速
#define CLOUD_CHANGE 1.0                // [0.0 0.5 1.0 2.0 4.0 8.0] 云形变化
#define HIGH_CLOUDS 1.0                 // [0.0 0.5 1.0 1.5 2.0] 高空薄云
#define CLOUD_STEPS 12                  // [6 8 10 12 16 20 28 40 56] 云的精细度

// ---------- 雾和光柱 ----------
#define FOG_AMOUNT 1.0                  // [0.0 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 空气感
#define EDGE_FOG 0.8                    // [0.4 0.55 0.7 0.8 0.9 1.0] 视野尽头的雾
#define GROUND_FOG 0.0                  // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 低处的薄雾
#define GROUND_FOG_WHEN 0               // [0 1 2 3] 薄雾什么时候有
#define GROUND_FOG_TOP 72.0             // [56.0 64.0 72.0 80.0 96.0 128.0] 薄雾到多高
#define RAIN_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0] 雨天的雾
#define CAVE_FOG 0.0                    // [0.0 0.5 1.0 2.0 3.0] 洞里的黑雾
#define LIGHT_SHAFTS                    // 光柱
#define SHAFT_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 光柱强度
#define SHAFT_STEPS 5                   // [4 5 6 8 12 16 24 32] 光柱精细度

// ---------- 水 ----------
#define WATER_COLOR 0                   // [0 1 2 3 4 5] 水的颜色
#define WATER_CLARITY 1.0               // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 水的清澈度
#define UNDERWATER_CLARITY 1.0          // [0.25 0.5 0.75 1.0 1.5 2.0 4.0] 水下能见度
#define WATER_WAVES 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 水波高度
#define WAVE_SPEED 1.0                  // [0.0 0.5 1.0 1.5 2.0] 水波速度
#define WAVE_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0] 水波大小
#define WATER_REFLECTIONS               // 水面倒影
#define REFLECTION_STRENGTH 1.0         // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 倒影强度
#define REFLECTION_STEPS 10             // [6 8 10 14 20 28 40 56] 倒影精细度
#define REFRACTION 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 水底扭曲
#define CAUSTICS                        // 水底光纹
#define CAUSTICS_STRENGTH 1.0           // [0.25 0.5 1.0 1.5 2.0 3.0] 光纹强度
#define SUN_GLITTER 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 水面波光
#define FOAM 1.0                        // [0.0 0.5 1.0 1.5 2.0] 岸边水沫

// ---------- 花草树叶 ----------
#define WAVING_PLANTS                   // 花草随风摆
#define WAVING_LEAVES                   // 树叶随风摆
#define WAVE_AMOUNT 1.0                 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0] 风力
#define SWAY_SPEED 1.0                  // [0.25 0.5 0.75 1.0 1.5 2.0] 摆动快慢
#define STORM_WIND 1.0                  // [0.0 0.5 1.0 2.0 3.0] 雨天的风
#define LIGHT_THROUGH_LEAVES 1.0        // [0.0 0.5 1.0 1.5 2.0 3.0] 树叶透光
#define ROOT_SHADE 1.0                  // [0.0 0.5 1.0 1.4] 根部变暗

// ---------- 方块质感 ----------
#define RELIEF 0.6                      // [0.0 0.3 0.45 0.6 0.8 1.0 1.5 2.0] 贴图凹凸
#define CARVE 1.0                       // [0.0 0.5 1.0 1.5 2.0] 立体贴图
#define CARVE_RANGE 32.0                // [16.0 24.0 32.0 48.0 64.0 96.0 128.0 192.0] 立体贴图的距离
//#define PBR_PACK                      // 使用 PBR 材质包
#define METAL_SHINE                     // 金属光泽
#define METAL_STRENGTH 1.0              // [0.25 0.5 1.0 1.5 2.0 3.0] 金属光泽强度
//#define GLOSSY_REFLECTIONS            // 光滑方块的倒影
#define WET_SURFACES 1.0                // [0.0 0.5 1.0 1.5 2.0] 雨天湿地面
#define PUDDLES 1.0                     // [0.0 0.5 1.0 1.5 2.0] 积水
//#define GLOWING_ORES                  // 矿石发光
#define ORE_GLOW 1.0                    // [0.5 1.0 2.0 3.0 5.0] 矿石多亮
#define LAVA_BRIGHTNESS 1.0             // [0.5 0.75 1.0 1.25 1.5 2.0] 岩浆亮度

// ---------- 各个维度 ----------

// ---------- 下界 ----------
#define NETHER_LOOK -1                  // [-1 0 1 2 3 4 5 6 7 8 9] 画面风格
#define NETHER_BRIGHTNESS 1.0           // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define NETHER_FOG 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 雾
#define NETHER_RED 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 红光

// ---------- 末地 ----------
#define END_LOOK -1                     // [-1 0 1 2 3 4 5 6 7 8 9] 画面风格
#define END_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define END_FOG 1.0                     // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾
#define END_NEBULA 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 星云

// ---------- 暮色森林 ----------
#define TWILIGHT_LOOK -1                // [-1 0 1 2 3 4 5 6 7 8 9] 画面风格
#define TWILIGHT_BRIGHTNESS 1.0         // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define TWILIGHT_FOG 1.0                // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾

// ---------- 星球和太空 ----------
#define SPACE_LOOK -1                   // [-1 0 1 2 3 4 5 6 7 8 9] 画面风格
#define SPACE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define SPACE_SHADE 1.0                 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 背光面有多亮
#define SPACE_FAR_SUN 1.0               // [0.0 0.25 0.5 0.75 1.0] 离太阳远就暗
#define SPACE_FOG 1.0                   // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾
#define SPACE_THICK_FOG 1.0             // [0.0 0.25 0.5 0.75 1.0] 模组设定的浓雾
#define SPACE_STARS 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度

// ---------- 其他 ----------
#define OUTLINE_COLOR 0                 // [0 1 2 3 4] 选中方块的线框
#define DEBUG_VIEW 0                    // [0 1 2 3 4] 开发者视图

// 开关类选项要在哪里用 #ifdef 提到过，加载器才认
#ifdef TAA
#endif
#ifdef BLOOM
#endif
#ifdef COLORED_LIGHT
#endif
#ifdef GLASS_LIGHT
#endif
#ifdef SHADOWS
#endif
#ifdef CONTACT_SHADOWS
#endif
#ifdef CREATURE_SHADOWS
#endif
#ifdef MACHINE_SHADOWS
#endif
#ifdef PLANT_SHADOWS
#endif
#ifdef CLOUD_SHADOWS
#endif
#ifdef FINE_EFFECTS
#endif
#ifdef CLOUDS
#endif
#ifdef LIGHT_SHAFTS
#endif
#ifdef WATER_REFLECTIONS
#endif
#ifdef CAUSTICS
#endif
#ifdef WAVING_PLANTS
#endif
#ifdef WAVING_LEAVES
#endif
#ifdef PBR_PACK
#endif
#ifdef METAL_SHINE
#endif
#ifdef GLOSSY_REFLECTIONS
#endif
#ifdef GLOWING_ORES
#endif
// >>> 选项结束
const float DUSK = SUNSET < 1.0 ? SUNSET * 1.7 : 0.8 + SUNSET * 0.9;          // 菜单里的 100% 就已经比较浓

#if defined NETHER || defined END || defined OTHER
#undef CLOUDS               // 云和极光只有主世界有。要先关掉，再看下面几样要不要开
#undef CLOUD_SHADOWS
#elif defined CLOUDS || AURORA > 0
#define SKY_LAYER           // 有云或极光，天空要叠一层
#endif
#if defined LIGHT_SHAFTS && defined SHADOWS && defined CLOUDS
#define CLOUD_BEAMS              // 天空里的光柱和云一起算，也管云缝里漏下来的光
#endif

// ---------- 各个维度自己的 ----------
#if defined NETHER && NETHER_LOOK >= 0
#define STYLE NETHER_LOOK
#elif defined END && END_LOOK >= 0
#define STYLE END_LOOK
#elif defined TWILIGHT && TWILIGHT_LOOK >= 0
#define STYLE TWILIGHT_LOOK
#elif defined OTHER && !defined TWILIGHT && SPACE_LOOK >= 0
#define STYLE SPACE_LOOK
#else
#define STYLE LOOK
#endif
#if defined END
#define WORLD_HAZE pow(END_FOG, 2.7)
#elif defined TWILIGHT
#define WORLD_HAZE pow(TWILIGHT_FOG, 2.7)
#elif defined OTHER
#define WORLD_HAZE pow(SPACE_FOG, 2.7)
#else
#define WORLD_HAZE 1.0
#endif

// ---------- 画面风格 ----------
// 每种风格是一组数：对比、鲜艳、亮度、暗部提亮、雾、泛光、阳光偏暖、天空变深、亮部颜色、暗部颜色
#if STYLE == 1                      // 胶片：对比强、颜色淡一点，亮部偏暖、暗部偏青
const float LOOK_CONTRAST = 1.20, LOOK_SATURATION = 0.76, LOOK_EXPOSURE = 1.02, LOOK_LIFT = 0.12, LOOK_FOG = 1.0, LOOK_BLOOM = 1.25, LOOK_SUN = 0.25, LOOK_SKY = 1.15;
const vec3 LOOK_LIGHT = vec3(1.060, 1.000, 0.890), LOOK_DARK = vec3(0.860, 1.010, 1.110);
#elif STYLE == 2                     // 鲜艳
const float LOOK_CONTRAST = 1.08, LOOK_SATURATION = 1.34, LOOK_EXPOSURE = 1.06, LOOK_LIFT = 0.0, LOOK_FOG = 0.7, LOOK_BLOOM = 1.1, LOOK_SUN = 0.10, LOOK_SKY = 1.45;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#elif STYLE == 3                     // 清新：亮、淡、通透
const float LOOK_CONTRAST = 0.90, LOOK_SATURATION = 1.08, LOOK_EXPOSURE = 1.16, LOOK_LIFT = 0.30, LOOK_FOG = 0.6, LOOK_BLOOM = 1.2, LOOK_SUN = -0.25, LOOK_SKY = 0.65;
const vec3 LOOK_LIGHT = vec3(0.985, 1.005, 1.015), LOOK_DARK = vec3(0.985, 1.010, 1.040);
#elif STYLE == 4                     // 暖阳：一直像下午四五点
const float LOOK_CONTRAST = 1.04, LOOK_SATURATION = 1.06, LOOK_EXPOSURE = 1.04, LOOK_LIFT = 0.10, LOOK_FOG = 1.6, LOOK_BLOOM = 1.6, LOOK_SUN = 1.0, LOOK_SKY = 0.85;
const vec3 LOOK_LIGHT = vec3(1.065, 1.005, 0.875), LOOK_DARK = vec3(1.030, 0.985, 0.950);
#elif STYLE == 5                     // 冷峻：偏蓝、偏灰
const float LOOK_CONTRAST = 1.16, LOOK_SATURATION = 0.62, LOOK_EXPOSURE = 0.92, LOOK_LIFT = 0.0, LOOK_FOG = 1.5, LOOK_BLOOM = 0.9, LOOK_SUN = -0.7, LOOK_SKY = 1.2;
const vec3 LOOK_LIGHT = vec3(0.900, 0.985, 1.080), LOOK_DARK = vec3(0.800, 0.960, 1.170);
#elif STYLE == 6                     // 复古：褪色、发黄
const float LOOK_CONTRAST = 0.93, LOOK_SATURATION = 0.68, LOOK_EXPOSURE = 1.04, LOOK_LIFT = 0.55, LOOK_FOG = 1.2, LOOK_BLOOM = 1.3, LOOK_SUN = 0.6, LOOK_SKY = 0.7;
const vec3 LOOK_LIGHT = vec3(1.060, 1.010, 0.860), LOOK_DARK = vec3(1.030, 1.000, 0.930);
#elif STYLE == 7                     // 梦幻：柔光、偏粉紫
const float LOOK_CONTRAST = 0.92, LOOK_SATURATION = 1.12, LOOK_EXPOSURE = 1.08, LOOK_LIFT = 0.45, LOOK_FOG = 2.4, LOOK_BLOOM = 5.5, LOOK_SUN = 0.2, LOOK_SKY = 0.8;
const vec3 LOOK_LIGHT = vec3(1.060, 0.965, 1.045), LOOK_DARK = vec3(1.050, 0.900, 1.140);
#elif STYLE == 8                     // 黑白
const float LOOK_CONTRAST = 1.18, LOOK_SATURATION = 0.0, LOOK_EXPOSURE = 1.04, LOOK_LIFT = 0.0, LOOK_FOG = 1.0, LOOK_BLOOM = 1.2, LOOK_SUN = 0.0, LOOK_SKY = 1.8;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#elif STYLE == 9                     // 原味：少加工，贴近贴图本来的颜色
const float LOOK_CONTRAST = 0.90, LOOK_SATURATION = 1.02, LOOK_EXPOSURE = 1.06, LOOK_LIFT = 0.25, LOOK_FOG = 0.5, LOOK_BLOOM = 0.6, LOOK_SUN = -0.2, LOOK_SKY = 0.6;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#else                               // 电影（默认）
const float LOOK_CONTRAST = 1.0, LOOK_SATURATION = 1.0, LOOK_EXPOSURE = 1.0, LOOK_LIFT = 0.0, LOOK_FOG = 1.0, LOOK_BLOOM = 1.0, LOOK_SUN = 0.0, LOOK_SKY = 1.0;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#endif

// ---------- 固定的 ----------
const float SKY_DRAWN = 0.0002;          // 模组画了天幕的地方留这么一点点颜色当记号，眼睛看不出来
#ifdef OTHER
const float sunPathRotation = 0.0;              // 模组维度的太阳是模组自己画的，影子要对得上
#else
const float sunPathRotation = SUN_TILT;
#endif
#ifdef NETHER
#undef SHADOWS
#undef LIGHT_SHAFTS
#endif
const float shadowDistanceRenderMul = 1.0;      // 影子只画到上面那个距离，省处理器
const float entityShadowDistanceMul = 0.25;
const float shadowIntervalSize = 2.0;
const bool shadowHardwareFiltering = true;
const float ambientOcclusionLevel = 1.0;
const float drynessHalflife = 60.0;
const float wetnessHalflife = 200.0;
const float eyeBrightnessHalflife = 6.0;
const int noiseTextureResolution = 256;

/*
const int colortex0Format = R11F_G11F_B10F;     // 场景颜色。延迟光照以前，不透明的地方存的是材质本色
const int colortex1Format = RGBA16;             // 法线、光照、材质
const int colortex2Format = RGBA16F;            // 上一帧的画面（时域抗锯齿用），也是最后要显示的画面
const int colortex3Format = RGBA16F;            // 半分辨率：云的颜色和透过率
const int colortex4Format = RGBA16F;            // 半分辨率：环境遮蔽、光柱、线性深度、近处影子（左下角那一格另外记着帧号）
const int colortex5Format = R11F_G11F_B10F;     // 四分之一分辨率：泛光
const int colortex6Format = R11F_G11F_B10F;     // 天空查找表
const int colortex7Format = R8;                 // 延迟光照以前画的半透明东西盖住了多少
const int colortex8Format = RGBA16F;            // 粒子和雨雪：乘好透明度的颜色
const int colortex11Format = RGBA8;             // 模组用自带着色器画的半透明东西（配套小模组放进来的），按屏幕颜色存、乘好透明度
const int colortex9Format = R16F;               // 粒子和雨雪离眼睛多远
const int colortex10Format = RGBA8;             // 半分辨率：阳光一路上穿过的染色玻璃
const bool colortex0Clear = true;               // 天空前面的半透明东西要和它混，得先清干净
const bool colortex1Clear = true;
const bool colortex2Clear = false;
const bool colortex3Clear = false;
const bool colortex4Clear = false;
const bool colortex5Clear = false;
const bool colortex6Clear = false;
const bool colortex7Clear = true;
const bool colortex8Clear = true;
const bool colortex9Clear = false;
const bool colortex10Clear = false;
const bool colortex11Clear = false;             // 配套小模组用到时自己清
const bool colortex12Clear = false;
const bool colortex13Clear = false;
const bool colortex14Clear = false;
const bool colortex15Clear = false;
const bool colortex16Clear = false;
const bool colortex17Clear = false;
const bool colortex18Clear = false;
const bool colortex19Clear = false;
const bool colortex20Clear = false;
const bool colortex21Clear = false;
const bool colortex22Clear = false;
const bool colortex23Clear = false;
const bool colortex24Clear = false;
const bool colortex25Clear = false;
const bool colortex26Clear = false;
const bool colortex27Clear = false;
const bool colortex28Clear = false;
const bool colortex29Clear = false;
const bool colortex30Clear = false;
const bool colortex31Clear = false;
const bool shadowcolor0Clear = false;
const bool shadowcolor1Clear = false;
const vec4 colortex0ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex8ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
*/
