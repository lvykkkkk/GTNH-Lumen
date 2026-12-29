# Changelog / 更新记录

## 0.8.1

Update both files. The PBR pack is still 1.1. 两个文件都要换；PBR 材质包还是 1.1，已经是 1.1 的不用动。

- Mountains block the sunlight. When the sun sinks behind a mountain, the air in front of the mountain no longer glows gold as if nothing were in the way: haze in the mountain's shadow turns dim and cool, and golden light comes in only through the gaps between the peaks. With GTNH Lumen Fix, ground, trees and water in the shadow lose the direct sun as well, while hilltops that still catch it stay lit. The same goes for sunrise and moonlight. This needs Distant Horizons and takes 2 to 4% more graphics time. Mountain shade, on the Shadows page, sets how deep the shadow is or turns it off. 山能挡住太阳了。太阳落到山后面时，山前面的空气不再照样一片金黄：山影里的雾暗下来、偏冷，金光只从山口漏进来。装了 GTNH Lumen Fix，山影里的地面、树和水面也不再被太阳直射，还够得着太阳的山头照样亮着。日出和月光也一样。需安装 Distant Horizons，显卡多花 2% 到 4%。深浅和开关在“阴影”页的“山体遮光强度”。
- Clouds no longer change all at once at sunset and sunrise. At the moment the light passes from the sun to the moon, realistic clouds jumped to another brightness within a tenth of a second, and misty blocks and high clouds shifted slightly. They now cross over gradually. 日落、日出时云不再突然变样。以前光从太阳换成月亮的那一刻，写实云会在十分之一秒里整片跳亮，光雾方块和高空的云也会轻轻变一下。现在是慢慢换过去的。
- No red glow under rain clouds. At sunset in the rain, a patch of red light used to show in front of the hills although clouds covered the whole sky. 下雨天日落时，满天乌云底下不再有一团红光。
- Realistic clouds keep pace at every frame rate. Around 75 fps, small squares of them could miss their turn to be redrawn many times in a row and lag behind the rest. 写实云在什么帧数下都跟得上。以前帧数在 75 上下来回跳时，有几小块云会接连好多次轮不到重画，比旁边慢一拍。
- 395 options, one of them new. Your settings carry over. 共 395 个选项，新增 1 个，原有设置照常沿用。

## 0.8

Update both files. The PBR pack is still 1.1. 两个文件都要换；PBR 材质包还是 1.1，已经是 1.1 的不用动。

