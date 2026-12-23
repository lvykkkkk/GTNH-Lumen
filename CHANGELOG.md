# Changelog / 更新记录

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
