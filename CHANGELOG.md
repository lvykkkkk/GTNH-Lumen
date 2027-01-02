# Changelog / 更新记录

## 0.8.1

Update both files. The PBR pack is still 1.1. 两个文件均需更新；PBR 材质包仍为 1.1 版本，已安装 1.1 版本的无需更换。

- Mountains block the sunlight. When the sun sinks behind a mountain, the air in front of the mountain no longer glows gold as if nothing were in the way: haze in the mountain's shadow turns dim and cool, and golden light comes in only through the gaps between the peaks. With GTNH Lumen Fix, ground, trees and water in the shadow lose the direct sun as well, while hilltops that still catch it stay lit. The same goes for sunrise and moonlight. This needs Distant Horizons and takes 2 to 4% more graphics time. Mountain shade, on the Shadows page, sets how deep the shadow is or turns it off. 山体会遮挡阳光。太阳落至山后时，山前的空气不再呈一片金黄：山影中的雾变暗、偏冷，余晖仅从山口透出。安装 GTNH Lumen Fix 后，山影中的地面、树木与水面也不再受阳光直射，未被遮挡的山顶仍保持明亮。日出与月光同样适用。需安装 Distant Horizons，显卡开销增加 2% 至 4%。阴影的深浅与开关由“阴影”页的“山体遮光强度”设置。
- Clouds no longer change all at once at sunset and sunrise. At the moment the light passes from the sun to the moon, realistic clouds jumped to another brightness within a tenth of a second, and misty blocks and high clouds shifted slightly. They now cross over gradually. 日落与日出时，云不再突然变化。此前光源由太阳换为月亮的一刻，写实云会在十分之一秒内整体变亮，光雾方块与高空的云也会轻微变化；现在改为逐渐过渡。
- No red glow under rain clouds. At sunset in the rain, a patch of red light used to show in front of the hills although clouds covered the whole sky. 雨天日落时，雨云下方不再出现一团红光。
- Realistic clouds keep pace at every frame rate. Around 75 fps, small squares of them could miss their turn to be redrawn many times in a row and lag behind the rest. 写实云在任何帧数下均能及时更新。此前帧数在 75 上下波动时，部分小块云可能连续多次未能重绘，更新滞后于周围区域。
- 395 options, one of them new. Your settings carry over. 共 395 个选项，新增 1 个，原有设置照常沿用。

## 0.8

Update both files. The PBR pack is still 1.1. 两个文件均需更新；PBR 材质包仍为 1.1 版本，已安装 1.1 版本的无需更换。