- Realistic clouds, rebuilt from scratch. They used to be a thin layer of small puffs. Now they are cloud mountains, up to about 2,700 blocks tall, covered in bumps upon bumps from a thousand blocks down to a few: bright on the sunny side, blue-grey in the folds and at the flat base, gold at dusk, rimmed with light when the sun is behind them. They drift, billow, gather and scatter, and you can fly between them and look down on the land. The sky above you stays mostly open, so the big clouds stand around you instead of over you. Thunderstorms are huge towers with a wide, flat top that spreads downwind, lenticular clouds are smooth and hang still, rain clouds cover the sky in heavy, uneven rolls, and Sea of clouds really lies at the feet of a high mountain. In fair weather all this takes about as much graphics time as the old clouds did; in rain a frame takes about a tenth longer. Rain clouds of this style take about twice as long to gather and to break up as block clouds. This is what you see unless you chose another Cloud style or the Pixel style. 写实云从头重做。以前只是薄薄一层小云团，现在是一座座云山，最高两千七百格左右，身上大鼓包套小鼓包，大的上千格，小的只有几格：晒到太阳的一面亮，褶皱里和平平的云底是蓝灰色，傍晚染成金色，太阳在背后时镶一圈亮边。云会飘、会翻涌、会聚会散，能在云和云之间飞，低头看见大地。头顶上多半是空的，大云都在四周，不会老压在头上。雷雨云是高大的云塔，顶上摊平，顺着风铺开；荚状云光滑，停着不动；雨云铺满天，一道道翻卷，有厚有薄；“云海”真的铺在高山脚下。晴天花的显卡时间和旧的差不多，下雨时一帧多花一成左右。变天时，这种云聚拢、散开比方块云慢一倍。没有另选“云的样式”、也没用“像素”风格的，看到的就是它。
- Fires and explosions smoke. Puffs of pixel smoke rise from fire, lean with the wind, are lit by the sun and glow at the foot. How much depends on what burns and how much of it: a single fire on netherrack gives a few wisps, a burning tree a tall, thick column. Until now, smoke was a few black dots that the game only drew within 16 blocks of you. Smoke density, on the Other page, sets how thick it is or turns it off. Needs GTNH Lumen Fix. 火和爆炸会冒烟了。火上升起一团团像素烟，跟着风斜，被太阳照亮，根部映着火光。烟有多大，看烧的是什么、烧了多少：地狱岩上孤零零一处火只有几缕，整棵树着火是又高又浓的一股。以前只有几粒小黑点，而且离人 16 格以外游戏就不画。浓淡和开关在“其他”页的“烟雾浓度”。需安装 GTNH Lumen Fix。
- Machines that burn something smoke too: furnaces, boilers, coke ovens, blast furnaces, charcoal pits, fuel generators, muffler hatches, campfires. Machines standing side by side share one plume, which grows with their number. You can see it from far away, for example when you walk home. Steam locomotives and furnace minecarts leave a trail. Things that only borrow the game's smoke particle do not smoke: torches, lanterns, brewing stands, spawners, macerators, blazes, withers. 真在烧东西的机器也冒烟：熔炉、锅炉、焦炉、高炉、木炭堆、烧燃料的发电机、消声仓、营火。挨在一起的几台合成一股，台数越多烟越大。离得远也看得见，走回家的路上就能望见自己家在冒烟。蒸汽机车、动力矿车一路拖着烟。只是借用了游戏冒烟粒子的不冒：火把、灯笼、酿造台、刷怪笼、粉碎机、烈焰人、凋灵。
- Creepers, TNT, reactors, and machines and boilers that blow up throw out a dark cloud. It rises and drifts away while the crater goes on smoking for a while. The more blocks are hit, the bigger the cloud, and explosions in quick succession add up. Smoke stays inside a room: it gathers under the ceiling, does not pass through roofs or walls, and leaves a chimney at its top. 苦力怕、TNT、反应堆爆炸，机器超压、锅炉炸了，都会炸开一团黑烟，升起来被风吹散，坑里还会接着冒一阵。炸到的方块越多烟越大，接连炸的算在一起。屋里的烟留在屋里：聚在天花板底下，不穿屋顶，也不穿墙；有烟囱就从烟囱口出去。
- Misty blocks, a new cloud style of our own. Clouds are made of square pillars, tall in the middle and low at the edges, solid at the bottom and fading out towards the top in small, see-through steps. Sunlit sides are creamy white and shaded ones a soft violet blue; in rain and thunder they turn grey and heavy. They gather and scatter like the other styles: pillars rise one after another at the edge of a growing cloud and sink back when it breaks up. They cost about as much graphics time as block clouds did in 0.7. Choose them at Clouds > Cloud style. 新的云样式“光雾方块”，是我们自己的风格：云由一根根方柱组成，中间高四周低，底部密实，往上一级一级变透明，慢慢化开；晒到太阳的一面奶白，背光的一面淡蓝紫，下雨打雷时变成厚重的灰色。和别的样式一样会聚会散：云聚拢时边上的柱子一根根升起来，散开时再一根根矮下去、化掉。显卡开销和 0.7 的方块云差不多。在“云”页的“云的样式”里选。
- High altocumulus in the block cloud style is built from real blocks. It used to be a single layer of flat squares and looked like scraps of paper in the sky. Now every small puff is several blocks thick, rounded above and below and shaded like the lower clouds, and the sun disappears behind it. 方块云的高积云改用真正的方块堆成。以前只是一层没有厚度的方片，看着像撒在天上的碎纸。现在每一小团都有几层厚，上下收圆，和低处的云一样有明暗，也会挡住太阳。
- Block clouds are sharp, also up close and while you move. Only a small part of the sky used to be drawn in each frame, and the rest was carried over from the frames before; that smeared the edges of nearby blocks and left a faint checkerboard. Now the whole sky is drawn anew in every frame. When you fly through a cloud, the blocks right next to you shrink out of the way. In ordinary views this takes about 3% more graphics time than before, and up to 9% when the sky fills the screen. 方块云变清楚了，离得近、边走边看也一样。以前每帧只画天空的一小部分，其余从前几帧搬过来，近处方块的边会拖糊，还留下隐约的格子印。现在整片天空每帧重画。飞进云里时，身边的方块会缩小让开。平常的视野里显卡多花 3% 左右，满屏都是天时最多 9%。
- Clouds gather smoothly before rain. In single player they used to come closer in small jerks, twenty a second, and to stop and then jump ahead whenever the game saved the world; now and then the sky showed square patches for a moment. Needs GTNH Lumen Fix. 下雨前云聚过来更顺了。以前单机时云是一顿一顿地挪，一秒二十下，游戏自动存档时还会停一下再往前跳，天上偶尔闪出一格一格的方块。需安装 GTNH Lumen Fix。
- The moon shows its dark seas and craters instead of a plain white disc. To bring the disc back, set Moon surface to Plain under Sky, Moon and stars. The second moon is now its smaller twin, with the same surface, colour, brightness and phase, lit from the same side. Before, each was drawn in its own way, as if they had different suns. In pixel style, stars no longer shine through the dark side of the square moon. 月亮默认显示月面的明暗与环形山，不再是一块白圆盘。想要原来的，在“天空”→“月亮与星空”中把“月面样式”改为“简洁”。“第二颗月亮”现在和它是一对：月面、颜色、亮度与圆缺都一样，缺也缺在同一边，只是小一圈。以前两颗各画各的，像被两个太阳照着。像素风格的方月亮，背光的那半边不再透出星星。
- Purple nebula clouds in the End are smooth. Seen large, they used to show small square steps. 末地的紫色星云变平滑了，以前细看是一格一格的小台阶。
- Depth of field keeps following the crosshair while the interface is hidden with F1. Until now the focus froze the moment you pressed F1, so in screenshots the very thing you pointed at could be blurred. Focus speed can be set as well. 按 F1 隐藏界面后，景深也会继续对准准星指着的东西。以前一按 F1 焦点就停住，截图时对着的东西反而可能是糊的。对焦速度现在也能调。
- 394 options, 73 of them new. Sliders have about 24 steps each instead of 6, and more than half of them reach further at one or both ends. New options cover the light on clouds, the bumps, edges and grouping of realistic clouds, the opacity, shading and height of block clouds, rain clouds, high clouds, a flashlight mode for the light in your hand, how fast shadows soften, how hazy the air is, ground mist, light shafts at midday and from the side, rain, puddles, black and white level, saturation of shadows and highlights, hue, bloom, depth of field, vignette and letterbox. Clouds, held light, mist, light shafts, bloom, depth of field and vignette now have pages of their own. Your settings carry over, and apart from the clouds and the moon the picture stays the same until you change something. 共 394 个选项，新增 73 个。滑条平均从 6 档加到 24 档左右，一半以上的滑条范围也放宽了。新增的有：云的受光，写实云的鼓包、边缘与聚集，方块云的不透明度、明暗与高度，雨天云层，高空云，手持光源的手电筒模式，阴影变柔和的快慢，大气浑浊度，地面薄雾，正午与侧向的体积光，雨丝，积水，黑场与白场，暗部与亮部饱和度，色相，泛光，景深，暗角与电影遮幅。云、手持光源、薄雾、体积光、泛光、景深、暗角各有了自己的子页。原有设置照常沿用，不去调的话，除了云和月亮，画面和原来一样。

