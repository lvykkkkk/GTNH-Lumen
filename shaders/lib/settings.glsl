// 所有可以在游戏里调的选项。要加、要改默认值，去 tools/options.py，再跑 tools/build.py
// <<< 选项由 tools/options.py 生成，别直接改这里
// ---------- 预设 ----------
#define ART 0                           // [0 1 2] 风格
#define CLOUD_TYPE 0                    // [0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20] 天空
#define MODE 0                          // [0 1 2 3 4] 用途
#define LOOK 0                          // [0 2 3 4 5 9] 色彩风格

// ---------- 光照 ----------
#define SUN_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 阳光亮度
#define SUN_WARMTH 0.0                  // [-1.0 -0.5 0.0 0.5 1.0 1.5] 阳光色温
#define SHADE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0] 阴影区亮度
#define SHADE_WARMTH 0.0                // [-1.0 -0.5 0.0 0.5 1.0 1.5] 阴影区色温
#define BOUNCE 1.0                      // [0.0 0.5 1.0 1.5 2.0 3.0] 地面反射光
#define SUN_TILT -32.0                  // [-60.0 -45.0 -32.0 -20.0 -10.0 0.0 10.0 20.0 32.0 45.0 60.0] 太阳轨道倾角
#define NIGHT_BRIGHTNESS 1.0            // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 夜间亮度
#define MOON_COLOR 0                    // [0 1 2 3 4] 月光颜色
#define MOON_PHASE_LIGHT 0.0            // [0.0 0.5 1.0] 月相影响亮度
#define CAVE_BRIGHTNESS 1.0             // [0.0 0.25 0.5 1.0 1.5 2.0 3.0 5.0] 洞穴最低亮度

// ---------- 分时段光照 ----------
#define DAWN_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 早晨亮度
#define DAWN_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 早晨色温
#define NOON_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 正午亮度
#define NOON_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 正午色温
#define DUSK_LIGHT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0] 傍晚亮度
#define DUSK_WARMTH 0.0                 // [-1.0 -0.5 0.0 0.5 1.0 1.5] 傍晚色温

// ---------- 光源 ----------
#define TORCH_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.2 1.5 2.0] 方块光亮度
#define TORCH_REACH 1.0                 // [0.6 0.8 1.0 1.25 1.5 2.0] 方块光范围
#define TORCH_WARMTH 1.0                // [0.0 0.5 0.75 1.0 1.25] 火把色温
#define DAY_LAMPS 1.0                   // [0.0 0.25 0.5 0.75 1.0] 日间方块光强度
#define FLICKER 0.0                     // [0.0 0.5 1.0 1.5 2.0] 火光闪烁
#define HAND_LIGHT 1.0                  // [0.0 0.5 0.75 1.0 1.25 1.5] 手持光源范围
#define HAND_TINT 0                     // [0 1 2 3] 手持光源颜色
#define COLORED_LIGHT                   // 彩色光照
#define LAMP_RANGE 0                    // [0 1] 彩色光照范围
#define LAMP_SATURATION 1.0             // [0.25 0.5 0.75 1.0 1.25 1.5] 彩色光照饱和度
#define LAMP_FOG 0                      // [0 1 2 3 4] 光源光晕
#define GLASS_LIGHT                     // 染色玻璃透光
#define GLASS_TINT 1.0                  // [0.25 0.5 0.75 1.0 1.25 1.5] 玻璃染色浓度
#define GLOW_STRENGTH 1.0               // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 发光方块亮度

// ---------- 阴影 ----------
#define SHADOWS                         // 实时阴影
#define CONTACT_SHADOWS                 // 接触阴影
const int shadowMapResolution = 2048;   // [1024 1536 2048 3072 4096 6144 8192] 阴影贴图分辨率
const float shadowDistance = 112.0;     // [64.0 80.0 96.0 112.0 128.0 160.0 192.0 256.0 320.0] 阴影渲染距离
#define SHADOW_SAMPLES 4                // [2 3 4 6 8 12 16] 阴影采样次数
#define SHADOW_SOFTNESS 1.0             // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 阴影柔和度
#define SHADOW_DEPTH 1.0                // [0.25 0.5 0.75 1.0] 阴影强度
#define MOON_SHADOW 1.0                 // [0.0 0.25 0.5 0.75 1.0] 月光阴影强度
#define SHADOW_FADE 1                   // [0 1 2] 阴影淡出范围
//#define FAR_SHADOWS                   // 远景阴影
#define OWN_SHADOW                      // 玩家阴影
//#define CREATURE_SHADOWS              // 实体阴影
#define CREATURE_SHADOW_RANGE 0.25      // [0.15 0.25 0.35 0.5 0.75 1.0] 实体阴影距离
//#define MACHINE_SHADOWS               // 方块实体阴影
#define PLANT_SHADOWS                   // 植被阴影
#define CLOUD_SHADOWS                   // 云层阴影
#define CLOUD_SHADOW_DARK 1.0           // [0.25 0.5 0.75 1.0 1.3] 云层阴影强度
#define AO_SAMPLES 5                    // [0 4 5 6 8 12 16 24] 环境光遮蔽采样
#define AO_STRENGTH 1.0                 // [0.5 0.75 1.0 1.25 1.5 2.0 3.0] 环境光遮蔽强度
#define PIXEL_LIGHT 0                   // [0 1 2] 像素化光影
#define AO_RADIUS 1.0                   // [0.5 0.75 1.0 1.5 2.0] 环境光遮蔽半径
//#define FINE_EFFECTS                  // 全分辨率特效