- Realistic clouds, rebuilt from scratch. They used to be a thin layer of small puffs. Now they are cloud mountains, up to about 2,700 blocks tall, covered in bumps upon bumps from a thousand blocks down to a few: bright on the sunny side, blue-grey in the folds and at the flat base, gold at dusk, rimmed with light when the sun is behind them. They drift, billow, gather and scatter, and you can fly between them and look down on the land. The sky above you stays mostly open, so the big clouds stand around you instead of over you. Thunderstorms are huge towers with a wide, flat top that spreads downwind, lenticular clouds are smooth and hang still, rain clouds cover the sky in heavy, uneven rolls, and Sea of clouds really lies at the feet of a high mountain. In fair weather all this takes about as much graphics time as the old clouds did; in rain a frame takes about a tenth longer. Rain clouds of this style take about twice as long to gather and to break up as block clouds. This is what you see unless you chose another Cloud style or the Pixel style. 写实云全面重做。此前仅为一层较薄的小云团，现在是高耸的云山，最高约两千七百格，表面由大小不一的云团层叠而成，大的达上千格，小的仅几格：向阳面明亮，褶皱处与平直的云底呈蓝灰色，傍晚呈金色，背光时边缘带有亮边。云会移动、翻涌、聚拢与消散，可在云层之间飞行并俯瞰地面。头顶上方大多较为开阔，大型云体分布在四周，不会长时间遮挡上方视野。积雨云为高大的云塔，顶部平展并顺风铺开；荚状云表面光滑，位置固定；雨云布满天空，呈翻卷状，厚薄不一；“云海”铺展在高山脚下。晴天时的显卡开销与此前接近，降雨时每帧开销增加约一成。天气过渡时，这种云聚拢与消散的速度比方块云慢一倍。未另行选择“云的样式”且未使用“像素”风格时，默认即为写实云。
- Fires and explosions smoke. Puffs of pixel smoke rise from fire, lean with the wind, are lit by the sun and glow at the foot. How much depends on what burns and how much of it: a single fire on netherrack gives a few wisps, a burning tree a tall, thick column. Until now, smoke was a few black dots that the game only drew within 16 blocks of you. Smoke density, on the Other page, sets how thick it is or turns it off. Needs GTNH Lumen Fix. 火焰与爆炸会产生烟雾。火焰上方升起像素风格的烟雾，随风倾斜，受阳光照亮，底部映有火光。烟雾规模取决于燃烧的对象与范围：地狱岩上的单个火源仅有几缕烟雾，整棵树燃烧时会形成高而浓的烟柱。此前仅有少量黑色粒子，且距离超过 16 格即不再显示。浓淡与开关由“其他”页的“烟雾浓度”设置。需安装 GTNH Lumen Fix。
- Machines that burn something smoke too: furnaces, boilers, coke ovens, blast furnaces, charcoal pits, fuel generators, muffler hatches, campfires. Machines standing side by side share one plume, which grows with their number. You can see it from far away, for example when you walk home. Steam locomotives and furnace minecarts leave a trail. Things that only borrow the game's smoke particle do not smoke: torches, lanterns, brewing stands, spawners, macerators, blazes, withers. 正在燃烧燃料的机器也会产生烟雾，包括熔炉、锅炉、焦炉、高炉、木炭堆、燃料发电机、消声仓与营火。相邻的多台机器会合并为一股烟雾，数量越多，烟雾越大，在远处也可看到。蒸汽机车与动力矿车行驶时会沿途留下烟雾。仅借用游戏烟雾粒子的对象不会产生烟雾，包括火把、灯笼、酿造台、刷怪笼、粉碎机、烈焰人与凋灵。
- Creepers, TNT, reactors, and machines and boilers that blow up throw out a dark cloud. It rises and drifts away while the crater goes on smoking for a while. The more blocks are hit, the bigger the cloud, and explosions in quick succession add up. Smoke stays inside a room: it gathers under the ceiling, does not pass through roofs or walls, and leaves a chimney at its top. 苦力怕、TNT、反应堆爆炸，以及机器超压、锅炉爆炸，均会产生黑烟，升起后随风消散，坑内还会继续冒烟一段时间。受损的方块越多，烟雾越大，连续爆炸会合并计算。室内的烟雾停留在室内，聚集在天花板下方，不会穿过屋顶与墙体；如有烟囱，则从烟囱口排出。
- Misty blocks, a new cloud style of our own. Clouds are made of square pillars, tall in the middle and low at the edges, solid at the bottom and fading out towards the top in small, see-through steps. Sunlit sides are creamy white and shaded ones a soft violet blue; in rain and thunder they turn grey and heavy. They gather and scatter like the other styles: pillars rise one after another at the edge of a growing cloud and sink back when it breaks up. They cost about as much graphics time as block clouds did in 0.7. Choose them at Clouds > Cloud style. 新增自有风格的云样式“光雾方块”：云由方形立柱构成，中间高、四周低，底部密实，向上逐级变得透明并逐渐消失；向阳面呈奶白色，背光面呈淡蓝紫色，降雨与雷雨时转为厚重的灰色。与其他样式一样会聚拢与消散：聚拢时边缘的立柱逐根升起，消散时逐根降低并消失。显卡开销与 0.7 的方块云接近。在“云”页的“云的样式”中选择。
- High altocumulus in the block cloud style is built from real blocks. It used to be a single layer of flat squares and looked like scraps of paper in the sky. Now every small puff is several blocks thick, rounded above and below and shaded like the lower clouds, and the sun disappears behind it. 方块云的高积云改由立体方块堆叠而成。此前仅为没有厚度的平面方片，外观零碎；现在每个云团均有多层厚度，上下收圆，与低空的云一样具有明暗层次，并会遮挡阳光。
- Block clouds are sharp, also up close and while you move. Only a small part of the sky used to be drawn in each frame, and the rest was carried over from the frames before; that smeared the edges of nearby blocks and left a faint checkerboard. Now the whole sky is drawn anew in every frame. When you fly through a cloud, the blocks right next to you shrink out of the way. In ordinary views this takes about 3% more graphics time than before, and up to 9% when the sky fills the screen. 方块云更加清晰，近距离观看或移动视角时同样如此。此前每帧仅绘制天空的一小部分，其余部分沿用前几帧的结果，导致近处方块的边缘拖影模糊，并残留隐约的网格；现在每帧均重新绘制整片天空。飞入云层时，周围的方块会缩小让开。常规视角下显卡开销增加约 3%，画面全部为天空时最多增加 9%。
- Clouds gather smoothly before rain. In single player they used to come closer in small jerks, twenty a second, and to stop and then jump ahead whenever the game saved the world; now and then the sky showed square patches for a moment. Needs GTNH Lumen Fix. 降雨前云层聚拢的过程更加平滑。此前在单人游戏中，云层以每秒二十次的节奏分步移动，游戏自动存档时还会停顿后向前跳跃，天空中偶尔闪现方格。需安装 GTNH Lumen Fix。
- The moon shows its dark seas and craters instead of a plain white disc. To bring the disc back, set Moon surface to Plain under Sky, Moon and stars. The second moon is now its smaller twin, with the same surface, colour, brightness and phase, lit from the same side. Before, each was drawn in its own way, as if they had different suns. In pixel style, stars no longer shine through the dark side of the square moon. 月亮默认显示月面的明暗与环形山，不再是纯白圆盘。如需原有外观，可在“天空”→“月亮与星空”中将“月面样式”改为“简洁”。“第二颗月亮”现在与主月亮保持一致，月面、颜色、亮度与盈亏方向均相同，仅尺寸略小；此前两颗月亮各自绘制，受光方向不一致。像素风格的方形月亮，其背光的一半不再透出星星。
- Purple nebula clouds in the End are smooth. Seen large, they used to show small square steps. 末地的紫色星云更加平滑，此前近看会呈现细小的阶梯状。
- Depth of field keeps following the crosshair while the interface is hidden with F1. Until now the focus froze the moment you pressed F1, so in screenshots the very thing you pointed at could be blurred. Focus speed can be set as well. 按 F1 隐藏界面后，景深仍会持续对准准星所指的目标。此前按下 F1 后焦点即停止更新，可能导致截图中所指的物体模糊。对焦速度现在也可以调整。
- 394 options, 73 of them new. Sliders have about 24 steps each instead of 6, and more than half of them reach further at one or both ends. New options cover the light on clouds, the bumps, edges and grouping of realistic clouds, the opacity, shading and height of block clouds, rain clouds, high clouds, a flashlight mode for the light in your hand, how fast shadows soften, how hazy the air is, ground mist, light shafts at midday and from the side, rain, puddles, black and white level, saturation of shadows and highlights, hue, bloom, depth of field, vignette and letterbox. Clouds, held light, mist, light shafts, bloom, depth of field and vignette now have pages of their own. Your settings carry over, and apart from the clouds and the moon the picture stays the same until you change something. 共 394 个选项，新增 73 个。滑条平均由 6 档增加到约 24 档，半数以上滑条的范围也有所放宽。新增选项包括：云的受光，写实云的鼓包、边缘与聚集，方块云的不透明度、明暗与高度，雨天云层，高空云，手持光源的手电筒模式，阴影的柔化速度，大气浑浊度，地面薄雾，正午与侧向的体积光，雨丝，积水，黑场与白场，暗部与亮部饱和度，色相，泛光，景深，暗角与电影遮幅。云、手持光源、薄雾、体积光、泛光、景深与暗角均设有独立子页。原有设置照常沿用；不作调整时，除云与月亮外，画面保持不变。