## 0.7

Update both files. The PBR pack is still 1.1. 两个文件都要换；PBR 材质包还是 1.1，已经是 1.1 的不用动。

**Shader pack / 光影包**

- The wind turns. Clouds no longer always drift west: low clouds and high clouds each follow a wind of their own, usually tens of degrees apart, which slowly changes direction and strength and comes full circle in about an hour. Rain and snow slant with the low wind, and grass and flowers bend with it too; until now they bent against it. Sandstorms and blizzards keep their direction for as long as they blow. Wind shifts, on the Clouds page: Fixed (always westward, as before), Slow (default), Medium or Fast. 风会转向了。云不再总是往西飘：低处的云和高处的云各跟着一股风，方向通常差几十度，慢慢地转，也一阵快一阵慢，约一小时转完一圈。雨雪往哪边斜、花草往哪边倒，跟的都是低处这股风；以前花草是迎着风倒的。沙尘和风雪刮起来以后方向不变。“云”页的“风向变化”可选固定（和以前一样总往西）、慢（默认）、中、快。
- In spring and autumn, a whole tree has one colour. Large trees with many branches used to be cut into green, pink and white blocks, because the shader pack could only guess which tree a leaf belongs to. GTNH Lumen Fix now follows the wood from the trunk to every leaf and passes the answer on. Without the mod, small trees come out right, while large ones can still be split, with softer edges. Blossoms now open a few at a time around Insects Awaken, are at their fullest around Pure Brightness and fall by the Start of Summer; some trees start earlier than others. Conifers, palms and tropical trees no longer blossom, and blossoms are paler in distant terrain, where the pack cannot tell the kind of tree. 春天和秋天，一整棵树是同一种颜色了。以前枝杈多的大树会被切成绿、粉、白几块，因为光影只能猜一片叶子长在哪棵树上。现在由 GTNH Lumen Fix 从树干顺着木头找到每一片叶子，再告诉光影。没装模组的话，小树是对的，大树还可能分成几块，只是边上没那么硬。花改成一朵一朵地开：惊蛰前后开始，清明最盛，立夏前落完，有的树早，有的晚。针叶树、棕榈和热带的树不再开花；超远视距里分不出是什么树，花画得淡一些。
- 321 options, one of them new. Your settings carry over. 共 321 个选项，新增 1 个，原有设置照常沿用。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Distant Horizons costs far fewer frames: 13 to 24% more frames per second with it on, and the same picture. It used to send all distant terrain in view to the graphics card, although nearby hills and trees often cover most of it. The mod now sorts the terrain into small tiles, finds the ones that are covered from the depth of the last few frames, and sends only the visible ones, and of those only the sides that face you. It also works with other shader packs that support Distant Horizons; Complementary Unbound, BSL and Photon were tried. Distance and detail now hardly change the frame rate; they mainly take video memory (see the README). 装着 Distant Horizons 时帧数高 13% 到 24%，画面不变。以前视野里的远景全都送给显卡，其实多半被近处的山和树挡着。现在模组把远处的地形分成小块，拿前几帧的深度查出哪些被挡住了，只送看得见的，而且只送朝着人的那几面。别的支持 Distant Horizons 的光影包也有效，试过 Complementary Unbound、BSL 和 Photon。看多远、画多细对帧数几乎没有影响了，主要占显存，见 README。