// ---------- 天空 ----------
#define SKY_BRIGHTNESS 1.0              // [0.4 0.55 0.7 0.85 1.0 1.15 1.3 1.5] 天空亮度
#define SKY_VIVID 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5] 天空饱和度
#define SKY_HUE 0.0                     // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 天空色相
#define SKY_DEPTH 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 天顶蓝色深度
#define SUNSET 1.0                      // [0.0 0.5 1.0 1.5 2.0 3.0] 晚霞强度
#define SUNSET_COLOR 0                  // [0 1 2 3 4] 晚霞颜色
#define SKY_SHAPE 0                     // [0 1 2] 日月形状
#define SUN_SIZE 1.0                    // [0.5 0.75 1.0 1.5 2.0 3.0] 太阳大小
#define SUN_HALO 1.0                    // [0.0 0.5 1.0 2.0 3.0] 太阳光晕

// ---------- 月亮与星空 ----------
#define MOON_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0 4.0] 月亮大小
#define MOON_FACE 0                     // [0 1] 月面样式
#define MOON_GLOW 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 月亮光晕
#define NIGHT_SKY 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0] 夜空亮度
#define STARS 1.0                       // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度
#define STAR_COUNT 1.0                  // [0.5 1.0 1.5 2.0 3.0] 星星密度
#define STAR_TWINKLE 1.0                // [0.0 0.5 1.0 1.5 2.0] 星星闪烁
#define STAR_COLORS 1.0                 // [0.0 0.5 1.0 1.5 2.0] 星星色彩
#define MILKY_WAY 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0 4.0] 银河亮度
#define SHOOTING_STARS 1                // [0 1 2 4] 流星
#define COMET 0                         // [0 1 2] 彗星

// ---------- 极光 ----------
#define AURORA 1                        // [0 1 2 3] 极光
#define AURORA_COLOR 0                  // [0 1 2 3] 极光颜色
#define AURORA_BRIGHTNESS 1.0           // [0.5 0.75 1.0 1.5 2.0 3.0] 极光亮度
#define AURORA_LIGHT 0.0                // [0.0 0.25 0.5 1.0 1.5 2.0] 极光环境光

// ---------- 附加天体 ----------
#define EXTRA_PLANET 0                  // [0 1 2 3 4] 天体类型
#define PLANET_SIZE 1.0                 // [0.5 0.75 1.0 1.5 2.0 3.0] 天体大小
#define PLANET_PLACE 0                  // [0 1 2 3 4] 天体位置

// ---------- 云 ----------
#define CLOUD_COVER 1.0                 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.7 2.0 2.5] 云量
#define NIGHT_CLOUDS 1.0                // [0.0 0.25 0.5 0.75 1.0] 夜间云量
#define SKY_PACE 1                      // [0 1 2 3] 天空变化间隔
#define CLOUD_BLOCKS 0                  // [0 1 2] 云的样式
#define BRICK_SIZE 0                    // [0 1 2] 方块云尺寸
#define CLOUD_BILLOW 1.0                // [0.0 0.5 0.75 1.0 1.5 2.0] 云层翻涌强度
#define BILLOW_WAY 0                    // [0 1 2 3 4] 云层翻涌方向
#define CLOUD_SPEED 1.0                 // [0.0 0.5 1.0 2.0 4.0 8.0 16.0] 云层移动速度
#define WIND_SHIFT 1                    // [0 1 2 3] 风向变化
#define CLOUD_CHANGE 1.0                // [0.0 0.5 1.0 2.0 4.0 8.0] 云形变化速度
#define CLOUD_SHARP 1                   // [0 1] 云层分辨率
#define CLOUD_STEPS 12                  // [6 8 10 12 16 20 28 40 56] 云层采样步数
#define CLOUDS                          // 体积云