## 0.7

Update both files. The PBR pack is still 1.1. 两个文件均需更新；PBR 材质包仍为 1.1 版本，已安装 1.1 版本的无需更换。

**Shader pack / 光影包**

- The wind turns. Clouds no longer always drift west: low clouds and high clouds each follow a wind of their own, usually tens of degrees apart, which slowly changes direction and strength and comes full circle in about an hour. Rain and snow slant with the low wind, and grass and flowers bend with it too; until now they bent against it. Sandstorms and blizzards keep their direction for as long as they blow. Wind shifts, on the Clouds page: Fixed (always westward, as before), Slow (default), Medium or Fast. 风向会随时间变化，云不再始终向西移动：低空与高空的云各受一股风驱动，方向通常相差几十度，缓慢转动，风速时快时慢，约一小时转完一圈。雨雪的倾斜方向与花草的摆动方向均跟随低空的风；此前花草为逆风倾倒。沙尘与风雪刮起后方向保持不变。“云”页的“风向变化”可选固定（与此前相同，始终向西）、慢（默认）、中、快。
- In spring and autumn, a whole tree has one colour. Large trees with many branches used to be cut into green, pink and white blocks, because the shader pack could only guess which tree a leaf belongs to. GTNH Lumen Fix now follows the wood from the trunk to every leaf and passes the answer on. Without the mod, small trees come out right, while large ones can still be split, with softer edges. Blossoms now open a few at a time around Insects Awaken, are at their fullest around Pure Brightness and fall by the Start of Summer; some trees start earlier than others. Conifers, palms and tropical trees no longer blossom, and blossoms are paler in distant terrain, where the pack cannot tell the kind of tree. 春季与秋季，同一棵树的颜色保持一致。此前枝干较多的大树会被分为绿、粉、白几块，原因是光影只能推测树叶所属的树木。现在由 GTNH Lumen Fix 从树干沿木头查找每一片树叶，并将结果提供给光影。未安装该模组时，小树显示正确，大树仍可能分为几块，但边界较为柔和。花改为逐朵开放：惊蛰前后开始，清明最盛，立夏前落尽，不同的树有早有晚。针叶树、棕榈与热带树木不再开花；超远视距下无法区分树种，花的颜色较淡。
- 321 options, one of them new. Your settings carry over. 共 321 个选项，新增 1 个，原有设置照常沿用。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Distant Horizons costs far fewer frames: 13 to 24% more frames per second with it on, and the same picture. It used to send all distant terrain in view to the graphics card, although nearby hills and trees often cover most of it. The mod now sorts the terrain into small tiles, finds the ones that are covered from the depth of the last few frames, and sends only the visible ones, and of those only the sides that face you. It also works with other shader packs that support Distant Horizons; Complementary Unbound, BSL and Photon were tried. Distance and detail now hardly change the frame rate; they mainly take video memory (see the README). 安装 Distant Horizons 时，帧数提高 13% 至 24%，画面不变。此前视野内的远景全部交由显卡绘制，其中大部分实际被近处的山体与树木遮挡。现在由模组将远处地形划分为小块，依据前几帧的深度判断哪些被遮挡，仅绘制可见的部分，并且仅绘制朝向玩家的面。对其他支持 Distant Horizons 的光影包同样有效，已测试 Complementary Unbound、BSL 与 Photon。视距与精细度对帧数几乎不再有影响，主要占用显存，见 README。

## 0.6

Update both files. The PBR pack is still 1.1. 两个文件均需更新；PBR 材质包仍为 1.1 版本，已安装 1.1 版本的无需更换。

**Shader pack / 光影包**

