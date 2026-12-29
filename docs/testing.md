# Testing

**English** | [简体中文](testing.zh-CN.md)

[Back to the README](../README.md)

RTX 3060 (laptop), 2560×1440, render distance 10, GTNH 2.9.3 in single player. Your frame rates will differ, but the gaps between the columns should be a useful guide.

The first two sections are for version 0.3, with 0.4, 0.5, 0.6, 0.8 and 0.8.1 compared at the end of the first (0.4 was never released on its own). The tables were measured at different times, so only compare numbers within one table. The others were measured with 0.2 unless they say otherwise.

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

0.3 is 7 to 12% slower. That pays for the new clouds and for parallax mapping that reaches further. Both tables were measured before the weather system was added; with it, clear weather is about 3% slower again. While thunderstorms or lenticular clouds are in the sky, it can lose about 5% more. A laptop card that runs hot lowers its own power, and then all of these numbers drop by about 10%.

**0.4 compared with 0.3.** 0.4 redoes the clouds but works out the costly part one sixteenth at a time, so it is not slower. Same riverside base, Extreme with the PBR pack, measured in turn in one session:

| Scene | 0.3 | 0.4 |
|---|---|---|
| Day | 206 | 216 |
| Looking up at the sky | 246 | 263 |
| Rain | 170 | 169 |
| Night | 183 | 190 |

**0.5 against 0.4.** Clouds in 0.5 have lumpy detail and shaded undersides. Working out only a quarter to an eighth of the sky each frame wins most of that back; 0.5 is still 3 to 10% slower. Same riverside base, Extreme with the PBR pack, measured in turns:

| Scene | 0.4 | 0.5 |
|---|---|---|
| Day | 196 | 178 |
| Looking up at the sky | 231 | 216 |
| Rain | 153 | 138 |
| Night | 185 | 180 |

While the weather turns, about ten seconds, the moving part of the sky is worked out every frame, and 180 fps drops to between 135 and 150. It comes back right after, with no stutter in between (slowest frame 14 ms).

In 0.5 the block clouds of the **Pixel style** cost a little more than the real ones. Seasons that follow the calendar cost a few percent (measured on the first day of spring, with thin snow on the ground):

| Scene | Default | Pixel style | Seasons on |
|---|---|---|---|
| Day | 178 | 164 | 166 |
| Looking up at the sky | 216 | 186 | 201 |

**0.6 against 0.5.** Same riverside base, Extreme with the PBR pack, both with GTNH Lumen Fix 0.6, measured alternately. The Pixel style gains the most, because its block clouds are now looked up in a table instead of being worked out again for every pixel:

| Scene | 0.5 | 0.6 | 0.5, Pixel style | 0.6, Pixel style |
|---|---|---|---|---|
| Day | 180 | 190 | 165 | 198 |
| Looking up at the sky | 215 | 217 | 177 | 231 |
| Rain | 142 | 145 | not measured | not measured |
| Night | 187 | 195 | not measured | not measured |

The ten to twenty seconds in which rain clouds gather or break up cost more than in 0.5, because clouds are now drawn at full screen resolution: right after a shower at night, 150 fps became 131.

In all of these tables the time of day stood still. When the sun moves, Angelica redraws the shadows of the whole terrain more than twenty times a second, in uneven bursts. GTNH Lumen Fix 0.6 evens that out to ten: in a forest, 163 fps became 169, and only half as many frames are held up by it.

**0.8 against 0.7.** Block clouds are now drawn anew in every frame, so their edges no longer smear. With Distant Horizons on and a hand-tuned set of options that is heavier than the default, measured while looking around. The figures are the time the graphics card needs for one frame; lower is better:

| Scene | 0.7, block clouds | 0.8, block clouds | 0.8, misty blocks |
|---|---|---|---|
| Forest | 5.96 ms | 6.13 ms | 5.92 ms |
| Village | 6.23 ms | 6.34 ms | 6.14 ms |
| Riverside at night | 6.72 ms | 6.90 ms | 6.66 ms |
| Looking up at the sky | 4.52 ms | 4.94 ms | 4.85 ms |

Realistic clouds are drawn in a new way. Same options and method, measured on another occasion:

| Scene | 0.7, realistic | 0.8, realistic |
|---|---|---|
| At home, by day | 5.92 ms | 5.83 ms |
| Looking up at the sky | 4.91 ms | 4.89 ms |
| Forest | 6.43 ms | 6.20 ms |
| At home, at night | 6.74 ms | 7.02 ms |
| Rain | 7.78 ms | 8.60 ms |

In fair weather there is little difference; rain is about a tenth slower, because rain clouds now have depth and an uneven underside. The ten seconds or so in which the clouds break up after rain cost the most: at the lake, looking up, a frame goes from 4.9 ms to 6.7 ms at most and then returns.