// ---------- 云层组合 ----------
#define CLOUD_KIND -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0] 低云形态
#define CLOUD_WISPS -1.0                // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5 2.0] 卷云
#define CLOUD_SCALES -1.0               // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5] 高积云
#define CLOUD_VEIL -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0 1.5] 卷层云与日晕
#define HIGH_CLOUDS 1.0                 // [0.0 0.5 1.0 1.5 2.0] 高云浓度
#define CLOUD_LENS -1.0                 // [-1.0 0.0 0.25 0.5 0.75 1.0] 荚状云
#define CLOUD_STORM -1.0                // [-1.0 0.0 0.25 0.5 0.75 1.0] 积雨云
#define CLOUD_BAGS -1.0                 // [-1.0 0.0 0.5 1.0] 乳状云
#define CLOUD_WAVES -1.0                // [-1.0 0.0 0.5 1.0] 波状云
#define NIGHT_SHINE 0.0                 // [0.0 0.5 1.0 1.5 2.0] 夜光云

// ---------- 云层尺寸与高度 ----------
#define CLOUD_SIZE 1.0                  // [0.5 0.75 1.0 1.4 2.0 3.0] 云朵大小
#define CLOUD_HEIGHT 190.0              // [130.0 160.0 190.0 230.0 280.0 350.0 450.0] 云底高度
#define CLOUD_THICKNESS 140.0           // [60.0 100.0 140.0 200.0 280.0] 云层厚度
#define CLOUD_DENSITY 1.0               // [0.3 0.5 0.75 1.0 1.5 2.0] 云层密度
#define CLOUD_DETAIL 1.0                // [0.0 0.5 0.75 1.0 1.3 1.6 2.0] 云层边缘细节
#define CLOUD_RANGE 1                   // [0 1 2] 云层渲染距离

// ---------- 云层色彩 ----------
#define CLOUD_BRIGHTNESS 1.0            // [0.5 0.75 1.0 1.25 1.5] 云层亮度
#define CLOUD_SHADE 1.0                 // [0.25 0.5 1.0 1.5 2.0 3.0] 云层明暗对比
#define CLOUD_TINT 0.0                  // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 云层色温
#define CLOUD_GLOW 1.0                  // [0.0 0.5 1.0 1.5 2.0] 云层边缘透光
#define CLOUD_DUSK 1.0                  // [0.0 0.5 1.0 1.5 2.0] 云层霞光强度

// ---------- 天气 ----------
#define RAIN_SIZE 0                     // [0 1 2 3] 降雨强度
#define CLOUD_TURN 0                    // [0 1] 天气过渡方式
#define CLOUD_TURN_SPEED 0              // [0 1 2] 天气过渡时长
#define RAIN_DARK 1.0                   // [0.0 0.5 0.75 1.0 1.25] 雨天变暗程度
#define DRY_TIME 0                      // [0 1 2] 地面干燥时间
#define RAIN_STREAKS 1.0                // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 雨雪可见度
#define RAIN_RIPPLES 1.0                // [0.0 0.5 0.75 1.0 1.5 2.0] 雨滴涟漪
#define RAIN_SPLASH 1.0                 // [0.0 0.5 1.0 1.5 2.0] 雨滴飞溅
#define RAIN_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0] 雨雪天雾浓度
#define STORM_WIND 1.0                  // [0.0 0.5 1.0 2.0 3.0] 雨天风力
#define SANDSTORM 0.5                   // [0.0 0.5 1.0 1.5 2.0] 沙尘暴
#define BLIZZARD 0.0                    // [0.0 0.5 1.0 1.5 2.0] 暴风雪
#define WET_SURFACES 1.0                // [0.0 0.5 1.0 1.5 2.0] 湿润地面
#define PUDDLES 1.0                     // [0.0 0.5 1.0 1.5 2.0] 积水
#define LIGHTNING 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 闪电亮度
#define LIGHTNING_COLOR 0               // [0 1 2 3 4] 闪电颜色
#define SNOW_COVER 1.0                  // [0.0 0.25 0.5 0.75 1.0] 降雪积雪
#define SNOW_RELIEF 1.0                 // [0.0 0.5 0.75 1.0 1.5 2.0] 积雪立体效果
#define SNOW_LAYER 1                    // [0 1] 原版雪外观
#define FOOTPRINTS 2                    // [0 1 2] 脚印
#define FOOTPRINT_DEPTH 1.0             // [0.5 0.75 1.0 1.5 2.0] 脚印深度
#define RAINBOW 1                       // [0 1 2] 彩虹
#define RAINBOW_STRENGTH 1.0            // [0.5 0.75 1.0 1.5 2.0 3.0] 彩虹强度