- The thin snow layer in snowy places looks like the pack's own snow now: same colour, drifts and footprints, and its edges spill a few pixels over the ground next to it instead of ending in a straight line. Snow blocks have the same colour. Only the look changes. Set by Vanilla snow appearance, on the Weather page; the thin layer needs Coloured lighting. 雪原上的原版薄雪与光影绘制的积雪保持一致：颜色、起伏与脚印均相同，边缘向相邻地面略微延伸，不再是笔直的切边。雪块的颜色也相同。仅改变外观，由“天气”页的“原版雪外观”控制，薄雪需启用“彩色光照”。
- Snow hangs over the edges of steps, walls and treetops in soft lumps and piles up a little at the foot of walls, both the thin snow of the game and the pack's own snow cover. Snow on leaves no longer shows the holes of the leaves. Needs Coloured lighting; turning Snow relief off turns it off too. 积雪会在台阶边缘、墙头与树冠边缘垂挂，墙脚也会略有堆积，原版薄雪与光影绘制的积雪均如此。树叶上的积雪不再透出树叶的空隙。需启用“彩色光照”，关闭“积雪立体效果”后不显示。
- The edge where snow meets bare ground is one clean line. It used to break up into crumbs, torn strips and tiny holes, worst around torches. Snow now lies in large, rounded patches, and its outermost pixels let a little of the ground show through. 积雪与裸露地面之间的边缘完整清晰，不再碎裂、拉成条状或出现小洞（此前在火把周围最为明显）。积雪成片覆盖，最外沿的一格像素较薄，略微透出地面。
- Clouds are drawn at full screen resolution and no longer blur a little more with every frame, so their edges are as crisp as the blocks around them, real clouds and block clouds alike. Cloud resolution, on the Clouds page, turns this back to half resolution to save a little graphics time. 云改为按全屏分辨率绘制，也不再因逐帧叠加而模糊，写实云与方块云的边缘均与周围的方块同样清晰。“云”页的“云层分辨率”可改回半分辨率，以降低显卡开销。
- Clouds billow: lumps keep rising out of a cloud, push outwards and dissolve at the edge, in real clouds and block clouds alike. Strength and direction (automatic, outward, inward, with or against the wind) are on the Clouds page. Single stray cubes are gone from the block-cloud sky. 云新增翻涌效果：云团不断从内部鼓起，向外推移，并在边缘消散，写实云与方块云均如此。强度与方向（自动、由内向外、由外向内、顺风、逆风）在“云”页设置。使用方块云时，天空中不再有零散的单个小方块。
- The small high clouds no longer look like popcorn scattered over the whole sky. They are thinner and softer, gather in banks that cover part of the sky and dissolve at the edges, and in the Dynamic sky they show up only once in a while. 最高处的碎云不再零散布满整个天空：更薄、更柔和，成片分布，仅占据部分天空，边缘逐渐消散；在“动态变化”中也仅偶尔出现。
- Oil and other thick fluids (tar, creosote, blood, honey, milk, glue, slime, wet concrete, sludge and more) are no longer see-through. Their surface moves in broad, slow waves, mirrors what is around it and glints in thin, crisp lines; inside them you can see only a few blocks. 石油及其他浓稠液体（焦油、杂酚油、血、蜂蜜、牛奶、胶水、史莱姆、混凝土、污泥等）不再透明：起伏大而缓慢，可映出周围的倒影，反光为细而清晰的亮条；浸入其中时，可见距离仅两三格。
- Blocks with a dark outline, such as furnaces and machines, no longer look as if they were sitting inside a thin dark shell. The outline stays level where a wall ends; between two blocks it is still a groove. 熔炉、机器等贴图带有黑边的方块，外沿不再像多出一层外壳：墙体尽头的黑边保持平整，相邻方块之间仍保留缝隙。
- Faster: drawing the ground, light, clouds, water and anti-aliasing takes less graphics time. The default style gains a few percent, the Pixel style 20 to 30% in clear weather. Only the ten to twenty seconds in which rain clouds gather or break up cost more than before, because clouds are now drawn at full resolution. Figures are in docs/testing.md. 性能提升：绘制地面、光照、云、水面与抗锯齿的显卡耗时均有减少，默认风格提速百分之几，像素风格在晴天提速两至三成。仅在雨云聚拢与消散的十余秒内开销略高于此前，原因是云改为按全屏分辨率绘制。具体数据见 docs/testing.zh-CN.md。
- Distant spruces and other evergreens no longer turn red in autumn and green again as you walk up to them. 远处的云杉等常绿树，秋季不再出现远看发红、走近变绿的情况。
- Corners of snow, quartz and other very white blocks are less dark, and footprints in shaded snow are a calmer blue. 雪、石英等浅色方块的角落较此前明亮；阴影中雪地上的脚印，偏蓝程度有所减轻。
- The ring that ice clouds draw around the moon is soft and faint instead of a hard circle, lily pads no longer turn white in winter, and snow sparkles less at night. 薄云在月亮周围形成的光晕淡而柔和，不再是生硬的圆形；冬季睡莲不再变白；夜间雪地上的亮点有所减少。
- 320 options, four of them new. The settings menu uses standard terms throughout, and every description says what an option does, which way it goes, what it needs and what it costs. Nothing was moved or reset: your settings carry over. 共 320 个选项，新增 4 个。设置菜单统一采用规范术语，每项说明均列出作用、取值方向、依赖选项与性能开销。选项位置与取值不变，原有设置照常沿用。

**GTNH Lumen Fix (companion mod / 配套模组)**

- On a server, other players now leave footprints, send rings across the water and push plants aside, just like you and the animals. Before, the mod skipped them, which never showed in single player. Everyone who wants to see it needs the mod. 联机时，其他玩家同样会留下脚印、激起水波，花草也会为其让开，与玩家自身及动物一致。此前遗漏了其他玩家，在单人游戏中无法察觉。需要看到该效果的玩家均需安装。
- While the sun moves, the shadows of the terrain are redrawn at an even pace, ten times a second, instead of more than twenty times in uneven bursts. That means fewer slow frames and a few more frames per second; the shadows look the same. 太阳移动时，地形阴影改为每秒均匀重绘 10 次，不再以时快时慢的节奏重绘二十余次：突然变慢的帧减少，帧数略有提高，阴影外观不变。
- Names that are too long for their cell on the picture page of the presets are drawn a little smaller instead of being cut off. 带图预设页中，过长的名称会自动缩小，不再截断字母。
- The picture page of the presets and the notices for new solar terms use the same standard terms as the menu. 带图预设页与节气提示，也改用与菜单一致的规范用语。

