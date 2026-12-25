// 所有可以在游戏里调的选项。要加、要改默认值，去 tools/options.py，再跑 tools/build.py
// <<< 选项由 tools/options.py 生成，别直接改这里
// ---------- 预设 ----------
#define ART 0                           // [0 1 2] 风格
#define CLOUD_TYPE 0                    // [0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20] 天空
#define MODE 0                          // [0 1 2 3 4] 用途
#define LOOK 0                          // [0 2 3 4 5 9] 颜色

// ---------- 光线和灯 ----------
#define SUN_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 阳光亮度
#define SUN_WARMTH 0.0                  // [-1.0 -0.5 0.0 0.5 1.0 1.5] 阳光冷暖
#define SHADE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0] 阴影里有多亮
#define SHADE_WARMTH 0.0                // [-1.0 -0.5 0.0 0.5 1.0 1.5] 阴影冷暖
#define BOUNCE 1.0                      // [0.0 0.5 1.0 1.5 2.0 3.0] 地面反光
#define SUN_TILT -32.0                  // [-60.0 -45.0 -32.0 -20.0 -10.0 0.0 10.0 20.0 32.0 45.0 60.0] 太阳倾斜角度
#define NIGHT_BRIGHTNESS 1.0            // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 夜晚亮度
#define MOON_COLOR 0                    // [0 1 2 3 4] 月光颜色
#define MOON_PHASE_LIGHT 0.0            // [0.0 0.5 1.0] 月亮圆缺影响夜色
#define CAVE_BRIGHTNESS 1.0             // [0.0 0.25 0.5 1.0 1.5 2.0 3.0 5.0] 洞里最低亮度

// ---------- 早中晚的光 ----------
#define DAWN_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 早晨有多亮
#define DAWN_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 早晨冷暖
#define NOON_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 中午有多亮
#define NOON_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 中午冷暖
#define DUSK_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 傍晚有多亮
#define DUSK_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 傍晚冷暖

// ---------- 灯和火把 ----------
#define TORCH_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 灯光亮度
#define TORCH_REACH 1.0                 // [0.6 0.8 1.0 1.25 1.5 2.0] 灯光照多远
#define TORCH_WARMTH 1.0                // [0.0 0.5 0.75 1.0 1.25] 火把颜色
#define DAY_LAMPS 1.0                   // [0.0 0.25 0.5 0.75 1.0] 白天的灯光
#define FLICKER 0.0                     // [0.0 0.5 1.0 1.5 2.0] 火光摇曳
#define HAND_LIGHT 1.0                  // [0.0 0.5 0.75 1.0 1.25 1.5] 手持光源
#define HAND_TINT 0                     // [0 1 2 3] 手持光源的颜色
#define COLORED_LIGHT                   // 彩色灯光
#define LAMP_RANGE 0                    // [0 1] 彩色灯光范围
#define LAMP_SATURATION 1.0             // [0.25 0.5 0.75 1.0 1.25 1.5] 彩灯浓度
#define LAMP_FOG 0                      // [0 1 2 3 4] 灯周围的光雾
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
#define SHADOW_DEPTH 1.0                // [0.25 0.5 0.75 1.0] 影子深浅
#define MOON_SHADOW 1.0                 // [0.0 0.25 0.5 0.75 1.0] 月光的影子
#define SHADOW_FADE 1                   // [0 1 2] 影子到头的地方
//#define FAR_SHADOWS                   // 远处的影子
#define OWN_SHADOW                      // 自己的影子
//#define CREATURE_SHADOWS              // 生物的影子
#define CREATURE_SHADOW_RANGE 0.25      // [0.15 0.25 0.35 0.5 0.75 1.0] 生物影子的距离
//#define MACHINE_SHADOWS               // 特殊机器的影子
#define PLANT_SHADOWS                   // 花草的影子
#define CLOUD_SHADOWS                   // 云的影子
#define CLOUD_SHADOW_DARK 1.0           // [0.25 0.5 0.75 1.0 1.3] 云影深浅
#define AO_SAMPLES 5                    // [0 4 5 6 8 12 16 24] 角落阴影取样次数
#define AO_STRENGTH 1.0                 // [0.5 0.75 1.0 1.25 1.5 2.0 3.0] 角落阴影强度
#define PIXEL_LIGHT 0                   // [0 1 2] 像素影子
#define AO_RADIUS 1.0                   // [0.5 0.75 1.0 1.5 2.0] 角落阴影范围
//#define FINE_EFFECTS                  // 特效按全分辨率算

// ---------- 天空 ----------
#define SKY_BRIGHTNESS 1.0              // [0.4 0.55 0.7 0.85 1.0 1.15 1.3 1.5] 天空亮度
#define SKY_VIVID 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5] 天空浓淡
#define SKY_HUE 0.0                     // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 天空偏色
#define SKY_DEPTH 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 天空蓝的深浅
#define SUNSET 1.0                      // [0.0 0.5 1.0 1.5 2.0 3.0] 晚霞浓度
#define SUNSET_COLOR 0                  // [0 1 2 3 4] 晚霞颜色
#define SKY_SHAPE 0                     // [0 1 2] 太阳和月亮的形状
#define SUN_SIZE 1.0                    // [0.5 0.75 1.0 1.5 2.0 3.0] 太阳大小
#define SUN_HALO 1.0                    // [0.0 0.5 1.0 2.0 3.0] 太阳光晕