// ---------- 季节与节气 ----------
#define SEASON 0                        // [0 1 2 3 4 5] 季节
#define SEASON_DAYS 365                 // [8 16 32 64 128 365] 全年天数
#define HEMISPHERE 0                    // [0 1] 所在半球
#define LATITUDE 1                      // [0 1 2 3] 所在纬度
#define SUN_SEASON                      // 昼夜长短随节气变化
#define SEASON_SNOW                     // 冬季降雪
#define TERM_CLIMATE 1.0                // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0] 气候随节气变化
#define SEASON_STRENGTH 1.0             // [0.25 0.5 0.75 1.0 1.25] 季节效果强度
#define TERM_NOTICE                     // 节气提示

// ---------- 雾与体积光 ----------
#define FOG_AMOUNT 1.0                  // [0.0 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 大气雾浓度
#define FOG_TINT 0                      // [0 1 2 3 4] 大气雾颜色
#define BIOME_FOG 0.0                   // [0.0 0.5 1.0 1.5] 群系雾差异
#define INDOOR_HAZE 1.0                 // [0.0 0.25 0.5 1.0] 室内雾浓度
#define EDGE_FOG 0.8                    // [0.4 0.55 0.7 0.8 0.9 1.0] 视距边缘雾
#define GROUND_FOG 0.0                  // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 地面薄雾
#define GROUND_FOG_WHEN 0               // [0 1 2 3] 薄雾出现时段
#define GROUND_FOG_TOP 72.0             // [56.0 64.0 72.0 80.0 96.0 128.0] 薄雾最大高度
#define MIST_PATCHES 0.5                // [0.0 0.5 1.0 1.5] 薄雾不均匀度
#define CAVE_FOG 0.0                    // [0.0 0.5 1.0 2.0 3.0] 洞穴远处变暗
#define LIGHT_SHAFTS                    // 体积光
#define SHAFT_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0] 体积光强度
#define SHAFT_OUTDOOR 1.0               // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 室外体积光
#define SHAFT_INDOOR 1.0                // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 室内体积光
//#define RIPPLE_SHAFTS                 // 水下光束分散
#define SHAFT_STEPS 5                   // [4 5 6 8 12 16 24 32] 体积光采样次数
#define LAVA_VIEW 1.0                   // [0.1 0.25 0.5 0.75 1.0] 岩浆内浑浊度

// ---------- 分时段雾 ----------
#define DAWN_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 早晨雾浓度
#define NOON_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 正午雾浓度
#define DUSK_FOG 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 傍晚雾浓度
#define NIGHT_FOG 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0 5.0] 夜间雾浓度

// ---------- 水体 ----------
#define WATER_COLOR 0                   // [0 1 2 3 4 5 6] 水体颜色
#define WATER_BIOME 0.5                 // [0.0 0.25 0.5 0.75 1.0] 群系水色
#define PIXEL_WATER 0                   // [0 1 2] 像素化水面
#define WATER_TEXTURE 0.0               // [0.0 0.25 0.5 0.75 1.0] 原版水面贴图
#define WATER_CLARITY 1.0               // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 水体清澈度
#define WATER_WAVES 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 波浪高度
#define WAVE_SPEED 1.0                  // [0.0 0.5 1.0 1.5 2.0] 波浪速度
#define WAVE_SIZE 1.0                   // [0.5 0.75 1.0 1.5 2.0 3.0] 波浪尺度
#define WATER_SWELL 0.0                 // [0.0 0.5 1.0 1.5 2.0] 水面起伏
#define WAKE 1.0                        // [0.0 0.5 1.0 1.5 2.0] 水面交互波纹
#define WATER_REFLECTIONS               // 水面反射
#define REFLECTION_STRENGTH 1.0         // [0.0 0.5 0.75 1.0 1.5 2.0 3.0] 反射强度
#define REFLECTION_STEPS 10             // [6 8 10 14 20 28 40 56] 反射采样步数
#define REFRACTION 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 折射强度
#define CAUSTICS                        // 水底焦散
#define CAUSTICS_STRENGTH 1.0           // [0.25 0.5 1.0 1.5 2.0 3.0] 焦散强度
#define CAUSTICS_SIZE 1.0               // [0.5 0.75 1.0 1.5 2.0] 焦散尺度
#define SUN_GLITTER 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 水面高光
#define FOAM 1.0                        // [0.0 0.5 1.0 1.5 2.0] 岸边泡沫
#define FOAM_WIDTH 1.0                  // [0.5 0.75 1.0 1.5 2.0] 泡沫宽度
#define WATERFALL_FOAM 0.0              // [0.0 0.5 1.0 1.5] 瀑布泡沫
#define CAVE_WATER 1.0                  // [0.5 0.75 1.0 1.5 2.0 3.0] 洞穴水体亮度

