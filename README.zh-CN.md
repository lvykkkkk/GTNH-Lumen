# GTNH-Lumen

[English](README.md) | **简体中文**

给 [GT New Horizons](https://www.gtnewhorizons.com/)（Minecraft 1.7.10 + Angelica）从头写的光影包，配套一个客户端模组 **GTNH Lumen Fix**：开着光影时帧数更高，自带特效的物品和机器也能正常显示。

| | |
|---|---|
| ![日落](docs/images/sunset.jpg) | ![清晨的树林](docs/images/forest.jpg) |
| ![夜里的极光](docs/images/night.jpg) | ![阳光穿过染色玻璃](docs/images/stained-glass.jpg) |

[效果](#效果) | [安装](#安装) | [对游戏的影响](#对游戏的影响) | [怎么调](#怎么调) | [GTNH Lumen Fix](#gtnh-lumen-fix) | [超远视距](#超远视距) | [常见问题](#常见问题) | [自己打包](#自己打包)

> **0.1 是早期版本。** 实测帧数、查过和没查过什么，见[测试说明](docs/testing.zh-CN.md)。
>
> **代码和说明由 AI（Claude Opus 5.6）编写，** 要做成什么样、效果过不过关，由人决定。
>
> 这是玩家自己做的项目，和 GTNH 团队、Mojang 没有关系。

## 效果

同一个地方，左边不开光影，右边开。右边是默认设置，没有调过：

| 不开光影 | GTNH-Lumen |
|---|---|
| ![湖边，不开光影](docs/images/compare/lake-off.jpg) | ![湖边，开光影](docs/images/compare/lake-on.jpg) |
| ![村子，不开光影](docs/images/compare/village-off.jpg) | ![村子，开光影](docs/images/compare/village-on.jpg) |
| ![日落，不开光影](docs/images/compare/sunset-off.jpg) | ![日落，开光影](docs/images/compare/sunset-on.jpg) |

其他星球：

| 土卫二，天上是土星 | 土卫六的夜晚 |
|---|---|
| ![土卫二](docs/images/planets/enceladus.jpg) | ![土卫六](docs/images/planets/titan.jpg) |
| **荷鲁斯，巨大的太阳** | **火星日落** |
| ![荷鲁斯](docs/images/planets/horus.jpg) | ![火星](docs/images/planets/mars.jpg) |

- **天空：** 立体的云、羽毛状的高空薄云、晚霞、银河、极光、流星、彩虹。
- **光线：** 光柱按真实的遮挡来算，树叶、窗户和云的缝隙里都会透下光来。阳光穿过染色玻璃，会染上玻璃的颜色。
- **灯光：** 颜色取自每盏灯自己的贴图，模组的灯也算。
- **水和雨：** 水有倒影、折射和水底光纹。下雨时地面会湿、会积水。
- **GTNH 的方块：** 4293 种里有 1418 种单独归了类（植物、树叶、灯、熔融金属、机器外壳、矿石、金属块……），各有各的质感。其余的按普通方块画，会发光的会自己发光。
- **GTNH 的物品和机器：** 宇宙素、鸿蒙之眼这类自带特效的，颜色也对（要装 GTNH Lumen Fix）。
- **各个维度：** 主世界、下界、末地、暮色森林各有自己的天空和光线。四十个星球和小行星带逐个看过：天上的土星、金星的浓雾、冥王星昏暗的白天，都跟着模组的设定走。
- **随你调：** 145 个设置，每一项都有说明，另有十种一键切换的风格。各个维度还能单独调。

## 安装

**先看能不能用：**

- GTNH 2.9.3 的客户端。光影要靠 Angelica 运行，整合包里已经有了，不用另外装。别的版本没有试过。
- 显卡支持 OpenGL 4.3，近十年的独立显卡基本都行。macOS 只到 4.1，用不了。

**步骤：**

1. 到 [Releases](../../releases) 下载资产里的两个文件，都不用解压。别下 Source code，那是源码。

   | 文件 | 放到哪里 |
   |---|---|
   | `GTNH-Lumen-Shaders-0.1.zip`，光影包 | `.minecraft/shaderpacks` |
   | `gtnh-lumen-fix-0.1.jar`，模组 GTNH Lumen Fix | `.minecraft/mods` |

   zip 的名字要以 `GTNH-Lumen` 开头，GTNH Lumen Fix 靠它认出这个光影，改成别的就不会提速了。

   不知道文件夹在哪：进游戏按 Esc，依次点“选项”“视频设置”“光影包”，再点“打开光影包文件夹”，打开的就是 `shaderpacks`，`mods` 在它旁边。
2. 重开游戏，模组要重开才会生效。
3. 进存档，按 Esc，依次点“选项”“视频设置”“光影包”，选中 `GTNH-Lumen-Shaders-0.1.zip`，点“应用”。等几秒，天上的云变成立体的，就装好了。

只装光影包也能用，但少了 GTNH Lumen Fix，帧数会低三到四成，有些物品和机器的特效也不对，所以建议两个都装。

想随时开关对比：“选项”“控制”里找到“Iris 按键绑定”，给“切换光影”设一个键。

**升级：** 先删掉旧的 jar 再放新的，两个版本同时在，游戏会启动失败。你的设置存在 `shaderpacks` 里和 zip 同名的 `.txt` 文件，把它改成新 zip 的名字，设置就能留下来。

**整合包换到新版：** 把 `shaderpacks` 文件夹和 `gtnh-lumen-fix-0.1.jar` 一起搬过去。

**卸载：** 删掉这两个文件。

## 对游戏的影响

| 方面 | 影响 |
|---|---|
| 帧数 | 会降。不开光影能跑几百帧的，默认画质大约剩四成，极致约三成半；显卡越弱，降得越多。**GTNH Lumen Fix 最好一起装**：不装的话，默认画质还要再少三成，极致再少四成。见[实测帧数](docs/testing.zh-CN.md) |
| 显存和内存 | 2K 屏上，默认画质多占约 0.5 GB 显存，极致约 0.9 GB。内存几乎不变，不用给游戏多分 |
| 发热和风扇 | 不限帧数的话，显卡会一直满载。嫌热、嫌吵，就在视频设置里把最大帧率限到 60，实测显卡只用两三成 |
| 夜里和矿洞 | **比原来好认路。** 整合包自带的 Darkerer 会让没有光的地方全黑；开了光影，夜里能借月光看清地面，矿洞里也能看出一点轮廓。想留住原来的难度，把“洞里最低亮度”调到 0，“夜晚亮度”调到最低 |
| 切换光影 | 第一次选中要等几秒，期间画面会停住 |
| 存档 | 不改动。删掉两个文件，就和装之前一样 |
| 服务器和别的玩家 | 只改你自己看到的画面。服务器不用装，别人也不用装 |
| 刷怪和机器 | 不变。光照等级、刷怪、机器运行都和原来一样 |
| 原版的画面设置 | 开着光影时，原版的云、四角变暗和水下贴图会关掉，换成光影自己的 |
| 别的光影包 | 可以放在一起，随时换。GTNH Lumen Fix 能帮它们修好几处显示错误，见[下面的表](#gtnh-lumen-fix) |

## 怎么调

同一个界面点“光影包设置”。鼠标停在任何一项上，下面会说明它是干什么的。不用一项项看，按顺序试就行：

**1. 选画质。** 最上面的“配置文件”有流畅、均衡（默认）、精美、极致四档，只管精细程度，不改风格。装了 GTNH Lumen Fix 的话，帧数差得不多：极致只比默认慢一成左右，显卡不太弱就可以直接用极致。

**2. 换画面风格。** 首页的“画面风格”点一下换一种，颜色、对比、雾和光晕一起变：

![十种画面风格](docs/images/looks.zh.jpg)

**3. 按想要的效果搭配几项：**

| 想要 | 调哪几项 |
|---|---|
| 电影感 | 画面风格“胶片”，景深“只虚化远处”，电影黑边 2.35:1 |
| 清晨湖边的薄雾 | 低处的薄雾 100%，光柱强度 200% |
| 满天星空 | 星星亮度 200%，银河亮度 200%，极光“每晚”，流星“经常” |
| 童话感 | 画面风格“梦幻”，低处的薄雾 50%，水的颜色“热带浅蓝” |
| 夜里、矿洞看得清 | 夜晚亮度 200%，洞里最低亮度 200%，暗部 +50，打开“矿石发光” |
| 血月 | 月光颜色“血月”，夜晚亮度 200%，月亮大小 300% |

**4. 单独调某个维度。** “各个维度”里，下界、末地、暮色森林、星球和太空各有一页，可以单独选风格，调亮度和雾，不影响主世界。

调乱了，按住 Shift 点右上角的“重置”。“重置”旁边的两个小按钮可以把设置存成文件、再读回来，方便换电脑或者发给别人。

## GTNH Lumen Fix

光影包只能决定画面怎么画，改不了游戏代码。Angelica 和个别模组本身的毛病，要靠模组来修，GTNH Lumen Fix 就是干这个的。下面是同样的六件物品，都开着光影：

| 没装 GTNH Lumen Fix | 装了 GTNH Lumen Fix |
|---|---|
| ![没装 GTNH Lumen Fix：两件变成白影，三件的星空特效没了](docs/images/compare/mod-off.jpg) | ![装了 GTNH Lumen Fix：都正常](docs/images/compare/mod-on.jpg) |

| 修了什么 | 对别的光影包也有效吗 |
|---|---|
| 影子图每帧重画、画布反复切换，白白浪费时间。修好以后，默认画质快四成，极致快七成 | 只对 GTNH-Lumen 有效 |
| 宇宙素、鸿蒙之眼、反物质这类自带特效的物品和机器，特效没了或者颜色不对 | 有效 |
| 凝聚态单元这类物品变成一团白 | 有效 |
| 潜到水里，画面蒙一层灰格子 | 有效，前提是光影包声明了不要这层 |
| 诸神之锻炉这类大型机器的光环、光束变成一片灰黑 | 只对 GTNH-Lumen 有效 |
| 装了 Distant Horizons，附近有 Random Things 的青金石灯就闪退 | 和光影无关，一直有效 |

它不联网，不读写文件，也不碰存档。哪一项和你的 Angelica 版本对不上，那一项会自动停用。启用了哪几项，在 `logs/fml-client-latest.log` 里搜 `GTNH Lumen Fix` 能看到。

## 超远视距

![两千格外的山](docs/images/distant-horizons.jpg)

想看到两千格外的山，可以加装 Distant Horizons。装上 [GTNH 团队维护的版本](https://github.com/GTNewHorizons/DistantHorizons/releases)（测的是 3.4.1.1）就能用，远处的地形和水会有和近处一样的光照、云影、雾和倒影。

- **一定要同时装 GTNH Lumen Fix**，不然碰到青金石灯会直接闪退，连崩溃报告都没有。
- 它很吃内存。16 GB 内存的电脑，建议在 `config/DistantHorizons.toml` 里改这几项，并给游戏分 6 GB：

  | 设置 | 改成 |
  |---|---|
  | `lodChunkRenderDistanceRadius` | `128` |
  | `horizontalQuality` | `"LOW"` |
  | `numberOfThreads` | `4` |
  | `enableCloudRendering` | `false`（光影有自己的云） |

## 常见问题

| 现象 | 怎么办 |
|---|---|
| 启动失败，提示模组重复 | `mods` 里有两个版本的 GTNH Lumen Fix，删掉旧的 |
| 帧数低得不正常 | 关掉 Windows 的节能模式。用 Sunshine、Apollo 串流的，把“在 DXGI 基础上呈现 OpenGL/Vulkan”关掉，实测它会让帧数少将近一半 |
| 帧数还是不够 | 先看 GTNH Lumen Fix 装了没有，再关掉“景深”。还不够，就关“抗锯齿”和“太阳和月亮的影子”，两样一起关能快三成多。换画质档作用不大：极致比默认慢一成左右，流畅和默认差不多快 |
| 太亮或者太暗 | 调“画面亮度”。只嫌夜里或矿洞暗，调“夜晚亮度”和“洞里最低亮度” |
| 画面有点糊 | 调高“锐化” |
| 列表里没有 GTNH-Lumen | zip 要直接放在 `shaderpacks` 里。放好后重新打开光影包界面 |
| 某个物品或机器显示不对 | 先看 GTNH Lumen Fix 装了没有。装了还不对，请提 issue |
| 一直卡在加载光影 | 重开游戏。自己改过光影文件的话，多半是写错了：Angelica 碰到读不懂的代码不报错，会一直卡着，先跑下面的 `parse.py` |

**提 issue 时请写上：** GTNH 版本、显卡型号、用的画质档、是哪个物品或地方，附上截图和 `logs/fml-client-latest.log`。日志里可能有你的电脑用户名，介意的话先删掉再发。

## 已知的限制

- AMD 和 Intel 显卡、连服务器玩，都还没有测过。
- 流畅和均衡两档里，别的生物没有长影子。想要就用精美或极致，或者单独打开“生物的影子”。
- 立体云只有主世界有。原版在少数几个星球上也有方块云，开着光影时看不到。
- 整合包更新后，新加的方块按普通方块画，能正常显示，只是没有专门的质感。

## 自己打包

只要 Python 3.10 以上：

```
python tools/build.py
```

连 GTNH Lumen Fix 一起打，还要 JDK 21 和一个 GTNH 实例（编译时要用里面的模组）：

```
python tools/build.py --game "GTNH 的 .minecraft 文件夹"
```

成品在 `dist/`。改完着色器，打包前先检查一遍：

```
pip install -r tools/requirements.txt
python tools/check.py quick
python tools/parse.py --game "GTNH 的 .minecraft 文件夹"
```

| 路径 | 内容 |
|---|---|
| `shaders/program`、`shaders/lib` | 着色器，和公用的部分 |
| `shaders/world0`、`world-1`…… | 各维度的入口，由 `build.py` 生成，不要手改 |
| `tools/options.py` | 全部设置只在这里写一次：名字、说明、可选的值、默认值 |
| `tools/blockmap.py` | 把方块归类，写出 `block.properties`。数据在 `blocks.tsv` |
| `mod/src` | GTNH Lumen Fix 的源码。`mod/stubs` 是编译时顶替游戏本体的空壳 |

代码注释是中文的。

## 许可证

[MIT](LICENSE)：可以随便用、改、再发布，保留许可证就行。用到的第三方代码和公开方法见 [THIRD_PARTY.md](THIRD_PARTY.md)。