## 0.5

Update both files, and the PBR pack if you use it. 两个文件均需更新；如使用 PBR 材质包，也请一并更新。

**Shader pack / 光影包**

- 316 options, up from 166. The ones people change most are gathered on the Popular page; the rest are sorted by what they do. New pages cover light and fog by time of day, lamps, the moon and stars, aurora, an extra planet, being underwater, glowing things, outlines and a retro screen. 选项由 166 个增加到 316 个。最常调整的选项归入“热门”页，其余按用途分页：早晨、正午与傍晚的光照与雾，灯具与火把，月亮与星空，极光，附加行星，水下视野，发光方块，描边，像素画面。
- Seasons can follow the 24 solar terms of the traditional Chinese calendar, day by day: leaves change colour, rain turns into snow in winter, days grow longer and shorter, and the sun stands higher or lower. Choose the hemisphere, the latitude and the length of the year. A line on screen announces each new term. Only what you see and hear changes: game time, mob spawning, sleeping and crops stay as they are. The page is called Seasons, and it is off by default. 四季可随二十四节气逐日变化：树叶变色，冬季以降雪代替降雨，昼夜长短与太阳高度随之改变。可设置南北半球、纬度与全年天数，节气更替时在屏幕上提示。仅改变画面与声音，游戏时间、怪物生成、睡眠与作物均不受影响。位于“季节和节气”页，默认关闭。
- New Style presets. Pixel: clouds built from small blocks in the shapes of real clouds, a square sun, moon and stars, and shadows, torchlight, waves and reflections that line up with the pixels of the block textures. Realistic: colours like a photo, softer shadows, river-like water and a little haze in the distance. 新增“风格”预设。像素：参照真实云层的形态，以小方块堆叠成云，太阳、月亮与星星均为方形，阴影、火把光、水波与倒影均与贴图像素对齐。现实：色彩接近照片，阴影更柔和，水体接近真实的河水，远景带有轻微的大气雾。
- Clouds look like the sky outside: lumpy, sunlit sides, soft shaded undersides that are darker where the cloud is thick, ragged edges. Real clouds and block clouds can also be chosen on their own. 云的外观更接近真实：向阳面呈团状，底部明暗有层次，较厚处偏暗，边缘呈撕裂状。写实云与方块云也可单独选择。
- When rain stops, the clouds melt open around the sun and the whole sky draws back until it is clear; small clouds then grow back. When rain comes, the clouds already there swell and gather around the sun, join those closing in from the horizon, and swallow the sun last. Block clouds pop in and out cube by cube. It takes about ten seconds; two settings under Weather change the way and the speed. 雨停时，云层自太阳附近消散，并向四周退去，先露出蓝天，随后逐渐生成小云；降雨前，原有的云先增大并向太阳方向聚拢，与从天边推进的云层相连，最后遮蔽太阳。方块云则逐块出现与缩回。前后约十余秒，可在“天气”页更改样式与快慢。
- The sun is a clear disc instead of a white blur. 太阳改为轮廓清晰的圆面，不再是一团白光。
- Footprints: everyone who walks across snow or sand leaves them, animals too. The shape comes from each creature's own model: two square feet for players, four hooves for cows, three toes for chickens, eight points for spiders, and so on for creatures from any mod. They are real dents, lined up with the pixels of the block textures, and a little snow or sand flies up with each step. Walking leaves a shallow print that slopes in from the edge; jumping or falling stamps a deep one, and the ground around it sinks a little too. Heavy creatures press deeper, sneaking is lighter, and a path walked often wears into a shallow trench. Dropped items leave a small dent too. They crumble away over about ten minutes, and falling snow covers them within two or three. Needs GTNH Lumen Fix. 新增脚印：玩家与动物走过雪地、沙地时会留下脚印。形状取自各生物自身的模型：玩家为两只方形脚印，牛为四只蹄印，鸡为三趾，蜘蛛为八个足尖，各模组的生物均适用。脚印为真实凹陷，与贴图像素对齐，踩踏时会溅起少量雪沫或沙粒。行走时较浅，由边缘向中心逐渐加深；跳落或从高处坠落时较深，周围也会随之塌陷。较重的生物踩得更深，潜行时较浅，频繁经过处会形成浅沟；掉落物也会砸出小坑。脚印在十余分钟内逐渐塌平，降雪时两三分钟即被覆盖。需安装 GTNH Lumen Fix。
- Rings spread across the water around anyone swimming, wading or rowing, and where things fall in. Needs GTNH Lumen Fix. 玩家、动物与船只在水中移动，或物品落水时，水面会产生扩散的波纹。需安装 GTNH Lumen Fix。
- Plants lean away from your feet as you walk through them, and from other players and animals if GTNH Lumen Fix is installed. 经过时，脚边的花草会让开；安装 GTNH Lumen Fix 后，其他玩家与动物经过时同样如此。
- Snow on the ground has depth. Its edges stand above the ground and cast shadows, and the surface rolls gently along the wind, on snow blocks and snow layers too. It covers the ground within a minute or two, in clean patches instead of scattered dots, and stays for several minutes after it stops falling. Snow relief, on the Weather page, sets how strong this is. 积雪具有厚度：边缘高于地面，并投下阴影；雪面顺风起伏，原版的雪块与雪层同样如此。降雪时，地面在一两分钟内成片变白，不再是零碎的斑点；雪停后会保留数分钟。强度由“天气”页的“积雪凹凸”设置。
- Snow layers and snow blocks no longer turn black along the bottom of their shaded sides. 雪层与雪块的背光面，贴近地面处不再出现一条黑线。
- Sandstorms blow through deserts and badlands while it rains elsewhere. 其他区域降雨时，沙漠与恶地会刮起沙尘。
- Water takes on a little of the colour of the place it is in. 水的颜色略微带有当地环境的色调。
- Lava flows and glows more unevenly, and torchlight brings out the bumps on blocks. 岩浆会缓慢流动，并有明暗变化；火把的光照可照出方块的凹凸。
- Snow, ice and sand sparkle near you in sunlight and moonlight. 阳光或月光照射下，近处的雪、冰与沙地表面会出现零星闪光。
- The ever-changing sky no longer brings the wave and mammatus skies by itself; they are still in the presets, with finer folds overhead. “每天都不一样”不再自动出现波状云与乳状云，如需查看可在预设中选择；头顶上方的云新增细微褶皱。
- Ore specks of GregTech, GT++ and BartWorks ores were pitch black in caves when the only light was the torch in your hand. They are lit now, and so are glass, ice, particles and see-through items. 在洞穴中仅手持火把时，格雷、GT++ 与 BartWorks 矿石的矿点此前呈黑色，现在可以照亮；玻璃、冰、粒子与半透明物品同样如此。
- With glowing ores on, the specks of these ores glow, not the stone around them. 启用“矿石发光”时，这些矿石改为矿点发光，不再是周围的石头发光。
- The light in your hand reaches into corners, and surfaces facing you are brighter than slanted ones, so bumps show up underground. 手持光源可以照入墙角；正对视线的面较亮，斜向的面较暗，在地下也能看出凹凸。
- 3D textures no longer draw a thin raised rim along the outer edges of blocks, such as machines, brick furnaces and wall corners. 视差贴图不再在方块外沿多绘制一圈竖直的薄边（在机器、砖炉与墙角处最为明显）。
- Sugar cane and bamboo bend as one tall plant and get brighter from the bottom up, instead of repeating the same shading on every block. 甘蔗与竹子整株一起弯曲，并自下而上逐渐变亮，不再逐节重复。
- No more grey rim around lily pads, and no green line along the bottom of grass blocks. 睡莲边缘不再有灰白色轮廓，草方块的底边不再漏出绿线。
- The small high clouds are sharp and never show the same patch twice; before, they were blurry overhead and the pattern repeated. The big low clouds have crisp, lumpy sides instead of looking out of focus. 高空的小云更加清晰，不再重复同一图案；低空的大云边缘清晰，呈团状，不再模糊。
- Torchlight is less orange, and your eyes get used to it underground: stone looks like stone instead of planks, and copper, tin, iron and gold ores can be told apart. 火把光的橙色有所减轻，在地下停留时视觉会逐渐适应：石头不再偏木色，铜、锡、铁、金矿也易于区分。
- The Vivid look no longer pushes strong colours over the edge: bronze stays bronze instead of turning red, grass is no longer neon, and dark blocks keep their detail. “鲜艳”不再过度提高原本鲜艳的颜色：青铜保持青铜色，不会变为大红；草不再呈荧光绿；深色方块的细节得以保留。
- On open ground at night, colours in the dark fade and turn a little cool, the way your eyes see them, so torchlight looks warm against the moonlight and grass next to a torch is no longer neon green. Caves and rooms keep their colours, so ores look as they did. 在露天夜间，暗处的颜色变淡，并略微偏冷，与人眼所见一致：火把在月光下显得更暖，火把旁的草不再呈荧光绿。矿洞与室内不变，矿石的颜色不变。
- Sides facing away from the sun are brighter, by day and by night. 背向太阳的面更亮，白天与夜间均如此。
- Torches, lanterns and other lamps glow by themselves in your hand, on the ground and in item frames. 火把、灯笼等物品在手持、掉落或置于展示框中时，自身会发亮。
- Trees at the edge of the view distance fade over a shorter stretch, shore foam comes in patches, and water and plants no longer jump once an hour. 视距边缘的树木在更短的距离内淡出，岸边的水沫呈团状，水面与花草不再每小时跳动一次。
- Ice, glass and ores now lie in the shade of clouds like everything else. 云的阴影现在可以投射到冰、玻璃与矿石上。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Moves the sun, the shadows and the calendar for the seasons above, and turns winter rain into snow, without the sound of rain. Everything happens in your own client, so servers don't need it. 上述四季功能中的太阳、阴影与日历由该模组控制，冬季的降雨也由其改为降雪，雨声随之停止。均在本机客户端中进行，服务器无需安装。
- Steps sound like snow where the shaders have covered the ground with it. 地面被光影绘制为雪地时，脚步声也改为踩雪声。
- With a PBR pack, about 140 textures that are registered twice lost their material on one of the two blocks, vanilla dirt and Chisel marble among them. Both have it now. Works with any shader pack and any PBR pack. 使用 PBR 材质包时，一百四十余张重复登记的贴图（如原版泥土、凿子模组的大理石）此前仅有一份带有材质，现在两份均有。对其他光影包与其他材质包同样有效。