// ---------- 自定义水色 ----------
#define WATER_RED 0.12                  // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 红色分量
#define WATER_GREEN 0.62                // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 绿色分量
#define WATER_BLUE 0.75                 // [0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0] 蓝色分量

// ---------- 水下视野 ----------
#define UNDERWATER_CLARITY 1.0          // [0.25 0.5 0.75 1.0 1.5 2.0 4.0] 水下能见度
#define UNDERWATER_LIGHT 1.0            // [0.5 0.75 1.0 1.25 1.5 2.0] 水下亮度
#define DEEP_DARK 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 水深变暗程度
#define UNDERWATER_RAYS 1.0             // [0.0 0.5 1.0 1.5 2.0 3.0] 水下光束强度
#define SNELL                           // 水面全反射

// ---------- 植被 ----------
#define WAVING_PLANTS                   // 花草摆动
#define WAVING_LEAVES                   // 树叶摆动
#define WAVE_AMOUNT 1.0                 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0] 摆动幅度
#define SWAY_SPEED 1.0                  // [0.25 0.5 0.75 1.0 1.5 2.0] 摆动速度
#define LIGHT_THROUGH_LEAVES 1.0        // [0.0 0.5 1.0 1.5 2.0 3.0] 植被透光
#define STEP_ASIDE 1.0                  // [0.0 0.5 1.0 1.5 2.0] 植被避让
#define GRASS_HEIGHT 1.0                // [0.25 0.5 0.75 1.0 1.25] 草的高度
#define GUSTS 1.0                       // [0.0 0.5 1.0 1.5 2.0] 阵风强度
#define INDOOR_SWAY 0.0                 // [0.0 0.25 0.5 1.0] 室内植被摆动
#define ROOT_SHADE 1.0                  // [0.0 0.5 1.0 1.4] 根部变暗
#define GREEN_HUE 0.0                   // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 植被色相
#define GREEN_VIVID 1.0                 // [0.0 0.25 0.5 0.75 0.9 1.0 1.15 1.3 1.5] 植被饱和度

// ---------- 材质 ----------
#define RELIEF 0.6                      // [0.0 0.3 0.45 0.6 0.8 1.0 1.5 2.0] 法线凹凸
#define CARVE 1.0                       // [0.0 0.5 1.0 1.5 2.0] 视差贴图
#define CARVE_RANGE 32.0                // [16.0 24.0 32.0 48.0 64.0 96.0 128.0 192.0] 视差贴图距离
//#define PBR_PACK                      // PBR 材质支持
#define METAL_SHINE                     // 金属反射
#define METAL_STRENGTH 1.0              // [0.25 0.5 1.0 1.5 2.0 3.0] 金属反射强度
//#define GLOSSY_REFLECTIONS            // 光滑表面反射
#define GLASS_SHINE 1.0                 // [0.0 0.5 0.75 1.0 1.5 2.0] 玻璃与冰反射
#define LAMP_RELIEF 0.5                 // [0.0 0.5 1.0 1.5] 方块光凹凸
#define SNOW_SPARKLE 1.0                // [0.0 0.5 1.0 1.5 2.0] 雪地与沙地闪光

// ---------- 自发光 ----------
//#define GLOWING_ORES                  // 矿石发光
#define ORE_GLOW 1.0                    // [0.5 1.0 2.0 3.0 5.0] 矿石发光亮度
#define ORE_GLOW_WHEN 0                 // [0 1] 矿石发光条件
//#define ORE_PULSE                     // 矿石脉冲
#define REDSTONE_GLOW 1.0               // [0.0 0.5 1.0 1.5 2.0 3.0] 红石元件亮度
#define LAVA_BRIGHTNESS 1.0             // [0.5 0.75 1.0 1.25 1.5 2.0] 岩浆亮度
#define LAVA_FLOW 0.5                   // [0.0 0.25 0.5 1.0 1.5 2.0] 岩浆流动效果
#define LAVA_COLOR 0.0                  // [-1.0 -0.5 0.0 0.5 1.0] 岩浆色相
#define PORTAL_GLOW 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 传送门亮度
#define GLINT 1.0                       // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 附魔光效强度
#define BEAM_GLOW 1.0                   // [0.25 0.5 0.75 1.0 1.5 2.0] 信标光柱亮度

