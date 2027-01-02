# Third-party notices / 第三方说明

GTNH-Lumen ships no code, textures or jars from Minecraft, GT New Horizons, Angelica or any other shader pack.
本仓库不包含 Minecraft、GT New Horizons、Angelica 或其他光影包的代码、贴图与 jar。

The optional PBR pack on the release page is calculated from the block textures of Minecraft and 115 mods. It contains none of those textures and is not covered by the MIT licence: see [docs/pbr-credits.md](docs/pbr-credits.md).
发布页上可选的 PBR 材质包由程序根据 Minecraft 原版与 115 个模组的方块贴图计算生成，不含这些贴图本身，也不在 MIT 许可证范围内，见 [docs/pbr-credits.md](docs/pbr-credits.md)。

## Included code / 直接使用的代码

`hash12` in `shaders/lib/common.glsl` is from [Hash without Sine](https://www.shadertoy.com/view/4djSRW) by David Hoskins:
`shaders/lib/common.glsl` 中的 `hash12` 来自 David Hoskins 的 [Hash without Sine](https://www.shadertoy.com/view/4djSRW)：

```
Copyright (c)2014 David Hoskins.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Published methods / 采用的公开方法

These were implemented from their published descriptions. 以下内容依据公开发表的方法自行编写。

| Where / 用途 | Method / 方法 |
|---|---|
| Tone curve / 明暗曲线, `program/final.fsh` | Krzysztof Narkowicz, *ACES Filmic Tone Mapping Curve*, 2016 |
| Per-pixel noise / 每像素噪声, `lib/common.glsl` | Jorge Jimenez, *Next Generation Post Processing in Call of Duty: Advanced Warfare*, SIGGRAPH 2014 |
| Air mass / 大气厚度, `lib/atmosphere.glsl` | Christian Schüler, *An Approximation to the Chapman Grazing-Incidence Function for Atmospheric Scattering*, GPU Pro 3, 2012 |
| Normal packing / 法线打包, `lib/common.glsl` | Cigolle et al., *A Survey of Efficient Representations for Independent Unit Vectors*, JCGT 2014 |
| sRGB to linear / 颜色换算, `lib/common.glsl` | Ian Taylor, *sRGB Approximations for HLSL*, 2012 |
| History sampling / 读取上一帧, `program/taa.fsh` | Jorge Jimenez, *Filmic SMAA*, SIGGRAPH 2016 |
| History clipping / 判断上一帧是否可信, `program/taa.fsh` | Marco Salvi, *An Excursion in Temporal Supersampling*, GDC 2016 |
| Wide-angle correction / 矫正广角变形, `lib/camera.glsl` | Sharpless, Postle and German, *Pannini: A New Projection for Rendering Wide Angle Perspective Images*, Computational Aesthetics 2010 |
| Colour blindness aid / 色弱辅助, `lib/grade.glsl` | Based on the confusion lines in Viénot, Brettel and Mollon, *Digital Video Colourmaps for Checking the Legibility of Displays by Dichromats*, Color Research & Application 1999 |
| Sharpening / 锐化, `program/final.fsh` | AMD FidelityFX Contrast Adaptive Sharpening, 2019 |
| Walking through voxels / 逐格步进, `program/half.fsh` | Amanatides and Woo, *A Fast Voxel Traversal Algorithm for Ray Tracing*, Eurographics 1987 |

## Used at run time / 运行时依赖

Not included here; GTNH Lumen Fix is compiled against them. 本仓库不包含以下内容，GTNH Lumen Fix 在编译与运行时使用：
[Angelica](https://github.com/GTNewHorizons/Angelica) (LGPL-3.0, with code from Iris), [GTNHLib](https://github.com/GTNewHorizons/GTNHLib), [UniMixins](https://github.com/LegacyModdingMC/UniMixins), Minecraft Forge.