// ---------- 月亮和星星 ----------
#define MOON_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0 4.0] 月亮大小
#define MOON_FACE 0                     // [0 1] 月面
#define MOON_GLOW 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 月亮的光晕
#define NIGHT_SKY 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0] 夜空亮度
#define STARS 1.0                       // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度
#define STAR_COUNT 1.0                  // [0.5 1.0 1.5 2.0 3.0] 星星数量
#define STAR_TWINKLE 1.0                // [0.0 0.5 1.0 1.5 2.0] 星星闪烁
#define STAR_COLORS 1.0                 // [0.0 0.5 1.0 1.5 2.0] 星星的颜色
#define MILKY_WAY 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0 4.0] 银河亮度
#define SHOOTING_STARS 1                // [0 1 2 4] 流星
#define COMET 0                         // [0 1 2] 彗星

// ---------- 极光 ----------
#define AURORA 1                        // [0 1 2 3] 极光
#define AURORA_COLOR 0                  // [0 1 2 3] 极光颜色
#define AURORA_BRIGHTNESS 1.0           // [0.5 0.75 1.0 1.5 2.0 3.0] 极光亮度
#define AURORA_LIGHT 0.0                // [0.0 0.25 0.5 1.0 1.5 2.0] 极光照亮地面

// ---------- 多一颗行星 ----------
#define EXTRA_PLANET 0                  // [0 1 2 3 4] 哪一颗
#define PLANET_SIZE 1.0                 // [0.5 0.75 1.0 1.5 2.0 3.0] 大小
#define PLANET_PLACE 0                  // [0 1 2 3 4] 在哪边

// ---------- 云 ----------
#define CLOUD_COVER 1.0                 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.7 2.0 2.5] 云量
#define NIGHT_CLOUDS 1.0                // [0.0 0.25 0.5 0.75 1.0] 夜里的云
#define SKY_PACE 1                      // [0 1 2 3] 多久换一种天
#define CLOUD_BLOCKS 0                  // [0 1 2] 云的画法
#define BRICK_SIZE 0                    // [0 1 2] 方块云的块头
#define CLOUD_SPEED 1.0                 // [0.0 0.5 1.0 2.0 4.0 8.0 16.0] 风速
#define CLOUD_CHANGE 1.0                // [0.0 0.5 1.0 2.0 4.0 8.0] 云形变化
#define CLOUD_STEPS 12                  // [6 8 10 12 16 20 28 40 56] 云的精细度
#define CLOUDS                          // 立体云

// ---------- 混着来 ----------
#define CLOUD_KIND -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0] 低处云的形状
#define CLOUD_WISPS -1.0                // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5 2.0] 卷云
#define CLOUD_SCALES -1.0               // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5] 鱼鳞云
#define CLOUD_VEIL -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5] 薄云和日晕
#define HIGH_CLOUDS 1.0                 // [0.0 0.5 1.0 1.5 2.0] 高处的云有多浓
#define CLOUD_LENS -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0] 飞碟云
#define CLOUD_STORM -1.0                // [-1.0 0.0 0.25 0.5 0.75 1.0] 雷雨云
#define CLOUD_BAGS -1.0                 // [-1.0 0.0 0.5 1.0] 云底的圆包
#define CLOUD_WAVES -1.0                // [-1.0 0.0 0.5 1.0] 云底的波浪
#define NIGHT_SHINE 0.0                 // [0.0 0.5 1.0 1.5 2.0] 夜光云

// ---------- 大小和高低 ----------
#define CLOUD_SIZE 1.0                  // [0.5 0.75 1.0 1.4 2.0 3.0] 云朵大小
#define CLOUD_HEIGHT 190.0              // [130.0 160.0 190.0 230.0 280.0 350.0 450.0] 云有多高
#define CLOUD_THICKNESS 140.0           // [60.0 100.0 140.0 200.0 280.0] 云有多厚
#define CLOUD_DENSITY 1.0               // [0.3 0.5 0.75 1.0 1.5 2.0] 云的浓密程度
#define CLOUD_DETAIL 1.0                // [0.0 0.5 0.75 1.0 1.3 1.6 2.0] 云边细节
#define CLOUD_RANGE 1                   // [0 1 2] 云铺到多远

// ---------- 颜色和明暗 ----------
#define CLOUD_BRIGHTNESS 1.0            // [0.5 0.75 1.0 1.25 1.5] 云的亮度
#define CLOUD_SHADE 1.0                 // [0.25 0.5 1.0 1.5 2.0 3.0] 云的明暗对比
#define CLOUD_TINT 0.0                  // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 云的冷暖
#define CLOUD_GLOW 1.0                  // [0.0 0.5 1.0 1.5 2.0] 云边的亮光
#define CLOUD_DUSK 1.0                  // [0.0 0.5 1.0 1.5 2.0] 云被染多红

// ---------- 天气 ----------
#define RAIN_SIZE 0                     // [0 1 2 3] 雨有多大
#define CLOUD_TURN 0                    // [0 1] 变天时云怎么来、怎么散
#define CLOUD_TURN_SPEED 0              // [0 1 2] 云聚散有多快
#define RAIN_DARK 1.0                   // [0.0 0.5 0.75 1.0 1.25] 雨天变暗
#define DRY_TIME 0                      // [0 1 2] 雨停后多久干
#define RAIN_STREAKS 1.0                // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 雨丝和雪花
#define RAIN_RIPPLES 1.0                // [0.0 0.5 0.75 1.0 1.5 2.0] 雨滴涟漪
#define RAIN_SPLASH 1.0                 // [0.0 0.5 1.0 1.5 2.0] 溅起的水花
#define RAIN_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0] 雨雪天的雾
#define STORM_WIND 1.0                  // [0.0 0.5 1.0 2.0 3.0] 雨天的风
#define SANDSTORM 0.5                   // [0.0 0.5 1.0 1.5 2.0] 沙尘
#define BLIZZARD 0.0                    // [0.0 0.5 1.0 1.5 2.0] 风雪
#define WET_SURFACES 1.0                // [0.0 0.5 1.0 1.5 2.0] 雨天湿地面
#define PUDDLES 1.0                     // [0.0 0.5 1.0 1.5 2.0] 积水
#define LIGHTNING 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 闪电的光
#define LIGHTNING_COLOR 0               // [0 1 2 3 4] 闪电的颜色
#define SNOW_COVER 1.0                  // [0.0 0.25 0.5 0.75 1.0] 下雪时盖白
#define SNOW_RELIEF 1.0                 // [0.0 0.5 0.75 1.0 1.5 2.0] 积雪凹凸
#define FOOTPRINTS 2                    // [0 1 2] 脚印
#define FOOTPRINT_DEPTH 1.0             // [0.5 0.75 1.0 1.5 2.0] 脚印多深
#define RAINBOW 1                       // [0 1 2] 彩虹
#define RAINBOW_STRENGTH 1.0            // [0.5 0.75 1.0 1.5 2.0 3.0] 彩虹多浓