// ---------- 维度 ----------

// ---------- 下界 ----------
#define NETHER_LOOK -1                  // [-1 0 2 3 4 5 9] 色彩风格
#define NETHER_COLOR 0                  // [0 1 2 3 4] 整体色调
#define NETHER_BRIGHTNESS 1.0           // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 环境亮度
#define NETHER_FOG 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 雾浓度
#define NETHER_RED 1.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 色调强度
#define NETHER_HEAT 0.0                 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 热浪扭曲

// ---------- 末地 ----------
#define END_LOOK -1                     // [-1 0 2 3 4 5 9] 色彩风格
#define END_COLOR 0                     // [0 1 2 3 4] 天空颜色
#define END_HOLE 0                      // [0 1 2] 黑洞
#define END_BRIGHTNESS 1.0              // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 环境亮度
#define END_FOG 1.0                     // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾浓度
#define END_NEBULA 1.0                  // [0.0 0.5 1.0 1.5 2.0 3.0] 星云亮度
#define END_STARS 1.0                   // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度

// ---------- 暮色森林 ----------
#define TWILIGHT_LOOK -1                // [-1 0 2 3 4 5 9] 色彩风格
#define TWILIGHT_COLOR 0                // [0 1 2 3] 整体色调
#define TWILIGHT_BRIGHTNESS 1.0         // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 环境亮度
#define TWILIGHT_FOG 1.0                // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾浓度
#define TWILIGHT_STARS 1.0              // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度

// ---------- 星球与太空 ----------
#define SPACE_LOOK -1                   // [-1 0 2 3 4 5 9] 色彩风格
#define SPACE_BRIGHTNESS 1.0            // [0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0] 整体亮度
#define SPACE_SHADE 1.0                 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 背光面亮度
#define SPACE_FAR_SUN 1.0               // [0.0 0.25 0.5 0.75 1.0] 日照随距离衰减
#define SPACE_FOG 1.0                   // [0.0 0.5 1.0 1.5 2.0 2.5 3.0] 雾浓度
#define SPACE_THICK_FOG 1.0             // [0.0 0.25 0.5 0.75 1.0] 模组浓雾强度
#define SPACE_STARS 1.0                 // [0.0 0.5 1.0 1.5 2.0 3.0] 星星亮度
#define SPACE_MILKY_WAY 0.0             // [0.0 0.5 1.0 1.5 2.0 3.0] 银河亮度
#define SPACE_GLARE 0.0                 // [0.0 0.5 1.0 1.5 2.0] 太阳眩光

// ---------- 画面色彩 ----------
#define TONE_CURVE 0                    // [0 1 2 3 4 5] 色调映射
#define EXPOSURE 1.0                    // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0] 画面亮度
#define CONTRAST 1.0                    // [0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5] 对比度
#define SATURATION 1.0                  // [0.0 0.4 0.6 0.8 0.9 1.0 1.1 1.2 1.35 1.5 2.0] 饱和度
#define VIBRANCE 0.0                    // [-0.6 -0.3 0.0 0.25 0.5 0.75 1.0 1.5] 自然饱和度
#define TEMPERATURE 0.0                 // [-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 色温
#define TINT 0.0                        // [-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0] 色调偏移
#define SHADOW_LIFT 0.0                 // [-1.0 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0] 暗部亮度
#define HIGHLIGHT_SOFT 0.0              // [0.0 0.25 0.5 0.75 1.0] 高光压缩
#define MIDTONE 1.0                     // [0.7 0.8 0.9 1.0 1.1 1.2 1.35] 中间调亮度
#define DARK_FADE 0.5                   // [0.0 0.25 0.5 0.75 1.0] 暗部去饱和
#define SPLIT_TONE 0                    // [0 1 2 3 4] 分离色调
#define SPLIT_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0] 分离色调强度
#define SHARPEN 0.5                     // [0.0 0.25 0.5 0.75 1.0 1.5] 锐化
#define TAA                             // 时域抗锯齿
#define TAA_STYLE 1                     // [0 1 2] 抗锯齿倾向
#define COLOR_HELP 0                    // [0 1 2 3] 色觉辅助
#define COMPARE_VIEW 0                  // [0 1] 对比预览

