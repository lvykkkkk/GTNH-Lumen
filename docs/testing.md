# Testing

**English** | [简体中文](testing.zh-CN.md)

[Back to the README](../README.md)

RTX 3060 (laptop), 2560×1440, render distance 10, GTNH 2.9.3 in single player. Your frame rates will differ, but the gaps between the columns should be a useful guide.

The first two sections are for version 0.3. The others were measured with 0.2 unless they say otherwise.

## Compared with shaders off

The same four places, averages while turning the camera:

| Place | Shaders off | Fast | Balanced (default) | Beauty | Extreme | Ultimate |
|---|---|---|---|---|---|---|
| Village | 651 | 265 | 244 | 228 | 211 | 101 |
| Base, day | 779 | 283 | 257 | 241 | 226 | 101 |
| Flower field | 767 | 266 | 240 | 236 | 214 | 100 |
| Lake | 588 | 248 | 230 | 216 | 204 | 100 |

With the PBR pack installed, Extreme stays within 5% of these numbers and uses about 0.6 GB more video memory.

**Compared with 0.2,** measured again in the same session:

| Place | 0.2 Balanced | 0.3 Balanced | 0.2 Extreme | 0.3 Extreme |
|---|---|---|---|---|
| Village | 263 | 244 | 232 | 211 |
| Base, day | 284 | 257 | 256 | 226 |
| Flower field | 262 | 240 | 243 | 214 |
| Lake | 253 | 230 | 226 | 204 |

0.3 is 7 to 12% slower. That pays for the new clouds and for 3D textures that reach further. Both tables were measured before the weather system was added; with it, clear weather is about 3% slower again. While thunderstorms or lenticular clouds are in the sky, it can lose about 5% more. A laptop card that runs hot lowers its own power, and then all of these numbers drop by about 10%.

## In rain and snow

Extreme, average frame rates. These were measured separately, while another program was using the graphics card too, so they are about 10% lower than the tables above. Only compare them with each other:

| Place | Clear | Light rain or snow | Heavy rain or snow | Thunderstorm |
|---|---|---|---|---|
| Lake (rain) | 171 | 158 | 148 | 147 |
| Snowy hills (snow) | 185 | 175 | 169 | not measured |

Most of the cost is drawing the streaks and snowflakes. Without shaders, rain at the same lake also dropped the frame rate, from 690 to about 480.

## With and without GTNH Lumen Fix

| Place | Balanced, with | Balanced, without | Extreme, with | Extreme, without |
|---|---|---|---|---|
| Village | 256 | 180 | 227 | 138 |
| Base, day | 268 | 216 | 247 | 166 |
| Flower field | 261 | 195 | 234 | 147 |
| Lake | 249 | 174 | 224 | 114 |

The two "without" columns were measured with 0.1, before 3D textures were added, so the real gap is a little larger.

## A factory full of machines

890 machines from GregTech, AE2 and 113 other mods, filled with items and liquids, with the GregTech machines running:

| Place | Shaders off | Fast | Balanced (default) | Extreme |
|---|---|---|---|---|
| Looking over the whole hall, all 890 in view | 108 | 85 | 78 | 75 |
| Only the rows of GregTech machines | 676 | not measured | 207 | 190 |

GregTech machines are cheap to draw. The cost comes from animated blocks, which the processor draws one at a time, with or without shaders.

## Other places

Extreme:

| Base, night | Base, rain | Forest | Night sky | Nether |
|---|---|---|---|---|
| 244 | 214 | 252 | 346 | 346 |

## Starting the game with shaders on

In 0.1, starting the game with shaders already on made the whole session slower, even after turning them off. GTNH Lumen Fix 0.2 fixes this:

| Balanced, village | fps |
|---|---|
| Before | 221 |
| After | 257 |

## Which settings cost the most

At the lake, starting from the default settings at 242 fps:

| Change | fps |
|---|---|
| Anti-aliasing off | 273 |
| Sun and moon shadows off | 286 |
| Both off | 335 |
| Depth of field on | 192 |

Turning off volumetric clouds, light shafts, water reflections, coloured light or caustics on their own makes no clear difference.

## With Distant Horizons

Measured with 0.1, using the settings recommended in the README and a normal render distance of 8:

| Quality | Village | Lake | Flower field |
|---|---|---|---|
| Extreme | 196 | 183 | 207 |
| Beauty | 205 | 191 | 219 |
| Balanced | 216 | 202 | 230 |

## With the frame rate capped at 60

| | GPU load | GPU power |
|---|---|---|
| Shaders off | 10% | 27 W |
| Default settings | 26% | 37 W |

## Video memory

Extra use compared with shaders off, at the same place:

| Fast | Balanced (default) | Beauty | Extreme |
|---|---|---|---|
| 0.4 GB | 0.5 GB | 0.7 GB | 0.9 GB |

Higher resolutions need more. Selecting the pack for the first time took about 4 seconds to compile, and less than 1 second after that.

## Brightness at night and in caves

Average brightness of the lower half of the picture, out of 255, with no lamps around:

| | Shaders off | Default settings | Night brightness at its lowest |
|---|---|---|---|
| Outdoors at midnight | 0 | 24 | 11 |
| Closed cave | 0 | 9 | not affected |

## What was checked

Flicker, settings and weather were checked with 0.3, the rest with the two earlier versions.

- **Blocks:** 3,990 kinds, compared one by one with shaders on and off.
- **Machines:** the 890 in the factory above, looked at while filled and running.
- **Items in hand:** all 12,541 photographed and compared by a script; the 160 that differed most were then checked by eye.
- **Creatures, projectiles and vehicles:** 781 kinds, every picture checked.
- **Armour:** 160 sets, compared while worn.
- **Particles:** 158 of 224 kinds; the rest only appear in special situations.
- **Flicker:** bursts of frames from 25 scenes, searched for anything that blinks.
- **Settings:** every value of every setting was compiled, and every setting was looked at in the game. For the four weather settings added last (Rain intensity, Rain streaks and snowflakes, Lightning flashes, Snow cover), two or three values each.
- **Weather:** light rain, heavy rain, thunderstorms, snow and the time after rain, at the lake, in the village, in snowy hills and in the Twilight Forest, by day and at night, and from above the rain clouds. How the clouds gather and break up was recorded and watched as video. It was also looked at without GTNH Lumen Fix.
- **Worlds:** 52 of the 55 that GTNH registers, compared by day and at midnight. They include 33 planets and moons, 3 asteroid belts, 4 gas giants (no ground, so only the sky), the Nether, End, Twilight Forest and Underdark.

## What was not checked

- Guide lines and markers that about forty mods draw in the world. Only the GregTech wrench grid and the block outline were checked.
- AMD and Intel graphics.
- Playing on a server.
- Weather on a server, and rain and snow with Distant Horizons. For the delay and loudness of thunder only the calculated numbers were checked, not the sound itself.
- Space stations and personal dimensions, and three worlds that could not be entered: the Spectre World, the Spirit World and the Outer Lands.
- Angelica's experimental SDL_GPU backend.