// ---------- 季节和节气 ----------
#define SEASON 0                        // [0 1 2 3 4 5] 季节
#define SEASON_DAYS 365                 // [8 16 32 64 128 365] 一年有多长
#define HEMISPHERE 0                    // [0 1] 住在哪个半球
#define LATITUDE 1                      // [0 1 2 3] 住得离赤道多远
#define SUN_SEASON                      // 昼夜长短跟着节气
#define SEASON_SNOW                     // 冬天下雪不下雨
#define TERM_CLIMATE 1.0                // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0] 气候跟着节气
#define SEASON_STRENGTH 1.0             // [0.25 0.5 0.75 1.0 1.25] 季节颜色深浅
#define TERM_NOTICE                     // 节气到了提醒一声

// ---------- 雾和光柱 ----------
#define FOG_AMOUNT 1.0                  // [0.0 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 空气感
#define FOG_TINT 0                      // [0 1 2 3 4] 雾的颜色
#define BIOME_FOG 0.0                   // [0.0 0.5 1.0 1.5] 不同地方的雾
#define INDOOR_HAZE 1.0                 // [0.0 0.25 0.5 1.0] 屋里的雾
#define EDGE_FOG 0.8                    // [0.4 0.55 0.7 0.8 0.9 1.0] 视野尽头的雾
#define GROUND_FOG 0.0                  // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 低处的薄雾
#define GROUND_FOG_WHEN 0               // [0 1 2 3] 薄雾什么时候有
#define GROUND_FOG_TOP 72.0             // [56.0 64.0 72.0 80.0 96.0 128.0] 薄雾到多高
#define MIST_PATCHES 0.5                // [0.0 0.5 1.0 1.5] 薄雾成团
#define CAVE_FOG 0.0                    // [0.0 0.5 1.0 2.0 3.0] 洞里的黑雾
#define LIGHT_SHAFTS                    // 光柱
#define SHAFT_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 光柱强度
#define SHAFT_OUTDOOR 1.0               // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 露天的光柱
#define SHAFT_INDOOR 1.0                // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 屋里的光柱
//#define RIPPLE_SHAFTS                 // 水下一道道的光
#define SHAFT_STEPS 5                   // [4 5 6 8 12 16 24 32] 光柱精细度
#define LAVA_VIEW 1.0                   // [0.1 0.25 0.5 0.75 1.0] 岩浆里有多浑

// ---------- 早中晚的雾 ----------
#define DAWN_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 早晨的雾
#define NOON_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 中午的雾
#define DUSK_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 傍晚的雾
#define NIGHT_FOG 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 夜里的雾

// ---------- 水 ----------
#define WATER_COLOR 0                   // [0 1 2 3 4 5 6] 水的颜色
#define WATER_BIOME 0.5                 // [0.0 0.25 0.5 0.75 1.0] 跟着群系变色
#define PIXEL_WATER 0                   // [0 1 2] 像素水波
#define WATER_TEXTURE 0.0               // [0.0 0.25 0.5 0.75 1.0] 原版水纹
#define WATER_CLARITY 1.0               // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 水的清澈度
#define WATER_WAVES 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 水波高度
#define WAVE_SPEED 1.0                  // [0.0 0.5 1.0 1.5 2.0] 水波速度
#define WAVE_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0] 水波大小
#define WATER_SWELL 0.0                 // [0.0 0.5 1.0 1.5 2.0] 水面起伏
#define WAKE 1.0                        // [0.0 0.5 1.0 1.5 2.0] 趟水的波纹
#define WATER_REFLECTIONS               // 水面倒影
#define REFLECTION_STRENGTH 1.0         // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 倒影强度
#define REFLECTION_STEPS 10             // [6 8 10 14 20 28 40 56] 倒影精细度
#define REFRACTION 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 水底扭曲
#define CAUSTICS                        // 水底光纹
#define CAUSTICS_STRENGTH 1.0           // [0.25 0.5 1.0 1.5 2.0 3.0] 光纹强度
#define CAUSTICS_SIZE 1.0               // [0.5 0.75 1.0 1.5 2.0] 光纹大小
#define SUN_GLITTER 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 水面波光
#define FOAM 1.0                        // [0.0 0.5 1.0 1.5 2.0] 岸边水沫
#define FOAM_WIDTH 1.0                  // [0.5 0.75 1.0 1.5 2.0] 水沫宽度
#define WATERFALL_FOAM 0.0              // [0.0 0.5 1.0 1.5] 瀑布白沫
#define CAVE_WATER 1.0                  // [0.5 0.75 1.0 1.5 2.0 3.0] 洞里的水多亮

// ---------- 自己调水色 ----------
#define WATER_RED 0.12                  // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 红
#define WATER_GREEN 0.62                // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 绿
#define WATER_BLUE 0.75                 // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 蓝