**PBR pack 1.1 / PBR 材质包 1.1**

- Dirt, gravel, sand and clay are lumpy: coarse grains on dirt and gravel, finer ones on sand, broad soft humps on clay. Sand and clay used to be almost flat. 泥土、沙砾、沙子与粘土的表面增加了高低起伏：泥土与沙砾颗粒较粗，沙子较细，粘土呈平缓的片状起伏。此前沙子与粘土几乎是平的。
- Stone, sandstone, terracotta, snow and grass are a little less flat too. 石头、砂岩、陶瓦、雪与草地的表面也增加了少量起伏。

## 0.4

Not released on its own; everything here is part of 0.5. 未单独发布，以下改动均包含在 0.5 中。

**Shader pack / 光影包**

- Clouds no longer slide by as fixed shapes. A simulated wind made of eight layers of moving eddies bends them, and they swell from the inside, tear at the edges, fade away and form again. It costs no extra frame time. 云不再以固定的形状整体平移：以八层移动的旋涡模拟风，云会被吹斜，从内部向外鼓起，边缘撕裂，逐渐消散，并生成新的云。帧数不受影响。
- Far fewer cirrus streaks, and they follow the wind instead of covering the whole sky in crossing lines. 高空的卷云大幅减少，并顺风弯曲，不再交叉布满天空。
- Lenticular (saucer) clouds no longer turn up on their own; choose them in the presets or with their slider. 荚状云不再自动出现，如需显示可在预设中选择或手动调节滑条。
- Night clouds pick up the blue of the sky instead of looking like black smoke. 夜间的云会映出天空的蓝色，不再呈一片黑色。
- Raindrops on water and ground are drawn in 1/16-block pixels, each with its own size, speed and gaps; the bright blue splash squares are gone. 落在水面与地面的雨滴改为像素风格，一格为方块的 1/16，每滴的大小、速度与形状各不相同；不再有溅起的深蓝色小方块。
- No sun glitter on water, metal or smooth blocks while rain clouds cover the sun. 雨云遮挡太阳时，水面、金属与光滑的方块上不再有太阳的反光。
- The lake bed bends with the large waves only, so its blocks no longer look torn. 水底仅随较大的波浪晃动，方块边缘不再像被撕裂。
- Stars no longer shine through the dark side of the moon. 月亮未受光的一半不再透出后方的星星。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Shadows of creatures and special machines are refreshed about 60 times a second instead of 125, which halves their cost. 生物与特殊机器的阴影每秒更新约六十次，此前为一百余次，开销减半。