// ---------- RGB 通道 ----------
#define COLOR_RED 1.0                   // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 红色通道
#define COLOR_GREEN 1.0                 // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 绿色通道
#define COLOR_BLUE 1.0                  // [0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3] 蓝色通道

// ---------- 自动曝光 ----------
#define EYE_ADAPT 1.0                   // [0.0 0.5 1.0 1.5 2.0] 自动曝光强度
#define EYE_SPEED 6.0                   // [24.0 12.0 6.0 3.0 1.5] 曝光适应速度
#define EYE_LIMIT 1.0                   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0] 暗处最大提亮
#define NIGHT_VISION 1.0                // [0.0 0.25 0.5 0.75 1.0 1.25 1.5] 夜视亮度

// ---------- 描边 ----------
#define EDGE_LINES 0                    // [0 1 2] 描边
#define LINE_STRENGTH 1.0               // [0.25 0.5 0.75 1.0 1.5 2.0] 描边强度
#define LINE_RANGE 120.0                // [16.0 32.0 48.0 80.0 120.0 200.0 320.0] 描边距离

// ---------- 复古画面 ----------
#define RETRO_PIXELS 0                  // [0 2 3 4 6 8] 画面像素化
#define RETRO_COLORS 0                  // [0 32 16 8 4 1] 颜色级数

// ---------- 镜头效果 ----------
#define BLOOM                           // 泛光
#define BLOOM_STRENGTH 1.0              // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] 泛光强度
#define BLOOM_SPREAD 1.0                // [0.5 0.75 1.0 1.5 2.0] 泛光范围
#define BLOOM_TINT 0.0                  // [-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0] 泛光色温
#define SUN_STAR 0.0                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 太阳星芒
#define LENS_FLARE 0.0                  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 镜头光斑
#define DOF_MODE 0                      // [0 1 2 3] 景深
#define DOF_STRENGTH 1.0                // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] 虚化强度
#define DOF_DISTANCE 48.0               // [4.0 8.0 16.0 24.0 32.0 48.0 64.0 96.0 128.0] 对焦距离
#define MOTION_BLUR 0                   // [0 1 2 3 4] 动态模糊
#define WIDE_FIX 0.0                    // [0.0 0.25 0.5 0.75 1.0] 广角畸变校正
#define CHROMA 0.0                      // [0.0 0.25 0.5 1.0 1.5 2.0 3.0] 边缘色散
#define LENS_DIRT 0.0                   // [0.0 0.25 0.5 0.75 1.0 1.5] 镜头污渍
#define RAIN_LENS 0.0                   // [0.0 0.25 0.5 0.75 1.0 1.5] 镜头水珠
#define UNDERWATER_WOBBLE 0.5           // [0.0 0.25 0.5 1.0 1.5 2.0] 水下画面扰动
#define VIGNETTE 0.5                    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 暗角
#define HURT_EDGE 0.0                   // [0.0 0.5 1.0 1.5] 低生命值警示
#define SPEED_LINES 0.0                 // [0.0 0.5 1.0 1.5] 速度线
#define GRAIN 0.0                       // [0.0 0.25 0.5 1.0 1.5 2.0] 胶片颗粒
#define BLACK_BARS 0                    // [0 1 2 3] 电影遮幅
#define GUIDE_LINES 0                   // [0 1 2 3 4] 构图参考线