// ---------- 潜到水里 ----------
#define UNDERWATER_CLARITY 1.0          // [0.25 0.5 0.75 1.0 1.5 2.0 4.0] 水下能见度
#define UNDERWATER_LIGHT 1.0            // [0.5 0.75 1.0 1.25 1.5 2.0] 水下多亮
#define DEEP_DARK 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 越深越暗
#define UNDERWATER_RAYS 1.0             // [0.0 0.5 1.0 1.5 2.0 3.0] 水下光束
#define SNELL                           // 头顶的亮圈

// ---------- 花草树叶 ----------
#define WAVING_PLANTS                   // 花草随风摆
#define WAVING_LEAVES                   // 树叶随风摆
#define WAVE_AMOUNT 1.0                 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0] 风力
#define SWAY_SPEED 1.0                  // [0.25 0.5 0.75 1.0 1.5 2.0] 摆动快慢
#define LIGHT_THROUGH_LEAVES 1.0        // [0.0 0.5 1.0 1.5 2.0 3.0] 树叶透光
#define STEP_ASIDE 1.0                  // [0.0 0.5 1.0 1.5 2.0] 草给人让路
#define GRASS_HEIGHT 1.0                // [0.25 0.5 0.75 1.0 1.25] 草有多高
#define GUSTS 1.0                       // [0.0 0.5 1.0 1.5 2.0] 阵风
#define INDOOR_SWAY 0.0                 // [0.0 0.25 0.5 1.0] 屋里也摆
#define ROOT_SHADE 1.0                  // [0.0 0.5 1.0 1.4] 根部变暗
#define GREEN_HUE 0.0                   // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 草木偏黄 / 偏蓝
#define GREEN_VIVID 1.0                 // [0.0 0.25 0.5 0.75 0.9 1.0 1.15 1.3 1.5] 草木鲜艳度

// ---------- 方块质感 ----------
#define RELIEF 0.6                      // [0.0 0.3 0.45 0.6 0.8 1.0 1.5 2.0] 贴图凹凸
#define CARVE 1.0                       // [0.0 0.5 1.0 1.5 2.0] 立体贴图
#define CARVE_RANGE 32.0                // [16.0 24.0 32.0 48.0 64.0 96.0 128.0 192.0] 立体贴图的距离
//#define PBR_PACK                      // 使用 PBR 材质包
#define METAL_SHINE                     // 金属光泽
#define METAL_STRENGTH 1.0              // [0.25 0.5 1.0 1.5 2.0 3.0] 金属光泽强度
//#define GLOSSY_REFLECTIONS            // 光滑方块的倒影
#define GLASS_SHINE 1.0                 // [0.0 0.5 0.75 1.0 1.5 2.0] 玻璃和冰的反光
#define LAMP_RELIEF 0.5                 // [0.0 0.5 1.0 1.5] 灯光照出凹凸
#define SNOW_SPARKLE 1.0                // [0.0 0.5 1.0 1.5 2.0] 雪和沙子闪光

// ---------- 会发光的东西 ----------
//#define GLOWING_ORES                  // 矿石发光
#define ORE_GLOW 1.0                    // [0.5 1.0 2.0 3.0 5.0] 矿石多亮
#define ORE_GLOW_WHEN 0                 // [0 1] 矿石什么时候发光
//#define ORE_PULSE                     // 矿石一亮一暗
#define REDSTONE_GLOW 1.0               // [0.0 0.5 1.0 1.5 2.0 3.0] 红石多亮
#define LAVA_BRIGHTNESS 1.0             // [0.5 0.75 1.0 1.25 1.5 2.0] 岩浆亮度
#define LAVA_FLOW 0.5                   // [0.0 0.25 0.5 1.0 1.5 2.0] 岩浆流动
#define LAVA_COLOR 0.0                  // [-1.0 -0.5 0.0 0.5 1.0] 岩浆偏红 / 偏黄
#define PORTAL_GLOW 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 传送门多亮
#define GLINT 1.0                       // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 附魔流光
#define BEAM_GLOW 1.0                   // [0.25 0.5 0.75 1.0 1.5 2.0] 信标光柱多亮

// ---------- 各个维度 ----------

// ---------- 下界 ----------
#define NETHER_LOOK -1                  // [-1 0 2 3 4 5 9] 颜色
#define NETHER_COLOR 0                  // [0 1 2 3 4] 整体色调
#define NETHER_BRIGHTNESS 1.0           // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define NETHER_FOG 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 雾
#define NETHER_RED 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 红光
#define NETHER_HEAT 0.0                 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 热浪

// ---------- 末地 ----------
#define END_LOOK -1                     // [-1 0 2 3 4 5 9] 颜色
#define END_COLOR 0                     // [0 1 2 3 4] 天空颜色
#define END_HOLE 0                      // [0 1 2] 天上的黑洞
#define END_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define END_FOG 1.0                     // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾
#define END_NEBULA 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 星云
#define END_STARS 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度

// ---------- 暮色森林 ----------
#define TWILIGHT_LOOK -1                // [-1 0 2 3 4 5 9] 颜色
#define TWILIGHT_COLOR 0                // [0 1 2 3] 整体色调
#define TWILIGHT_BRIGHTNESS 1.0         // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define TWILIGHT_FOG 1.0                // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾
#define TWILIGHT_STARS 1.0              // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度

// ---------- 星球和太空 ----------
#define SPACE_LOOK -1                   // [-1 0 2 3 4 5 9] 颜色
#define SPACE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 亮度
#define SPACE_SHADE 1.0                 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 背光面有多亮
#define SPACE_FAR_SUN 1.0               // [0.0 0.25 0.5 0.75 1.0] 离太阳远就暗
#define SPACE_FOG 1.0                   // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾
#define SPACE_THICK_FOG 1.0             // [0.0 0.25 0.5 0.75 1.0] 模组设定的浓雾
#define SPACE_STARS 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度
#define SPACE_MILKY_WAY 0.0             // [0.0 0.5 1.0 1.5 2.0 3.0] 银河
#define SPACE_GLARE 0.0                 // [0.0 0.5 1.0 1.5 2.0] 太阳的眩光