## 0.3 (2026-12-24)

Update both files. 两个文件均需更新。

**Shader pack / 光影包**

- Clouds redone after footage of real skies: they drift with the wind, billow and break up. Fly above them and they cover the ground below. 参照真实的云重做云层：云会随风移动、鼓起与消散；从上方俯瞰时，云层会遮挡地面。
- The sky is a new random mix every six or seven minutes, or one of 20 presets. New kinds: lenticular clouds, thunderstorms with an anvil top, mammatus and wave skies. 每隔六七分钟随机更换一种天空，也可固定为 20 种预设之一。新增的云包括：形似飞碟的荚状云、顶部平展的积雨云、布满圆包的乳状云、波状云。
- Mix your own sky: a slider for each kind of cloud. 可自行组合：每种云对应一根滑条。
- Cloud shadows now also dim the glitter on water and the light on the lake bed. When thick cloud covers the whole sky, the light turns soft and grey and trees cast no shadow. 云的阴影现在也会遮挡水面的反光与水底的焦散；天空布满厚云时，光线柔和偏灰，树木没有阴影。
- Rain comes in sizes, and the clouds follow: thin and pale with bright patches in light rain, low, thick and dark grey in heavy rain. The size follows the world time, so everyone on a server sees the same. 雨势有强弱之分，云层随之变化：小雨时云层薄而浅，局部透亮；大雨时云层低而厚，呈深灰色。雨势由世界时间决定，同一服务器中的玩家看到的一致。
- Thunderstorms are the darkest, with pouches under the clouds. Lightning flickers inside them, and a strike lights up the clouds and the ground. 雷雨时云层最暗，底部呈圆包状，云中有闪光，闪电会照亮云层与地面。
- Snowfall turns sky and land white, and open ground, roofs and treetops slowly get a white cover that melts afterwards (for show only; no snow is placed). Deserts just turn overcast. 降雪时四周一片雪白，露天的地面、屋顶与树冠逐渐变白，雪停后融化（仅为视觉效果，不会放置雪方块）。沙漠中仅转为阴天。
- Clouds gather before the rain falls and break up after it stops, instead of the sky changing within about five seconds. After a storm the thunderheads stay on the horizon for a while. 云层先聚拢再降雨，雨停后从云缝间露出蓝天，不再在五秒左右由晴天变为全阴。雷雨过后，天边的云柱会停留一段时间。
- Rain streaks slant with the wind and get denser in heavy rain, distant sheets of rain come and go, and drops make rings on water and puddles. 雨丝随风倾斜，雨势越大越密；远处的雨幕有疏有密；雨滴在水面与水洼上激起涟漪。
- The ground no longer gets wet in snowy places, in deserts or under glass roofs. 降雪区域、沙漠与玻璃屋顶下方，地面不再变湿或积水。
- Above the rain clouds the sun shines and no rain falls around you. 飞至雨云上方时为晴天，周围不再降雨。
- Rain in the Twilight Forest and on other worlds no longer turns the view almost black. 暮色森林等其他世界降雨时，画面不再一片漆黑。
- New Weather page for all of this. The settings for rain fog, storm wind, wet ground, puddles and rainbows moved there from other pages; what you had set is kept. 新增“天气”页，统一管理以上各项。雨雪天的雾、雨天的风、湿润地面、积水与彩虹从其他页移至此处，原有设置保留。
- New Presets page for the sky, the purpose (see clearly, see far, atmospheric, truly dark) and the colours. The film, vintage, dreamy and black-and-white looks are gone. 新增“预设”页，可选择天空、用途（高可见度、远景清晰、氛围增强、真实黑夜）与颜色。移除了胶片、复古、梦幻、黑白四种风格。
- 3D textures reach further, with a setting for the distance (16 to 192 blocks); the ground no longer flattens a few steps away. 视差贴图的作用距离更远，并可调整（16 至 192 格），脚下的地面不再在几格外变平。
- New quality profile for high-end graphics cards, Ultimate, and higher limits for shadows, clouds, light shafts and reflections. 新增画质档位“旗舰”，面向高性能显卡；阴影、云、体积光与倒影的上限也有所提高。
- New settings: Reflections on smooth blocks, Full-resolution effects, Coloured light range. 新增设置：光滑方块的倒影、按全分辨率计算特效、彩色光源的范围。
- No more band of colour at eye level on machine walls: rough surfaces only get a soft sheen. 机器墙面上不再出现与视线等高的色带，粗糙表面仅有柔和的反光。
- About 60 kinds of blocks that are not metal, such as coke oven bricks, silverwood planks and Ztones tiles, no longer shine like metal. 焦炉砖、银树木板、Ztones 瓷砖等约 60 种非金属方块不再带有金属光泽。
- Light patterns on the lake bed stay in place when you jump or walk, and the bed stays sharp while you move. 跳跃或走动时，水底的焦散不再随之滑动，水底也不再拖影。
- Deep gaps in 64× textures no longer turn black. 64×64 贴图的深缝不再发黑。
- PBR packs look better: soft reflections by smoothness, tinted metals, and small lamps no longer light up the whole machine from afar. PBR 材质包的效果改进：依据光滑度反光，金属带有自身的颜色，远处的小灯不再照亮整台机器。
- Reflection quality above 14 now makes a difference. “倒影精细度”设为 14 以上时，现在能够真正提高精细度。
- 10 to 15% slower than 0.2 on the same profile, because of the clouds, the longer 3D textures and the weather; up to about 5% more while thunderstorms or lenticular clouds are in the sky. 同一画质档位比 0.2 慢 10% 至 15%，用于云、作用距离更远的视差贴图与天气；天空中有积雨云或荚状云时，最多再慢约 5%。
- Rain and snow lower the frame rate further: on Extreme about 8% in light rain and 14% in heavy rain. 降雨与降雪时帧数会进一步降低：极致画质下，小雨约低 8%，大雨约低 14%。
- An optional PBR pack for the whole modpack, ready to download, and `tools/pbr.py`, the tool that makes it. Sources and authors are listed in `docs/pbr-credits.md`. 提供可选的 PBR 材质包，覆盖整个整合包，下载后即可使用；生成工具为 `tools/pbr.py`，来源与作者名单见 `docs/pbr-credits.md`。