**0.8.1 against 0.8.** With Distant Horizons there is one more step: working out where distant mountains block the sun. Same options as in the tables above, the two versions measured in turn:

| Scene | 0.8 | 0.8.1 |
|---|---|---|
| At home, by day | 5.78 ms | 5.90 ms |
| Looking up at the sky | 4.89 ms | 5.05 ms |
| Forest | 6.17 ms | 6.27 ms |
| At home, at dusk | 6.39 ms | 6.50 ms |
| On a height at sunset, looking at far mountains | 6.11 ms | 6.31 ms |
| At home, at night | 7.00 ms | 7.22 ms |
| Rain | 8.57 ms | 8.90 ms |

That is 2 to 4% more. With Mountain shade set to 0, the two evening scenes were as fast as in 0.8; without Distant Horizons the step is left out altogether.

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

The two "without" columns were measured with 0.1, before parallax mapping was added, so the real gap is a little larger.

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
| Real-time shadows off | 286 |
| Both off | 335 |
| Depth of field on | 192 |

Turning off volumetric clouds, volumetric light, water reflections, coloured lighting or caustics on their own makes no clear difference.

## With Distant Horizons

Measured with 0.7 at 2560×1440, with a render distance of 10, Distant Horizons at a radius of 256 and medium quality, and a hand-tuned set of shader options that is heavier than the default. The three ways were measured in turn at each place, while looking around:

| Frames per second | Base, day | Forest | Riverside | Village | Lake | Riverside, night |
|---|---|---|---|---|---|---|
| Everything drawn (without GTNH Lumen Fix 0.7) | 116 | 123 | 123 | 109 | 101 | 115 |
| Only what you can see (with it) | 139 | 145 | 152 | 131 | 114 | 143 |
| No distant terrain at all | 152 | 159 | 155 | 137 | 126 | 152 |

At the base, distant terrain goes from 5.3 million triangles in a frame to 0.6 million while standing still. The settings of Distant Horizons hardly matter any more: a radius of 128 instead of 256, or low or high instead of medium quality, changes a frame by 0.1 ms or less. What they change is video memory, shown in the README. Three other shader packs were tried at the base with the same mod: Complementary Unbound went from 68 to 81, BSL from 86 to 102 and Photon from 102 to 114.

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

The first was checked with 0.8.1, the second with 0.8, the next two with 0.7, the fifth with 0.6, the last four with 0.5; flicker, settings and weather with 0.3; the rest with the two earlier versions.