// ---------- 画面色彩 ----------
#define TONE_CURVE 0                    // [0 1 2 3 4 5] 明暗曲线
#define EXPOSURE 1.0                    // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0] 画面亮度
#define CONTRAST 1.0                    // [0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5] 对比度
#define SATURATION 1.0                  // [0.0 0.4 0.6 0.8 0.9 1.0 1.1 1.2 1.35 1.5 2.0] 颜色鲜艳度
#define VIBRANCE 0.0                    // [-0.6 -0.3 0.0 0.25 0.5 0.75 1.0 1.5] 自然饱和度
#define TEMPERATURE 0.0                 // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 冷暖
#define TINT 0.0                        // [-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0] 偏绿 / 偏紫
#define SHADOW_LIFT 0.0                 // [-1.0 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 暗部
#define HIGHLIGHT_SOFT 0.0              // [0.0 0.25 0.5 0.75 1.0] 压低亮部
#define MIDTONE 1.0                     // [0.7 0.8 0.9 1.0 1.1 1.2 1.35] 中间亮度
#define DARK_FADE 0.5                   // [0.0 0.25 0.5 0.75 1.0] 暗处褪色
#define SPLIT_TONE 0                    // [0 1 2 3 4] 明暗两色
#define SPLIT_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0] 两色浓度
#define SHARPEN 0.5                     // [0.0 0.25 0.5 0.75 1.0 1.5] 锐化
#define TAA                             // 抗锯齿
#define TAA_STYLE 1                     // [0 1 2] 抗锯齿的取舍
#define COLOR_HELP 0                    // [0 1 2 3] 色弱辅助
#define COMPARE_VIEW 0                  // [0 1] 左右对比

// ---------- 红绿蓝 ----------
#define COLOR_RED 1.0                   // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 红
#define COLOR_GREEN 1.0                 // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 绿
#define COLOR_BLUE 1.0                  // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 蓝

// ---------- 眼睛适应 ----------
#define EYE_ADAPT 1.0                   // [0.0 0.5 1.0 1.5 2.0] 眼睛适应
#define EYE_SPEED 6.0                   // [24.0 12.0 6.0 3.0 1.5] 适应得多快
#define EYE_LIMIT 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0] 暗处最多提亮
#define NIGHT_VISION 1.0                // [0.0 0.25 0.5 0.75 1.0 1.25 1.5] 夜视有多亮

// ---------- 描边 ----------
#define EDGE_LINES 0                    // [0 1 2] 描边
#define LINE_STRENGTH 1.0               // [0.25 0.5 0.75 1.0 1.5 2.0] 描边深浅
#define LINE_RANGE 120.0                // [16.0 32.0 48.0 80.0 120.0 200.0 320.0] 描边到多远

// ---------- 像素画面 ----------
#define RETRO_PIXELS 0                  // [0 2 3 4 6 8] 大像素
#define RETRO_COLORS 0                  // [0 32 16 8 4 1] 颜色级数

// ---------- 镜头效果 ----------
#define BLOOM                           // 泛光
#define BLOOM_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 泛光强度
#define BLOOM_SPREAD 1.0                // [0.5 0.75 1.0 1.5 2.0] 泛光大小
#define BLOOM_TINT 0.0                  // [-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0] 泛光冷暖
#define SUN_STAR 0.0                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 太阳星芒
#define LENS_FLARE 0.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 镜头光斑
#define DOF_MODE 0                      // [0 1 2 3] 景深
#define DOF_STRENGTH 1.0                // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 虚化程度
#define DOF_DISTANCE 48.0               // [4.0 8.0 16.0 24.0 32.0 48.0 64.0 96.0 128.0] 对焦的距离
#define MOTION_BLUR 0                   // [0 1 2 3 4] 动态模糊
#define WIDE_FIX 0.0                    // [0.0 0.25 0.5 0.75 1.0] 矫正广角变形
#define CHROMA 0.0                      // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 边缘色散
#define LENS_DIRT 0.0                   // [0.0 0.25 0.5 0.75 1.0 1.5] 镜头灰尘
#define RAIN_LENS 0.0                   // [0.0 0.25 0.5 0.75 1.0 1.5] 镜头水珠
#define UNDERWATER_WOBBLE 0.5           // [0.0 0.25 0.5 1.0 1.5 2.0] 水下画面晃动
#define VIGNETTE 0.5                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 四角变暗
#define HURT_EDGE 0.0                   // [0.0 0.5 1.0 1.5] 受伤时发红
#define SPEED_LINES 0.0                 // [0.0 0.5 1.0 1.5] 速度线
#define GRAIN 0.0                       // [0.0 0.25 0.5 1.0 1.5 2.0] 胶片颗粒
#define BLACK_BARS 0                    // [0 1 2 3] 电影黑边
#define GUIDE_LINES 0                   // [0 1 2 3 4] 构图线

// ---------- 其他 ----------
#define SPAWN_MARKS 0                   // [0 1 2] 标出会刷怪的地方
#define SPAWN_RANGE 24.0                // [16.0 24.0 32.0 48.0] 标到多远
#define MOB_LIGHT 0.0                   // [0.0 0.5 1.0 1.5 2.0] 暗处的生物更显眼
#define EYE_GLOW 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0] 怪物眼睛多亮
#define ITEM_LIGHT 0.0                  // [0.0 0.5 1.0 1.5 2.0] 掉落物更显眼
#define OUTLINE_COLOR 0                 // [0 1 5 3 6 2 7 4] 选中方块的线框
#define OUTLINE_STRENGTH 1.0            // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 线框多明显
#define NEAR_PARTICLES                  // 眼前的粒子变淡
#define PARTICLE_GLOW 1.0               // [0.5 0.75 1.0 1.5 2.0 3.0] 粒子多亮
#define DEBUG_VIEW 0                    // [0 1 2 3 4] 开发者视图