**GTNH Lumen Fix (companion mod / 配套模组)**

- The Presets page of the shader settings has pictures: click one and see it in the game at once. You can also give the page its own key under Controls. 光影设置中的“预设”页带有图片，点击后立即在游戏中显示效果；也可在“控制”中为其单独设置按键。
- Tells the shaders where it rains, where it snows and where it stays dry in the 256×256 blocks around you. In single player it knows three minutes ahead that rain is coming, so the clouds gather slowly first. 向光影提供周围 256×256 格内各处降雨、降雪或无降水的信息。单人游戏时可提前三分钟获知降雨，使云层预先聚拢。
- Rain gets louder and softer with its size, and thunder arrives after the flash, later and duller the further away it is. 雨声随雨势强弱变化；雷声晚于闪电，距离越远延迟越长、声音越低沉。
- None of this touches the real weather, so servers and other players need nothing. 仅改变画面与声音，不改变实际天气，服务器与其他玩家均无需安装。

## 0.2 (2026-12-23)

Update both files. 两个文件均需更新。

**Shader pack / 光影包**

- 3D textures worked out for every block, and optional support for PBR resource packs. 所有方块自动计算视差贴图，并支持 PBR 材质包。
- Fixed the Surface relief setting, which did nothing in 0.1. 修复了 0.1 中“贴图凹凸”不起作用的问题。
- Fixed distant water flickering. 修复了远处水面闪烁的问题。
- Magic effects from Thaumcraft, Botania and others keep their own colours instead of turning yellowish. 神秘时代、植物魔法等模组的魔法光效不再发黄。
- Primed TNT flashes as it should, and dark machine tops no longer turn white in the sun. TNT 闪白的程度恢复正常，深色机器的顶部不再被阳光照成白色。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Starting the game with shaders on no longer slows down the whole session; about 15% faster among leaves and plants. 启用光影时启动游戏，整局不再变慢，树叶与花草密集处提速约一成半。
- No more crash when holding an item that was never registered. 手持未登记名称的物品时，游戏不再崩溃。

## 0.1 (2026-12-23)

First public version, for GTNH 2.9.3 (Angelica 2.2.53).
首个公开版本，适用于 GTNH 2.9.3（Angelica 2.2.53）。

**Shader pack / 光影包**

- 145 settings, 4 quality profiles and 10 looks. 145 个设置，4 档画质，10 种风格。
- Its own sky and lighting for each dimension, and a settings page for each. 各维度均有独立的天空与光照，以及单独的设置页。
- Distant Horizons support. 支持 Distant Horizons。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Items and machines with their own shaders display correctly, translucent parts included. 自带着色器的物品与机器能够正常显示，包括半透明部分。
- No more instant crash with Distant Horizons near a Lapis Lamp. 安装 Distant Horizons 后，遇到青金石灯时不再闪退。
- Less time wasted on the shadow map and on switching buffers: about 40% faster on the default profile and 70% on Extreme. 阴影贴图与帧缓冲切换不再造成多余开销，默认画质提速约四成，极致画质提速约七成。
