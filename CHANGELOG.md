# Changelog / 更新记录

## 0.3 (2026-12-24)

Update both files. 两个文件都要换。

**Shader pack / 光影包**

- Clouds redone after footage of real skies: they drift with the wind, billow and break up. Fly above them and they cover the ground below. 照着真实的云重做了云：会随风飘、会鼓起来、会散开；飞到上面往下看，云会盖住地面。
- The sky is a new random mix every six or seven minutes, or one of 20 presets. New kinds: lenticular clouds, thunderstorms with an anvil top, mammatus and wave skies. 每隔六七分钟随机换一种天，也可以固定成 20 种预设里的一种。新的云有：飞碟一样的荚状云、顶上摊平的雷雨云、满是圆包的乳状云、波浪云。
- Mix your own sky: a slider for each kind of cloud. 可以自己混搭：每种云一根滑条。
- Cloud shadows now also dim the glitter on water and the light on the lake bed. When thick cloud covers the whole sky, the light turns soft and grey and trees cast no shadow. 云影现在也会盖住水面的反光和水底的光纹；整个天都是厚云时，光线变软变灰，树没有影子。
- Rain comes in sizes, and the clouds follow: thin and pale with bright patches in light rain, low, thick and dark grey in heavy rain. The size follows the world time, so everyone on a server sees the same. 雨有了大小，云也跟着变：小雨的云又薄又浅，有的地方透亮；大雨的云又低又厚，颜色深灰。雨有多大按世界时间定，同一个服务器里大家看到的一样。
- Thunderstorms are the darkest, with pouches under the clouds. Lightning flickers inside them, and a strike lights up the clouds and the ground. 雷雨最黑，底下鼓着圆包，云里一闪一闪，闪电劈下来会照亮云和地面。
- Snowfall turns sky and land white, and open ground, roofs and treetops slowly get a white cover that melts afterwards (for show only; no snow is placed). Deserts just turn overcast. 下雪时天地一片白，露天的地面、屋顶和树冠慢慢变白，停了再化（只是看起来，不会真的放雪）。沙漠里只是阴天。
- Clouds gather before the rain falls and break up after it stops, instead of the sky changing within about five seconds. After a storm the thunderheads stay on the horizon for a while. 云先聚过来再下雨，雨停后从缝里露出蓝天，不再是五秒左右就从晴变到全阴。雷雨过后，天边的云柱还会留一阵。
- Rain streaks slant with the wind and get denser in heavy rain, distant sheets of rain come and go, and drops make rings on water and puddles. 雨丝随风斜，雨越大越密；远处的雨幕有密有疏；雨点在水面和水洼上打出涟漪。
- The ground no longer gets wet in snowy places, in deserts or under glass roofs. 下雪的地方、沙漠和玻璃屋顶下面，地面不再变湿、积水。
- Above the rain clouds the sun shines and no rain falls around you. 飞到雨云上面是大晴天，身边也不下雨。
- Rain in the Twilight Forest and on other worlds no longer turns the view almost black. 暮色森林等别的世界下雨时，不再黑成一片。
- New Weather page for all of this. The settings for rain fog, storm wind, wet ground, puddles and rainbows moved there from other pages; what you had set is kept. 新的“天气”页管上面这些。雨雪天的雾、雨天的风、湿地面、积水和彩虹这几项从别的页挪到了这里，原来调过的还在。
- New Presets page for the sky, the purpose (see clearly, see far, atmospheric, truly dark) and the colours. The film, vintage, dreamy and black-and-white looks are gone. 新的“预设”页，选天空、用途（看得清、看得远、有气氛、夜里真黑）和颜色。去掉了胶片、复古、梦幻、黑白四种风格。
- 3D textures reach further, with a setting for the distance (16 to 192 blocks); the ground no longer flattens a few steps away. 立体贴图做得更远，距离可以调（16 到 192 格），脚下的地面不再几格外就变平。
- New quality profile for high-end graphics cards, Ultimate, and higher limits for shadows, clouds, light shafts and reflections. 新画质档“旗舰”，给高配显卡用；影子、云、光柱、倒影的上限也都调高了。
- New settings: Reflections on smooth blocks, Full-resolution effects, Coloured light range. 新设置：光滑方块的倒影、特效按全分辨率算、彩色灯光范围。
- No more band of colour at eye level on machine walls: rough surfaces only get a soft sheen. 机器墙上不再有一条和眼睛一样高的色带：粗糙的表面只有柔和的反光。
- About 60 kinds of blocks that are not metal, such as coke oven bricks, silverwood planks and Ztones tiles, no longer shine like metal. 焦炉砖、银树木板、Ztones 瓷砖等约 60 种不是金属的方块，不再有金属光泽。
- Light patterns on the lake bed stay in place when you jump or walk, and the bed stays sharp while you move. 跳跃、走动时，水底的光纹不再跟着滑，水底也不再拖影。
- Deep gaps in 64× textures no longer turn black. 64×64 贴图的深缝不再变黑。
- PBR packs look better: soft reflections by smoothness, tinted metals, and small lamps no longer light up the whole machine from afar. PBR 材质包更好看：按光滑度反光，金属带自己的颜色，远处的小灯不再把整台机器带亮。
- Reflection quality above 14 now makes a difference. “倒影精细度”调到 14 以上，现在真的会更细。
- 10 to 15% slower than 0.2 on the same profile, because of the clouds, the longer 3D textures and the weather; up to about 5% more while thunderstorms or lenticular clouds are in the sky. 同一档画质比 0.2 慢 10% 到 15%，用在云、更远的立体贴图和天气上；天上有雷雨云或飞碟云时，最多再慢 5% 左右。
- Rain and snow lower the frame rate further: on Extreme about 8% in light rain and 14% in heavy rain. 下雨、下雪时帧数还会再低一些：极致档小雨低 8% 左右，大雨低 14% 左右。
- An optional PBR pack for the whole modpack, ready to download, and `tools/pbr.py`, the tool that makes it. Sources and authors are listed in `docs/pbr-credits.md`. 可选的 PBR 材质包，覆盖整个整合包，直接下载就能用；生成它的工具是 `tools/pbr.py`。来源和作者名单见 `docs/pbr-credits.md`。

**GTNH Lumen Fix (companion mod / 配套模组)**

- The Presets page of the shader settings has pictures: click one and see it in the game at once. You can also give the page its own key under Controls. 光影设置里的“预设”页带图，点一下马上在游戏里看到效果；也可以在“控制”里给它单独设一个键。
- Tells the shaders where it rains, where it snows and where it stays dry in the 256×256 blocks around you. In single player it knows three minutes ahead that rain is coming, so the clouds gather slowly first. 告诉光影周围 256×256 格里哪里下雨、哪里下雪、哪里不下。单机时提前三分钟知道要下雨，云先慢慢聚过来。
- Rain gets louder and softer with its size, and thunder arrives after the flash, later and duller the further away it is. 雨声跟着雨的大小变；雷声比闪电晚到，越远越晚、越闷。
- None of this touches the real weather, so servers and other players need nothing. 只改看到和听到的，不动真正的天气，服务器和别人都不用装。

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