// 开关类选项要在哪里用 #ifdef 提到过，加载器才认
#ifdef COLORED_LIGHT
#endif
#ifdef GLASS_LIGHT
#endif
#ifdef SHADOWS
#endif
#ifdef CONTACT_SHADOWS
#endif
#ifdef FAR_SHADOWS
#endif
#ifdef OWN_SHADOW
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
#ifdef SUN_SEASON
#endif
#ifdef SEASON_SNOW
#endif
#ifdef TERM_NOTICE
#endif
#ifdef LIGHT_SHAFTS
#endif
#ifdef RIPPLE_SHAFTS
#endif
#ifdef WATER_REFLECTIONS
#endif
#ifdef CAUSTICS
#endif
#ifdef SNELL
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
#ifdef ORE_PULSE
#endif
#ifdef TAA
#endif
#ifdef BLOOM
#endif
#ifdef NEAR_PARTICLES
#endif
// >>> 选项结束
// ---------- 天空预设 ----------
// 选了哪种天，那种天的一组数。DAY_ 开头的和菜单里调的乘在一起；DAY_NOW 是低处、高处各种云各有多少
// <<< 天空预设由 tools/options.py 生成，别直接改这里
#if CLOUD_TYPE == 1                 // 晴空小云
#define DAY_NOW Weather(-0.075, 0.28, 0.22, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 2                 // 棉花云
#define DAY_NOW Weather(0.0, 0.52, 0.12, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 3                 // 高耸云山
#define DAY_NOW Weather(0.02, 1.0, 0.06, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 4                 // 大片碎云
#define DAY_NOW Weather(0.25, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 5                 // 鱼鳞天
#define DAY_NOW Weather(-0.11, 0.3, 0.04, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 6                 // 丝状卷云
#define DAY_NOW Weather(-0.15, 0.25, 1.25, 0.0, 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 7                 // 薄云日晕
#define DAY_NOW Weather(-0.095, 0.2, 0.14, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 8                 // 层层叠叠
#define DAY_NOW Weather(0.0, 0.92, 0.24, 0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 9                 // 满天小朵云
#define DAY_NOW Weather(0.065, 0.52, 0.12, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 0.5, DAY_THICK = 0.43, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 10                 // 圆滚滚的云
#define DAY_NOW Weather(0.0, 0.52, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.4, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 0.0, DAY_LIGHT = 1.25, DAY_SHADE = 0.5, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 11                 // 薄纱云
#define DAY_NOW Weather(0.31, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 0.09, DAY_DETAIL = 2.0, DAY_LIGHT = 1.0, DAY_SHADE = 0.25, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 12                 // 飞碟云
#define DAY_NOW Weather(-0.14, 0.28, 0.1, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 13                 // 雷雨云
#define DAY_NOW Weather(-0.06, 0.55, 0.08, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 14                 // 鼓包云
#define DAY_NOW Weather(0.8, 0.38, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 15                 // 波浪云
#define DAY_NOW Weather(0.82, 0.42, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 16                 // 灰蒙蒙的阴天
#define DAY_NOW Weather(1.1, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.0, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 0.75, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 17                 // 暴雨前的黑云
#define DAY_NOW Weather(0.36, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 2.0, DAY_LOW = 0.0, DAY_DENSE = 4.0, DAY_DETAIL = 1.0, DAY_LIGHT = 0.8, DAY_SHADE = 2.5, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 18                 // 脚下的云海
#define DAY_NOW Weather(0.41, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 0.43, DAY_LOW = -60.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 19                 // 火烧云
#define DAY_NOW Weather(-0.11, 0.3, 0.2, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.8, DAY_DUSK = 1.7;
#elif CLOUD_TYPE == 20                 // 万里无云
#define DAY_NOW Weather(-1.0, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#else
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#endif
// >>> 天空预设结束
const float DUSK = (SUNSET < 1.0 ? SUNSET * 1.7 : 0.8 + SUNSET * 0.9) * DAY_DUSK;          // 菜单里的 100% 就已经比较浓

// ---------- 风格 ----------
// 影子边缘多虚、远处的薄雾、光柱、太阳的光晕、水的折射
#if ART == 2                         // 像素：光、影子、水、云都对齐方块贴图的格子
#define PIXELS
const float ART_SOFT = 0.45, ART_HAZE = 0.7, ART_SHAFT = 0.6, ART_HALO = 0.5, ART_BEND = 0.5;
#elif ART == 1                       // 现实：颜色像照片，影子更柔，远处有空气感
#define LIFELIKE
const float ART_SOFT = 1.8, ART_HAZE = 1.8, ART_SHAFT = 1.2, ART_HALO = 1.0, ART_BEND = 1.0;
#else
const float ART_SOFT = 1.0, ART_HAZE = 1.0, ART_SHAFT = 1.0, ART_HALO = 1.0, ART_BEND = 1.0;
#endif

// 像素风格的四样东西可以单独选：0 跟着风格，1 不要，2 要
#if PIXEL_LIGHT == 2 || PIXEL_LIGHT == 0 && ART == 2
#define PIXEL_SHADE                  // 影子、墙角、火把光
#endif
#if PIXEL_WATER == 2 || PIXEL_WATER == 0 && ART == 2
#define PIXEL_WAVES                  // 水波和倒影
#endif
#if CLOUD_BLOCKS == 2 || CLOUD_BLOCKS == 0 && ART == 2
#define BLOCK_CLOUDS                 // 方块堆成的云
#endif
#if SKY_SHAPE == 2 || SKY_SHAPE == 0 && ART == 2
#define SQUARE_SKY                   // 方的太阳、月亮和星星
#endif