// ---------- 其他 ----------
#define SPAWN_MARKS 0                   // [0 1 2] 怪物生成标记
#define SPAWN_RANGE 24.0                // [16.0 24.0 32.0 48.0] 生成标记距离
#define MOB_LIGHT 0.0                   // [0.0 0.5 1.0 1.5 2.0] 暗处生物可见度
#define EYE_GLOW 1.0                    // [0.0 0.5 1.0 1.5 2.0 3.0] 怪物眼睛亮度
#define ITEM_LIGHT 0.0                  // [0.0 0.5 1.0 1.5 2.0] 暗处掉落物可见度
#define OUTLINE_COLOR 0                 // [0 1 5 3 6 2 7 4] 方块选框颜色
#define OUTLINE_STRENGTH 1.0            // [0.0 0.25 0.5 0.75 1.0 1.5 2.0] 方块选框强度
#define NEAR_PARTICLES                  // 近处粒子淡化
#define PARTICLE_GLOW 1.0               // [0.5 0.75 1.0 1.5 2.0 3.0] 粒子亮度
#define DEBUG_VIEW 0                    // [0 1 2 3 4] 调试视图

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
#if CLOUD_TYPE == 1                 // 淡积云
#define DAY_NOW Weather(-0.075, 0.28, 0.22, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 2                 // 中积云
#define DAY_NOW Weather(0.0, 0.52, 0.12, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 3                 // 浓积云
#define DAY_NOW Weather(0.02, 1.0, 0.06, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 4                 // 层积云
#define DAY_NOW Weather(0.25, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 5                 // 高积云
#define DAY_NOW Weather(-0.11, 0.3, 0.04, 1.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 6                 // 卷云
#define DAY_NOW Weather(-0.15, 0.25, 1.25, 0.0, 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 7                 // 卷层云
#define DAY_NOW Weather(-0.095, 0.2, 0.14, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 8                 // 多层云
#define DAY_NOW Weather(0.0, 0.92, 0.24, 0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 9                 // 碎积云
#define DAY_NOW Weather(0.065, 0.52, 0.12, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 0.5, DAY_THICK = 0.43, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 10                 // 平滑积云
#define DAY_NOW Weather(0.0, 0.52, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.4, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 0.0, DAY_LIGHT = 1.25, DAY_SHADE = 0.5, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 11                 // 薄云
#define DAY_NOW Weather(0.31, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 0.09, DAY_DETAIL = 2.0, DAY_LIGHT = 1.0, DAY_SHADE = 0.25, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 12                 // 荚状云
#define DAY_NOW Weather(-0.14, 0.28, 0.1, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 13                 // 积雨云
#define DAY_NOW Weather(-0.06, 0.55, 0.08, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 14                 // 乳状云
#define DAY_NOW Weather(0.8, 0.38, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 15                 // 波状云
#define DAY_NOW Weather(0.82, 0.42, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 16                 // 阴天
#define DAY_NOW Weather(1.1, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.0, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 0.75, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 17                 // 暴雨将至
#define DAY_NOW Weather(0.36, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 2.0, DAY_LOW = 0.0, DAY_DENSE = 4.0, DAY_DETAIL = 1.0, DAY_LIGHT = 0.8, DAY_SHADE = 2.5, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 18                 // 云海
#define DAY_NOW Weather(0.41, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 0.43, DAY_LOW = -60.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.0, DAY_DUSK = 1.0;
#elif CLOUD_TYPE == 19                 // 火烧云
#define DAY_NOW Weather(-0.11, 0.3, 0.2, 1.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
const float DAY_SIZE = 1.0, DAY_THICK = 1.0, DAY_LOW = 0.0, DAY_DENSE = 1.0, DAY_DETAIL = 1.0, DAY_LIGHT = 1.0, DAY_SHADE = 1.0, DAY_HIGH = 1.8, DAY_DUSK = 1.7;
#elif CLOUD_TYPE == 20                 // 晴朗无云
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
#if defined FINE_EFFECTS || CLOUD_SHARP == 1
#define CLOUDS_FULL          // 云按全分辨率画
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
#define WHOLE_TREES              // 不是选项，是给 GTNH Lumen Fix 看的记号：这个包认得树叶编号里的树干位置，见 season.glsl 的 blockId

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

#if DOF_MODE == 0 && !defined GLOSSY_REFLECTIONS
#define SCENE_PACKED             // 抗锯齿叠好的画面压成 32 位存（lib/past.glsl）
#endif
#ifdef SCENE_PACKED
/*
const int colortex2Format = RGB10_A2;           // 上一帧的画面（时域抗锯齿用），也是最后要显示的画面
*/
#else
/*
const int colortex2Format = RGBA16F;
*/
#endif
/*
const int colortex0Format = R11F_G11F_B10F;     // 场景颜色。延迟光照以前，不透明的地方存的是材质本色
const int colortex1Format = RGBA16;             // 法线、光照、材质
const int colortex3Format = RGBA16F;            // 云的颜色和透过率，分辨率看“云的清晰度”。透过率是负的就是从来没画过
const int colortex4Format = RGBA16F;            // 半分辨率：环境遮蔽、光柱、线性深度、近处影子（左下角那一格另外记着帧号）
const int colortex5Format = RGBA16F;            // 四分之一分辨率：泛光。最后一步拿画面乘 a 再加 rgb
const int colortex6Format = R11F_G11F_B10F;     // 天空查找表
const int colortex7Format = RG8;                // 延迟光照以前画的半透明东西盖住了多少；哪里有水、有粒子（lib/pool.glsl）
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
