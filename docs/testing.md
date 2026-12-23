# Testing

**English** | [简体中文](testing.zh-CN.md)

[Back to the README](../README.md)

Results for version 0.1: RTX 3060 (laptop), 2560×1440, render distance 10, GTNH 2.9.3 in single player. Your frame rates will differ, but the gaps between the columns should be a useful guide.

## Compared with shaders off

The same four places, averages while turning the camera:

| Place | Shaders off | Fast | Balanced (default) | Beauty | Extreme |
|---|---|---|---|---|---|
| Village | 632 | 266 | 264 | 251 | 241 |
| Base, day | 737 | 293 | 288 | 273 | 254 |
| Flower field | 718 | 274 | 272 | 256 | 244 |
| Lake | 631 | 252 | 249 | 234 | 219 |

Fast and Balanced run at nearly the same speed. Fast only uses a little less video memory.

## With and without GTNH Lumen Fix

| Place | Balanced, with | Balanced, without | Extreme, with | Extreme, without |
|---|---|---|---|---|
| Village | 264 | 180 | 241 | 138 |
| Base, day | 288 | 216 | 254 | 166 |
| Flower field | 272 | 195 | 244 | 147 |
| Lake | 249 | 174 | 219 | 114 |

## Which settings cost the most

At the lake, starting from the default settings at 242 fps:

| Change | fps |
|---|---|
| Anti-aliasing off | 273 |
| Sun and moon shadows off | 286 |
| Both off | 335 |
| Depth of field on | 192 |

Turning off volumetric clouds, light shafts, water reflections, coloured light or caustics on their own makes no clear difference.

## After a long session

Measured after running for a long time, with the graphics card at its hottest. Frame rates are somewhat lower than above:

| Place | Extreme | Balanced |
|---|---|---|
| Village | 205 | 228 |
| Base, day / rain | 225 / 208 | 262 / 225 |
| Flower field | 219 | 240 |
| Lake | 216 | 241 |
| Night sky with aurora | 288 | 331 |
| Nether / End / Twilight Forest | 311 / 310 / 222 | not measured |

With Distant Horizons, using the settings recommended in the README and a normal render distance of 8:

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

- **Blocks:** 3,990 kinds, compared one by one with shaders on and off.
- **Items in hand:** 206 of more than 11,000, plus 18 items that have their own special effects.
- **Settings:** every value of every setting was compiled, and every setting was looked at in the game.
- **Worlds:** 52 of the 55 that GTNH registers, compared by day and at midnight. They include 33 planets and moons, 3 asteroid belts, 4 gas giants (no ground, so only the sky), the Nether, End, Twilight Forest and Underdark.

## What was not checked

- AMD and Intel graphics.
- Playing on a server.
- Space stations and personal dimensions, and three worlds that could not be entered: the Spectre World, the Spirit World and the Outer Lands.
- Angelica's experimental SDL_GPU backend.