// ---------- 用途 ----------
// 夜里多亮、洞里多亮、远处的雾、视野尽头的雾最早从哪开始、雨天的雾、光柱、暗部提亮、泛光、四角变暗、早晚的薄雾、洞里的黑雾
#if MODE == 1                        // 看得清
const float MODE_NIGHT = 2.2, MODE_CAVE = 2.6, MODE_HAZE = 0.5, MODE_EDGE = 0.8, MODE_RAIN = 0.6, MODE_SHAFT = 0.6, MODE_LIFT = 0.35, MODE_BLOOM = 0.7, MODE_CORNER = 0.0, MODE_MIST = 0.0, MODE_DEEP = 0.0;
#elif MODE == 2                      // 看得远
const float MODE_NIGHT = 1.2, MODE_CAVE = 1.0, MODE_HAZE = 0.25, MODE_EDGE = 0.92, MODE_RAIN = 0.4, MODE_SHAFT = 0.5, MODE_LIFT = 0.10, MODE_BLOOM = 0.9, MODE_CORNER = 0.0, MODE_MIST = 0.0, MODE_DEEP = 0.0;
#elif MODE == 3                      // 有气氛
const float MODE_NIGHT = 0.8, MODE_CAVE = 0.7, MODE_HAZE = 1.8, MODE_EDGE = 0.0, MODE_RAIN = 1.4, MODE_SHAFT = 1.8, MODE_LIFT = 0.0, MODE_BLOOM = 1.3, MODE_CORNER = 1.2, MODE_MIST = 0.6, MODE_DEEP = 0.5;
#elif MODE == 4                      // 夜里真黑
const float MODE_NIGHT = 0.30, MODE_CAVE = 0.0, MODE_HAZE = 1.0, MODE_EDGE = 0.0, MODE_RAIN = 1.0, MODE_SHAFT = 1.0, MODE_LIFT = 0.0, MODE_BLOOM = 1.0, MODE_CORNER = 1.0, MODE_MIST = 0.0, MODE_DEEP = 1.0;
#else                                // 平时
const float MODE_NIGHT = 1.0, MODE_CAVE = 1.0, MODE_HAZE = 1.0, MODE_EDGE = 0.0, MODE_RAIN = 1.0, MODE_SHAFT = 1.0, MODE_LIFT = 0.0, MODE_BLOOM = 1.0, MODE_CORNER = 1.0, MODE_MIST = 0.0, MODE_DEEP = 0.0;
#endif
const float NIGHT_POWER = NIGHT_BRIGHTNESS * MODE_NIGHT, FOG_EDGE = max(EDGE_FOG, MODE_EDGE), MIST = GROUND_FOG + MODE_MIST, DEEP_FOG = CAVE_FOG + MODE_DEEP;

#if defined NETHER || defined END || defined OTHER
#undef CLOUDS               // 云和极光只有主世界有。要先关掉，再看下面几样要不要开
#undef CLOUD_SHADOWS
#elif defined CLOUDS || AURORA > 0
#define SKY_LAYER           // 有云或极光，天空要叠一层
#endif
#ifndef CLOUDS
#undef CLOUD_SHADOWS         // 看不见的云不该有影子
#endif
#if defined LIGHT_SHAFTS && defined SHADOWS && defined CLOUDS
#define CLOUD_BEAMS              // 天空里的光柱和云一起算，也管云缝里漏下来的光
#endif
#if defined COLORED_LIGHT && LAMP_FOG > 0
#define LAMP_AIR                 // 灯周围发亮的空气。要查彩色灯光那块立体图，关了彩色灯光就没有
#endif