## 0.6

Update both files. The PBR pack is still 1.1. 两个文件都要换；PBR 材质包还是 1.1，已经是 1.1 的不用动。

**Shader pack / 光影包**

- The thin snow layer in snowy places looks like the pack's own snow now: same colour, drifts and footprints, and its edges spill a few pixels over the ground next to it instead of ending in a straight line. Snow blocks have the same colour. Only the look changes. Set by Vanilla snow appearance, on the Weather page; the thin layer needs Coloured lighting. 雪原上原版那层薄雪，现在和光影画的积雪一样：颜色、起伏、脚印都一致，边上往旁边的地面漫出去一点，不再是方方正正的一刀。雪块也是同样的颜色。改的只是外观。由“天气”页的“原版雪外观”控制，薄雪需启用“彩色光照”。
- Snow hangs over the edges of steps, walls and treetops in soft lumps and piles up a little at the foot of walls, both the thin snow of the game and the pack's own snow cover. Snow on leaves no longer shows the holes of the leaves. Needs Coloured lighting; turning Snow relief off turns it off too. 雪在台阶边、墙头、树冠边上一团团挂下来，墙脚也堆起一点，原版的薄雪和光影画的积雪都这样。盖在树叶上的雪不再漏着树叶的洞。需启用“彩色光照”，关闭“积雪立体效果”后不显示。
- The edge where snow meets bare ground is one clean line. It used to break up into crumbs, torn strips and tiny holes, worst around torches. Snow now lies in large, rounded patches, and its outermost pixels let a little of the ground show through. 雪地和露出来的地面之间，边是干净的一整条，不再碎成渣、撕成条、破出小洞（以前火把周围最明显）。雪一大片一大片地盖，最外沿的一小格像素薄薄的，透出一点地面。
- Clouds are drawn at full screen resolution and no longer blur a little more with every frame, so their edges are as crisp as the blocks around them, real clouds and block clouds alike. Cloud resolution, on the Clouds page, turns this back to half resolution to save a little graphics time. 云按整个屏幕的分辨率画，也不再一帧帧越叠越糊，真实的云和方块云的边都和周围的方块一样清楚。“云”页的“云层分辨率”可改回半分辨率，以降低显卡开销。
- Clouds billow: lumps keep rising out of a cloud, push outwards and dissolve at the edge, in real clouds and block clouds alike. Strength and direction (automatic, outward, inward, with or against the wind) are on the Clouds page. Single stray cubes are gone from the block-cloud sky. 云会翻涌了：鼓包不断从云里冒出来，往外推，到边上化开，写实云和方块云都有。强度和方向（自动、由内向外、由外向内、顺风、逆风）在“云”页。方块云的天上不再有零散的单个小方块。
- The small high clouds no longer look like popcorn scattered over the whole sky. They are thinner and softer, gather in banks that cover part of the sky and dissolve at the edges, and in the Dynamic sky they show up only once in a while. 最高处的小碎云不再像爆米花一样撒满整片天：薄一些、软一些，聚成一片一片的，只占一块天，边上慢慢化掉；“动态变化”里也只是偶尔才出现。
- Oil and other thick fluids (tar, creosote, blood, honey, milk, glue, slime, wet concrete, sludge and more) are no longer see-through. Their surface moves in broad, slow waves, mirrors what is around it and glints in thin, crisp lines; inside them you can see only a few blocks. 石油和别的浓稠液体（焦油、杂酚油、血、蜂蜜、牛奶、胶水、史莱姆、混凝土、污泥……）不再是透明的：起伏又大又慢，照得出周围的倒影，反光是又细又利落的亮条；人泡在里面只看得见两三格。
- Blocks with a dark outline, such as furnaces and machines, no longer look as if they were sitting inside a thin dark shell. The outline stays level where a wall ends; between two blocks it is still a groove. 熔炉、机器这类贴图带黑边的方块，不再像外面又套了一层壳：墙到头的地方黑边是平的，两个方块之间还是一道缝。
- Faster: drawing the ground, light, clouds, water and anti-aliasing takes less graphics time. The default style gains a few percent, the Pixel style 20 to 30% in clear weather. Only the ten to twenty seconds in which rain clouds gather or break up cost more than before, because clouds are now drawn at full resolution. Figures are in docs/testing.md. 更快：画地面、光照、云、水面和抗锯齿都省了显卡时间，默认风格快百分之几，像素风格晴天里快两三成。只有雨云聚拢、散开的那十几秒比以前费一些，因为云改成按整个屏幕的分辨率画了。具体数字在 docs/testing.zh-CN.md。
- Distant spruces and other evergreens no longer turn red in autumn and green again as you walk up to them. 远处的云杉等常绿树，秋天不再是远看发红、走近又变绿。
- Corners of snow, quartz and other very white blocks are less dark, and footprints in shaded snow are a calmer blue. 雪、石英这类很白的方块，角落没那么黑了；阴影里雪地上的脚印也没那么蓝。
- The ring that ice clouds draw around the moon is soft and faint instead of a hard circle, lily pads no longer turn white in winter, and snow sparkles less at night. 薄云在月亮周围画出的那一圈又淡又柔，不再是一个生硬的圆；冬天睡莲不再变白；夜里雪地上的亮点少一些。
- 320 options, four of them new. The settings menu uses standard terms throughout, and every description says what an option does, which way it goes, what it needs and what it costs. Nothing was moved or reset: your settings carry over. 共 320 个选项，新增 4 个。设置菜单统一改用规范术语，每项说明写明作用、取值方向、依赖的选项和性能开销。选项的位置和取值没有变，原有设置照常沿用。

