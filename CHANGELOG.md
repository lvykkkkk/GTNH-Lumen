# Changelog / 更新记录

## 0.3 (2026-12-24)

**Shader pack / 光影包**

- No more band of colour at eye level on machine walls: rough surfaces only get a soft sheen. 机器墙上不再有一条和眼睛一样高的色带：粗糙的表面只有柔和的反光。
- About 60 kinds of blocks that are not metal, such as coke oven bricks, silverwood planks and Ztones tiles, no longer shine like metal. 焦炉砖、银树木板、Ztones 瓷砖等约 60 种不是金属的方块，不再有金属光泽。
- Light patterns on the lake bed stay in place when you jump or walk, and the bed stays sharp while you move. 跳跃、走动时，水底的光纹不再跟着滑，水底也不再拖影。
- Deep gaps in 64× textures no longer turn black. 64×64 贴图的深缝不再变黑。
- PBR packs look better: soft reflections by smoothness, tinted metals, and small lamps no longer light up the whole machine from afar. PBR 材质包更好看：按光滑度反光，金属带自己的颜色，远处的小灯不再把整台机器带亮。
- Clouds redone after footage of real skies. They now drift with the wind, billow and break up, and come in seven kinds: fair weather, cotton, towering, broken sheets, mackerel sky, wispy, and a veil with a halo around the sun. The sky slowly changes from one kind to the next, or you can pick one. 照着真实的云重做了云：会随风飘、会鼓起来、会散开，分七种：晴空小云、棉花云、高耸云山、成片云海、鱼鳞天、丝状卷云、薄云日晕。每隔六七分钟慢慢换一种，也可以固定选一种。
- You can now look down on the clouds from above. 飞到云层上面，往下看也有云了。
- New quality profile for high-end graphics cards, Ultimate, and higher limits for shadows, clouds, light shafts and reflections. 新画质档“旗舰”，给高配显卡用；影子、云、光柱、倒影的上限也都调高了。
- New settings: 3D texture distance (16 to 192 blocks; the ground no longer flattens a few steps away), Reflections on smooth blocks, Full-resolution effects, Coloured light range. 新设置：立体贴图的距离（16 到 192 格，脚下的地面不再几格外就变平）、光滑方块的倒影、特效按全分辨率算、彩色灯光范围。
- Reflection quality above 14 now makes a difference. “倒影精细度”调到 14 以上，现在真的会更细。
- 2 to 8% slower than 0.2 on the same profile, because of the clouds and the longer 3D textures. 同一档画质比 0.2 慢 2% 到 8%，用在云和更远的立体贴图上。
- New tool: `tools/pbr.py` makes a PBR pack for the whole modpack from your own files. 新工具 `tools/pbr.py`：用你自己电脑上的文件，给整个整合包生成 PBR 材质包。

**GTNH Lumen Fix (companion mod / 配套模组)**

- No changes; version 0.2 works too. 没有变化，继续用 0.2 也行。

## 0.2 (2026-12-23)

Update both files. 两个文件都要换。

**Shader pack / 光影包**

- 3D textures worked out for every block, and optional support for PBR resource packs. 所有方块自动算出立体贴图，也支持 PBR 材质包。
- Fixed the Surface relief setting, which did nothing in 0.1. 修好了 0.1 里不起作用的“贴图凹凸”。
- Fixed distant water flickering. 修好了远处水面闪烁。
- Magic effects from Thaumcraft, Botania and others keep their own colours instead of turning yellowish. 神秘时代、植物魔法等的魔法光效不再发黄。
- Primed TNT flashes as it should, and dark machine tops no longer turn white in the sun. TNT 闪白的程度正常了，深色的机器顶不再被太阳晃成白色。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Starting the game with shaders on no longer slows down the whole session; about 15% faster among leaves and plants. 开着光影启动游戏不再整局变慢，树叶和花草多的地方快一成半左右。
- No more crash when holding an item that was never registered. 手里拿着没有登记名字的物品不再崩溃。

## 0.1 (2026-12-23)

First public version, for GTNH 2.9.3 (Angelica 2.2.53).
第一个公开版本，给 GTNH 2.9.3（Angelica 2.2.53）用。

**Shader pack / 光影包**

- 145 settings, 4 quality profiles and 10 looks. 145 个设置，4 档画质，10 种风格。
- Its own sky and lighting for each dimension, and a settings page for each. 每个维度有自己的天空和光线，也有单独的设置页。
- Distant Horizons support. 支持 Distant Horizons。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Items and machines with their own shaders display correctly, translucent parts included. 自带着色器的物品和机器正常显示，包括半透明的部分。
- No more instant crash with Distant Horizons near a Lapis Lamp. 装了 Distant Horizons，碰到青金石灯不再闪退。
- Less time wasted on the shadow map and on switching buffers: about 40% faster on the default profile and 70% on Extreme. 影子图和画布切换不再浪费时间，默认画质快约四成，极致快约七成。