#if SEASON > 0 && LATITUDE > 0 && !defined NETHER && !defined END && !defined OTHER
#define SEASONAL                 // 有四季的地方：只有主世界，赤道附近一年到头差不多
#ifdef SEASON_SNOW
#define WINTER_RAIN              // 冬天，该下雨的地方改下雪
#endif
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
// 换了色调以后的颜色。雾、天空的只管偏什么色，明暗照旧；照在地上的光，明暗也和原来的差不多
#ifdef NETHER
#if NETHER_COLOR == 1                // 蓝
const vec3 NETHER_HAZE = vec3(0.35, 0.95, 3.30), NETHER_GROUND = vec3(0.165, 0.215, 0.300);
#elif NETHER_COLOR == 2              // 紫
const vec3 NETHER_HAZE = vec3(1.55, 0.56, 3.70), NETHER_GROUND = vec3(0.235, 0.190, 0.300);
#elif NETHER_COLOR == 3              // 绿
const vec3 NETHER_HAZE = vec3(0.45, 1.75, 0.42), NETHER_GROUND = vec3(0.172, 0.232, 0.166);
#elif NETHER_COLOR == 4              // 灰白
const vec3 NETHER_HAZE = vec3(1.90, 1.88, 1.94), NETHER_GROUND = vec3(0.214, 0.212, 0.214);
#else                                // 原来的红：雾的颜色听模组的，每个群系可以不一样
const vec3 NETHER_GROUND = vec3(0.250, 0.205, 0.190);
#endif
#endif
#ifdef END
// 天边、头顶、两种星云、照在地上的光
#if END_COLOR == 1                   // 蓝
const vec3 END_LOW = vec3(0.035, 0.062, 0.165), END_HIGH = vec3(0.008, 0.014, 0.052), END_CLOUD_A = vec3(0.10, 0.24, 0.62), END_CLOUD_B = vec3(0.10, 0.34, 0.40), END_SUN = vec3(0.68, 0.79, 1.0);
#elif END_COLOR == 2                 // 青
const vec3 END_LOW = vec3(0.025, 0.072, 0.085), END_HIGH = vec3(0.005, 0.017, 0.024), END_CLOUD_A = vec3(0.05, 0.30, 0.34), END_CLOUD_B = vec3(0.10, 0.20, 0.44), END_SUN = vec3(0.64, 0.83, 0.86);
#elif END_COLOR == 3                 // 红
const vec3 END_LOW = vec3(0.150, 0.040, 0.042), END_HIGH = vec3(0.042, 0.0075, 0.011), END_CLOUD_A = vec3(0.56, 0.12, 0.10), END_CLOUD_B = vec3(0.36, 0.19, 0.06), END_SUN = vec3(1.0, 0.71, 0.66);
#elif END_COLOR == 4                 // 黑白
const vec3 END_LOW = vec3(0.065, 0.065, 0.066), END_HIGH = vec3(0.0157, 0.0157, 0.0160), END_CLOUD_A = vec3(0.200, 0.200, 0.205), END_CLOUD_B = vec3(0.150, 0.150, 0.154), END_SUN = vec3(0.76, 0.755, 0.765);
#else                                // 原来的紫
const vec3 END_LOW = vec3(0.085, 0.050, 0.150), END_HIGH = vec3(0.018, 0.012, 0.045), END_CLOUD_A = vec3(0.30, 0.12, 0.52), END_CLOUD_B = vec3(0.06, 0.16, 0.34), END_SUN = vec3(0.86, 0.70, 1.0);
#endif
#endif
#ifdef TWILIGHT
#if TWILIGHT_COLOR == 1              // 青绿
const vec3 TWILIGHT_HAZE = vec3(0.55, 1.10, 1.25), TWILIGHT_SUN = vec3(0.62, 0.92, 0.88), TWILIGHT_GROUND = vec3(0.310, 0.510, 0.490);
#elif TWILIGHT_COLOR == 2            // 粉紫
const vec3 TWILIGHT_HAZE = vec3(1.35, 0.78, 1.95), TWILIGHT_SUN = vec3(1.02, 0.78, 1.00), TWILIGHT_GROUND = vec3(0.540, 0.420, 0.560);
#elif TWILIGHT_COLOR == 3            // 深蓝
const vec3 TWILIGHT_HAZE = vec3(0.52, 0.92, 2.70), TWILIGHT_SUN = vec3(0.60, 0.84, 1.30), TWILIGHT_GROUND = vec3(0.300, 0.470, 0.800);
#else                                // 原来的：天空和雾的颜色听模组的
const vec3 TWILIGHT_SUN = vec3(0.76, 0.88, 0.80), TWILIGHT_GROUND = vec3(0.390, 0.490, 0.430);
#endif
#endif

// ---------- 画面颜色 ----------
// 每种颜色是一组数：对比、鲜艳、亮度、暗部提亮、雾、泛光、阳光偏暖、天空变深、亮部颜色、暗部颜色
#if STYLE == 2                     // 鲜艳
const float LOOK_CONTRAST = 1.08, LOOK_SATURATION = 1.34, LOOK_EXPOSURE = 1.06, LOOK_LIFT = 0.0, LOOK_FOG = 0.7, LOOK_BLOOM = 1.1, LOOK_SUN = 0.10, LOOK_SKY = 1.45;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#elif STYLE == 3                     // 清新：亮、淡、通透
const float LOOK_CONTRAST = 0.90, LOOK_SATURATION = 1.08, LOOK_EXPOSURE = 1.16, LOOK_LIFT = 0.30, LOOK_FOG = 0.6, LOOK_BLOOM = 1.2, LOOK_SUN = -0.25, LOOK_SKY = 0.65;
const vec3 LOOK_LIGHT = vec3(0.985, 1.005, 1.015), LOOK_DARK = vec3(0.985, 1.010, 1.040);
#elif STYLE == 4                     // 偏暖：一直像下午四五点
const float LOOK_CONTRAST = 1.04, LOOK_SATURATION = 1.06, LOOK_EXPOSURE = 1.04, LOOK_LIFT = 0.10, LOOK_FOG = 1.6, LOOK_BLOOM = 1.6, LOOK_SUN = 1.0, LOOK_SKY = 0.85;
const vec3 LOOK_LIGHT = vec3(1.065, 1.005, 0.875), LOOK_DARK = vec3(1.030, 0.985, 0.950);
#elif STYLE == 5                     // 偏冷：偏蓝、偏灰
const float LOOK_CONTRAST = 1.16, LOOK_SATURATION = 0.62, LOOK_EXPOSURE = 0.92, LOOK_LIFT = 0.0, LOOK_FOG = 1.5, LOOK_BLOOM = 0.9, LOOK_SUN = -0.7, LOOK_SKY = 1.2;
const vec3 LOOK_LIGHT = vec3(0.900, 0.985, 1.080), LOOK_DARK = vec3(0.800, 0.960, 1.170);
#elif STYLE == 9                     // 原味：少加工，贴近贴图本来的颜色
const float LOOK_CONTRAST = 0.90, LOOK_SATURATION = 1.02, LOOK_EXPOSURE = 1.06, LOOK_LIFT = 0.25, LOOK_FOG = 0.5, LOOK_BLOOM = 0.6, LOOK_SUN = -0.2, LOOK_SKY = 0.6;
const vec3 LOOK_LIGHT = vec3(1.0), LOOK_DARK = vec3(1.0);
#else                               // 默认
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
const float entityShadowDistanceMul = CREATURE_SHADOW_RANGE;
const float shadowIntervalSize = 2.0;
const bool shadowHardwareFiltering = true;
const float ambientOcclusionLevel = 1.0;
const float drynessHalflife = 60.0;
const float wetnessHalflife = 200.0;
const float eyeBrightnessHalflife = EYE_SPEED;       // 单位是 0.1 秒。这里只能写成一个数，加载器不会算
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
const int colortex12Format = RGBA16F;           // 半分辨率：荚状云和雷雨云，只有这一帧的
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