**GTNH Lumen Fix (companion mod / 配套模组)**

- On a server, other players now leave footprints, send rings across the water and push plants aside, just like you and the animals. Before, the mod skipped them, which never showed in single player. Everyone who wants to see it needs the mod. 联机时，别的玩家也会留下脚印、荡开水波、让花草让路，和你自己、动物一样。以前漏掉了他们，单机看不出来。谁想看到，谁就要装。
- While the sun moves, the shadows of the terrain are redrawn at an even pace, ten times a second, instead of more than twenty times in uneven bursts. That means fewer slow frames and a few more frames per second; the shadows look the same. 太阳走动时，地形的影子改成均匀地一秒重画 10 遍，不再忽快忽慢地画二十多遍：突然变慢的帧少了，帧数也高一点，影子看上去一样。
- Names that are too long for their cell on the picture page of the presets are drawn a little smaller instead of being cut off. 带图的预设页上，放不下的名字缩小一点，不再截掉字母。
- The picture page of the presets and the notices for new solar terms use the same standard terms as the menu. 带图的预设页和节气提示，也改用和菜单一样的规范用语。

## 0.5

Update both files, and the PBR pack if you use it. 两个文件都要换，用着 PBR 材质包的话也一起换。

**Shader pack / 光影包**

- 316 options, up from 166. The ones people change most are gathered on the Popular page; the rest are sorted by what they do. New pages cover light and fog by time of day, lamps, the moon and stars, aurora, an extra planet, being underwater, glowing things, outlines and a retro screen. 选项从 166 个增加到 316 个。最常调的收在“热门”页，其余按用途分好页：早中晚的光和雾、灯和火把、月亮和星星、极光、多一颗行星、潜到水里、会发光的东西、描边、像素画面。
- Seasons can follow the 24 solar terms of the traditional Chinese calendar, day by day: leaves change colour, rain turns into snow in winter, days grow longer and shorter, and the sun stands higher or lower. Choose the hemisphere, the latitude and the length of the year. A line on screen announces each new term. Only what you see and hear changes: game time, mob spawning, sleeping and crops stay as they are. The page is called Seasons, and it is off by default. 四季可以跟着二十四节气一天天走：树叶换颜色，冬天下雪不下雨，白天有长有短，太阳有高有低。可以选南北半球、离赤道多远、一年有多长，换节气时屏幕上会说一声。只改看到和听到的，时间、刷怪、睡觉、庄稼都不动。在“季节和节气”页，默认不开。
- New Style presets. Pixel: clouds built from small blocks in the shapes of real clouds, a square sun, moon and stars, and shadows, torchlight, waves and reflections that line up with the pixels of the block textures. Realistic: colours like a photo, softer shadows, river-like water and a little haze in the distance. 新的“风格”预设。像素：照着真实的云的样子，用小方块堆成的云，方的太阳、月亮和星星，影子、火把光、水波和倒影都和贴图的像素对齐。现实：颜色像照片，影子更柔，水像真的河水，远处有一层薄薄的空气。
- Clouds look like the sky outside: lumpy, sunlit sides, soft shaded undersides that are darker where the cloud is thick, ragged edges. Real clouds and block clouds can also be chosen on their own. 云更像真的：晒到的一面一团一团的，底面有深有浅，厚的地方暗，边上是撕开的。真实的云和方块云也可以单独选。
- When rain stops, the clouds melt open around the sun and the whole sky draws back until it is clear; small clouds then grow back. When rain comes, the clouds already there swell and gather around the sun, join those closing in from the horizon, and swallow the sun last. Block clouds pop in and out cube by cube. It takes about ten seconds; two settings under Weather change the way and the speed. 雨停时，云从太阳那里化开一个口子，整片天往外退，先空出蓝天，小云再慢慢长回来；要下雨时，原来的云先鼓大、往太阳那边聚，和从天边压过来的连成一片，最后把太阳吞掉。方块云是一块块弹出来、缩回去。前后十来秒，“天气”页里可以换样子、换快慢。
- The sun is a clear disc instead of a white blur. 太阳是一个清楚的圆面，不再是一团白。
- Footprints: everyone who walks across snow or sand leaves them, animals too. The shape comes from each creature's own model: two square feet for players, four hooves for cows, three toes for chickens, eight points for spiders, and so on for creatures from any mod. They are real dents, lined up with the pixels of the block textures, and a little snow or sand flies up with each step. Walking leaves a shallow print that slopes in from the edge; jumping or falling stamps a deep one, and the ground around it sinks a little too. Heavy creatures press deeper, sneaking is lighter, and a path walked often wears into a shallow trench. Dropped items leave a small dent too. They crumble away over about ten minutes, and falling snow covers them within two or three. Needs GTNH Lumen Fix. 脚印：人和动物走过雪地、沙地都会留下脚印。形状从每种生物自己的模型上量来：玩家两只方脚，牛四只蹄子，鸡三个趾头，蜘蛛八个脚尖，哪个模组的生物都有。是真的陷下去，和贴图的格子对齐，踩下去还会溅起一点雪沫、沙子。走路只有浅浅一层，从边上往中间一点点深下去；跳下来、从高处摔下来才踩得出深坑，旁边也跟着塌一圈。重的踩得深些，潜行踩得浅，走得多的地方会踩成一条浅沟；东西掉在上面也会砸出小坑。十来分钟慢慢塌平，下着雪时两三分钟就盖掉。要装 GTNH Lumen Fix。
- Rings spread across the water around anyone swimming, wading or rowing, and where things fall in. Needs GTNH Lumen Fix. 人、动物、船在水里动，东西掉进水里，水面荡开一圈圈波纹。要装 GTNH Lumen Fix。
- Plants lean away from your feet as you walk through them, and from other players and animals if GTNH Lumen Fix is installed. 走过去的时候，脚边的花草会让开；装了 GTNH Lumen Fix，别的玩家和动物走过也一样。
- Snow on the ground has depth. Its edges stand above the ground and cast shadows, and the surface rolls gently along the wind, on snow blocks and snow layers too. It covers the ground within a minute or two, in clean patches instead of scattered dots, and stays for several minutes after it stops falling. Snow relief, on the Weather page, sets how strong this is. 积雪有了厚度：雪边比地面高出一截，会投下影子；雪面顺着风起伏，真的雪块、雪层也一样。下雪时一两分钟地面就白了，一片一片的，不再是零碎的小点；雪停了还会留好几分钟。强弱在“天气”页的“积雪凹凸”里调。
- Snow layers and snow blocks no longer turn black along the bottom of their shaded sides. 雪层、雪块背着太阳的那一面，贴着地的地方不再黑成一条线。
- Sandstorms blow through deserts and badlands while it rains elsewhere. 别处下雨时，沙漠和恶地会刮沙尘。
- Water takes on a little of the colour of the place it is in. 水的颜色会带一点当地的样子。
- Lava flows and glows more unevenly, and torchlight brings out the bumps on blocks. 岩浆会缓缓流动、有明有暗；火把的光照得出方块的凹凸。
- Snow, ice and sand sparkle near you in sunlight and moonlight. 太阳、月亮照着时，近处的雪、冰和沙子上有零星的闪光。
- The ever-changing sky no longer brings the wave and mammatus skies by itself; they are still in the presets, with finer folds overhead. “每天都不一样”不再自己出现波浪云和鼓包云，想看的在预设里选；头顶上也多了细皱纹。
- Ore specks of GregTech, GT++ and BartWorks ores were pitch black in caves when the only light was the torch in your hand. They are lit now, and so are glass, ice, particles and see-through items. 洞里只拿着火把时，格雷、GT++ 和 BartWorks 矿石的矿点是黑的，现在能照亮了；玻璃、冰、粒子和半透明的物品也一样。
- With glowing ores on, the specks of these ores glow, not the stone around them. 打开“矿石发光”时，这些矿石是矿点在亮，不再是周围的石头在亮。
- The light in your hand reaches into corners, and surfaces facing you are brighter than slanted ones, so bumps show up underground. 手里的光照得进墙角；正对着你的面亮、斜着的面暗，在地下也看得出凹凸。
- 3D textures no longer draw a thin raised rim along the outer edges of blocks, such as machines, brick furnaces and wall corners. 立体贴图不再在方块的外沿多画一圈立着的薄边（机器、砖炉、墙角最明显）。
- Sugar cane and bamboo bend as one tall plant and get brighter from the bottom up, instead of repeating the same shading on every block. 甘蔗和竹子整根一起弯、从下往上慢慢变亮，不再是每节各来一遍。
- No more grey rim around lily pads, and no green line along the bottom of grass blocks. 睡莲边上不再有一圈灰白，草方块的底边也不再漏出一条绿线。
- The small high clouds are sharp and never show the same patch twice; before, they were blurry overhead and the pattern repeated. The big low clouds have crisp, lumpy sides instead of looking out of focus. 高处的小云清楚了，也不再一遍遍重复同一块图案；低处的大云边缘清楚、身上一团一团的，不再像没对上焦。
- Torchlight is less orange, and your eyes get used to it underground: stone looks like stone instead of planks, and copper, tin, iron and gold ores can be told apart. 火把的光没那么橙，在地下待着眼睛还会适应：石头不再像木板，铜、锡、铁、金矿也分得清。
- The Vivid look no longer pushes strong colours over the edge: bronze stays bronze instead of turning red, grass is no longer neon, and dark blocks keep their detail. “鲜艳”不再把本来就艳的颜色推过头：青铜还是青铜色，不会变大红，草不再是荧光绿，深色方块的细节也还在。
- On open ground at night, colours in the dark fade and turn a little cool, the way your eyes see them, so torchlight looks warm against the moonlight and grass next to a torch is no longer neon green. Caves and rooms keep their colours, so ores look as they did. 露天的夜里，暗处的颜色变淡、微微偏冷，和人眼看到的一样：火把在月光里显得更暖，火把旁边的草不再是荧光绿。矿洞和屋里不变，矿石的颜色照旧。
- Sides facing away from the sun are brighter, by day and by night. 背着太阳的一面更亮，白天夜里都是。
- Torches, lanterns and other lamps glow by themselves in your hand, on the ground and in item frames. 火把、灯笼这类东西拿在手里、掉在地上、摆在展示框里，自己会发亮。
- Trees at the edge of the view distance fade over a shorter stretch, shore foam comes in patches, and water and plants no longer jump once an hour. 视距边上的树淡出得更干脆，岸边的水沫一团一团的，水面和花草不再每小时跳一下。
- Ice, glass and ores now lie in the shade of clouds like everything else. 云影现在也盖得住冰、玻璃和矿石。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Moves the sun, the shadows and the calendar for the seasons above, and turns winter rain into snow, without the sound of rain. Everything happens in your own client, so servers don't need it. 上面说的四季里，太阳、影子、日历由它来动，冬天的雨也由它换成雪，雨声跟着没了。都在你自己的客户端里，服务器不用装。
- Steps sound like snow where the shaders have covered the ground with it. 光影把地面画成雪地的地方，脚步声也是踩雪的。
- With a PBR pack, about 140 textures that are registered twice lost their material on one of the two blocks, vanilla dirt and Chisel marble among them. Both have it now. Works with any shader pack and any PBR pack. 用 PBR 材质包时，有一百四十来张登记了两次的贴图只有一份带材质，比如原版泥土、凿子模组的大理石；现在两份都有。换别的光影包、别的材质包也有效。