- **Changes in 0.8.1:** the ground heights that GTNH Lumen Fix measures were compared with the real blocks of 361 chunks in each of two places: more than nine in ten are exact and nearly all the rest are within 3 blocks, also under dense forest and below floating platforms. With clouds turned off, the ground goes dark at the same moment as the sun's disc sinks behind the hill. Pictures were taken with the option on and off at sunset, sunrise, noon, by moonlight, in rain and thunder and on a spring morning; whenever no mountain is in the way, the picture stays the same. Sunsets were filmed and searched frame by frame by a script for jumps, and a film taken while flying and turning shows that the light does not swim with the camera. A trip to the Nether and back and running without GTNH Lumen Fix were tried as well. The order in which small squares of the sky take turns being redrawn was run through 20,000 simulated frames with the frame rate hopping between two steps: no square waits longer than 8 frames. Another AI reviewed the code, and everything it was right about has been changed.
- **Changes in 0.8:** every value of all 394 settings was compiled again, and the custom images each combination needs were counted (the loader accepts 16 at most). Every new option was looked at with its slider at both ends, and those that made no visible difference were changed until they did. Pictures of 26 scenes were compared with 0.7; only the clouds, their shadows and reflections, the moon and the smoke differ. Realistic clouds were looked at in all twenty skies, through a whole rain from the first clouds gathering to the last ones leaving, at sunset, at night, and from inside and above. Weather changes were also filmed and searched frame by frame by a script for square patches and jumps; none showed, not even when the picture and the built-in server were made to stall once a second. In fair weather, 32 looks straight up from one spot never found the whole sky covered. The two moons were compared in all eight phases, at dusk, by day, mirrored in water and with all three moon surfaces. Block clouds and misty blocks were looked at by day, at sunset, at night, in rain, in a thunderstorm and as the rain stops, from below, inside and above, and while walking and turning. Smoke was looked at over a single small fire, one log, a pile of logs, a burning wooden house, in the Nether, by day, at night and in rain. Eighteen machines that should smoke and twenty-four things that should not were set up side by side and counted, from close up, from 60 blocks away, and after leaving and coming back. A GregTech machine fed too high a voltage, a boiler that ran dry, single and chained TNT, modded creepers and a reactor-sized crater were set off, in the open and inside a closed room, where no smoke may come through the walls or the roof.
- **Changes in 0.7:** every value of all 321 settings was compiled again. Pairs of pictures of the sky, two seconds apart, were compared by a script to see which way the clouds go: low clouds and block clouds stay within 1 degree of the calculated wind, high cirrus within 4 to 18 degrees because its threads also flow on their own. Clouds carry on without a jump when the timer starts over, once an hour. Rain, snow, grass and flowers lean the same way as the low clouds, and sandstorms and blizzards keep their direction while they blow; this was checked in films and pictures, as were cumulonimbus clouds, rain clouds pushed in by the wind, and joining a world again. The slow turning was watched sped up 40 times: the two layers go their own ways, and the sky never spins as a whole. With Wind shifts set to Fixed, the sky was compared with 0.6 picture by picture. Whole trees in one colour were checked on two large trees at the riverside base, in a redwood forest and on pink and white blossoming trees, in spring and in autumn, and one tree was followed over six dates from the first blossoms to the last. The search for trunks was also run on an artificial forest: every tree standing apart came out right, and in dense woods with touching crowns more than 90% of the leaves did. In a real world of 441 chunks, over 98% of the leaves were matched to a tree, at 0.3 to 0.7 ms per chunk on background threads. At the same riverside base and in a forest, by day, at night and in rain, measured alternately, the frame rate stays within 3% of 0.6.
- **Distant terrain, drawn only where you can see it (0.7):** pictures with everything drawn and with only the visible parts drawn were compared pixel by pixel in eight places; they differ no more than two pictures taken the same way. While walking, turning quickly, strafing between trees, running over roofs, flying and moving between worlds, the graphics card was asked in every frame how many pixels of distant terrain should have been there and were not. In two runs of 15,267 frames together, 13 frames missed more than 100 pixels out of 3.7 million; the worst one missed about 1,000. Changing the size of the window, switching the shaders off and on and the third-person camera were checked the same way. The sorting was also tested outside the game on random terrain seen from 12,000 positions. Another AI model reviewed the code, and the points that held up were fixed.
- **Changes in 0.6:** every value of all 320 settings, the four new ones included, was compiled again. Snow edges were looked at on grass, sand, steps, walls, treetops and next to torches, by day and at night, and filmed while walking. Tool tables of Tinkers' Construct, slabs, stairs and farmland were put next to torches at the edge of the snow and photographed in bursts to make sure the snow does not flicker. Billowing clouds, water, underwater, snowfall and the time after it, the End, sunset and the night sky were compared picture by picture with the version before the changes. Terrain shadows were filmed with the sun moving, the old and the new rhythm side by side. Ripples, footprints and parted plants of other players were checked with a stand-in that is moved the way the game moves players on a server, not on a real server with other people. Two other AI models reviewed the last changes, and the points that held up were fixed.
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

- **Settings new in 0.5:** every value was compiled, and every setting was seen in the game with at least one value other than the default, compared picture by picture to make sure something changes.
- **Seasons:** the spring equinox and both solstices, three latitudes away from the equator, and both hemispheres. Also winter rain turning into snow, the notice for a new solar term, and the sun that never sets or never rises inside the polar circle. The angles of the sun and shadows were checked by a program as well. Films taken while time was running show no trembling shadows.
- **Footprints and ripples:** the feet of all 424 registered creatures in the pack were measured from their models. Players, cows, pigs, chickens, wolves, horses, skeletons, spiders and iron golems were watched walking across snow blocks, sand and snow-covered grass, by day, at dusk and at night, along with jumps from a height and old prints crumbling. People, animals and boats in water were filmed.
- **Snow on the ground:** thin winter snow and deep snow after a storm on grass, sand, roofs, snow blocks and snow layers, by day, at dusk and at night, next to lamps and under eaves. Snow edges were also filmed while turning and walking.
- **Sandstorms and blizzards:** seen in a hot desert and on an ice plain. Fog in marshes and jungles was checked too.

## What was not checked

- Guide lines and markers that about forty mods draw in the world. Only the GregTech wrench grid and the block outline were checked.
- AMD and Intel graphics.
- Servers, other than a small one on a local network, where snow, seasons and your own footprints work. The footprints and ripples of other players were checked with a stand-in for a remote player, not with two people online together.
- Weather on a server, and rain and snow with Distant Horizons. For the delay and loudness of thunder only the calculated numbers were checked, not the sound itself.
- Space stations and personal dimensions, and three worlds that could not be entered: the Spectre World, the Spirit World and the Outer Lands.
- Angelica's experimental SDL_GPU backend.