**PBR pack 1.1 / PBR 材质包 1.1**

- Dirt, gravel, sand and clay are lumpy: coarse grains on dirt and gravel, finer ones on sand, broad soft humps on clay. Sand and clay used to be almost flat. 泥土、沙砾、沙子、粘土有了高低：泥土和沙砾颗粒粗，沙子细，粘土是一片片缓缓的起伏。以前沙子和粘土几乎是平的。
- Stone, sandstone, terracotta, snow and grass are a little less flat too. 石头、砂岩、陶瓦、雪和草地的表面也多了一点起伏。

## 0.4

Not released on its own; everything here is part of 0.5. 没有单独发布，下面这些都包含在 0.5 里。

**Shader pack / 光影包**

- Clouds no longer slide by as fixed shapes. A simulated wind made of eight layers of moving eddies bends them, and they swell from the inside, tear at the edges, fade away and form again. It costs no extra frame time. 云不再是一个形状整块平移：用八层移动的旋涡模拟风，云会被吹歪，会从里往外鼓、边上撕开、慢慢散掉，再长出新的。帧数不受影响。
- Far fewer cirrus streaks, and they follow the wind instead of covering the whole sky in crossing lines. 高处的丝带云少了很多，顺着风弯，不再满天交叉。
- Lenticular (saucer) clouds no longer turn up on their own; choose them in the presets or with their slider. 飞碟云不再自己出现，想看可以选预设或拉滑条。
- Night clouds pick up the blue of the sky instead of looking like black smoke. 夜里的云映着天空的蓝，不再像一团黑烟。
- Raindrops on water and ground are drawn in 1/16-block pixels, each with its own size, speed and gaps; the bright blue splash squares are gone. 雨点打在水面和地上改成像素风，一格是方块的 1/16，每一滴的大小、快慢、缺口都不同；溅起来的深蓝色小方块没有了。
- No sun glitter on water, metal or smooth blocks while rain clouds cover the sun. 雨云盖住太阳时，水面、金属和光滑的方块上不再有太阳的亮光。
- The lake bed bends with the large waves only, so its blocks no longer look torn. 水底只跟着大波浪晃，方块边缘不再像撕开的纸。
- Stars no longer shine through the dark side of the moon. 月亮没亮的那半边，不再透出后面的星星。

**GTNH Lumen Fix (companion mod / 配套模组)**

- Shadows of creatures and special machines are refreshed about 60 times a second instead of 125, which halves their cost. 生物和特殊机器的影子每秒更新六十来次，原来是一百多次，开销减半。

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
