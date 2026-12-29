# GTNH-Lumen

**English** | [简体中文](README.zh-CN.md)

A shader pack written from scratch for [GT New Horizons](https://www.gtnewhorizons.com/) (Minecraft 1.7.10 + Angelica), with a companion client mod, **GTNH Lumen Fix**. The mod raises frame rates while the shaders are on and makes items and machines with their own special effects display correctly.

| | |
|---|---|
| ![Sunset](docs/images/sunset.jpg) | ![Clouds above a field of flowers](docs/images/forest.jpg) |
| ![Clouds in the moonlight](docs/images/night.jpg) | ![Sunlight through stained glass](docs/images/stained-glass.jpg) |

[Looks](#what-it-looks-like) | [Install](#install) | [Effects on your game](#what-it-changes-in-your-game) | [Settings](#settings) | [GTNH Lumen Fix](#gtnh-lumen-fix) | [Distant Horizons](#distant-horizons) | [Troubleshooting](#troubleshooting) | [Building](#building)

> **0.8.1 is an early release.** See [Testing](docs/testing.md) for frame rates and for what has and has not been checked.
>
> **The code and documentation were written by AI (Claude Opus 5.6).** A person decided what it should do and whether the result was good enough.
>
> This is a fan project. It is not affiliated with the GTNH team or Mojang.

## What it looks like

The same spots, with shaders off on the left and on on the right. The right side uses the default settings:

| Shaders off | GTNH-Lumen |
|---|---|
| ![Lake, shaders off](docs/images/compare/lake-off.jpg) | ![Lake, shaders on](docs/images/compare/lake-on.jpg) |
| ![Village, shaders off](docs/images/compare/village-off.jpg) | ![Village, shaders on](docs/images/compare/village-on.jpg) |
| ![Sunset, shaders off](docs/images/compare/sunset-off.jpg) | ![Sunset, shaders on](docs/images/compare/sunset-on.jpg) |

Brick walls, planks, and GregTech casings and grilles have real depth:

| Parallax mapping off | Default |
|---|---|
| ![Brick wall, parallax mapping off](docs/images/compare/carve-off.jpg) | ![Brick wall, default](docs/images/compare/carve-on.jpg) |
| ![Planks and casings, parallax mapping off](docs/images/compare/casing-off.jpg) | ![Planks and casings, default](docs/images/compare/casing-on.jpg) |

Other worlds:

| Enceladus, with Saturn in the sky | Night on Titan |
|---|---|
| ![Enceladus](docs/images/planets/enceladus.jpg) | ![Titan](docs/images/planets/titan.jpg) |
| **Horus and its giant sun** | **Sunset on Mars** |
| ![Horus](docs/images/planets/horus.jpg) | ![Mars](docs/images/planets/mars.jpg) |

The twenty sky presets:

![Twenty skies](docs/images/clouds.en.jpg)

From gathering clouds to the end of the rain, and snow:

![Clouds gathering, light rain, heavy rain, thunderstorm, after the rain, snow](docs/images/weather.en.jpg)

- **Sky:** a different sky every day. Clouds are mountains up to about 2,700 blocks tall, lumpy and sunlit, and you can fly between them. Small puffs, towers, mackerel clouds and cirrus come in random mixes, and now and then you get a thunderstorm with a flat anvil top. The wind carries the clouds along; they billow, gather, break up and fade away. The wind slowly changes direction, and high clouds drift a different way from low ones. Plus sunsets, the Milky Way, aurora, shooting stars and rainbows.
- **Light:** volumetric light is worked out from what actually blocks the sun, so light falls through leaves, windows and gaps in the clouds. Sunlight picks up the colour of stained glass.
- **Lamps:** each lamp's colour comes from its own texture, modded lamps included.
- **Weather:** rain comes in sizes, and the clouds follow. Light rain has thin, pale clouds with bright patches. Heavy rain has low, thick, dark grey ones. Thunderstorms are the darkest, with pouches hanging underneath; lightning flickers inside them, and a strike lights up the clouds and the ground. When it snows, sky and land turn white, and open ground, roofs and treetops slowly get a white cover with raised edges and wind-blown drifts. It hangs a little over steps and walls, and melts once the snowfall stops (for show only; no snow is placed). It does not settle next to lamps or under eaves. Deserts just turn overcast. The clouds gather before the rain falls and break up after it stops, sometimes with a rainbow, and after a storm the thunderheads stay on the horizon for a while.
- **Changing weather:** when rain stops, the clouds melt open around the sun, the whole sky draws back, and small clouds grow into the blue again. When rain comes, the clouds already there swell and gather, join the ones closing in from the horizon, and swallow the sun last. It takes ten to thirty seconds; you can slow it down or have the wind push the clouds instead.
- **Seasons:** They can follow the 24 solar terms day by day. Leaves change colour, rain turns into snow in winter, days grow longer and shorter, and the sun stands higher or lower. Choose the hemisphere, the latitude and the length of the year. Off by default, on the Seasons page.
- **Footprints and ripples:** Everyone leaves prints in snow and sand, each creature with the feet of its own model: square ones for players, hooves for cows, toes for chickens. They are real dents: walking leaves a shallow one, jumping down a deep one. They crumble with time, and falling snow covers them. Wading, swimming and boats send rings across the water. Plants lean away from you, and with GTNH Lumen Fix from other players and animals too. Footprints and ripples also need the mod.
- **Water and rain:** reflections, refraction and caustics. When it rains the ground gets wet, puddles form, and the drops make rings on the water. Thick fluids such as oil, blood and honey are opaque and glossy, with broad, slow waves. Under a glass roof the ground stays dry and free of snow.
- **Smoke:** fires, explosions and machines that burn something give off puffs of pixel smoke that lean with the wind and are lit by the sun. A single small fire has a few wisps, a burning house a tall, thick column. Furnaces, boilers and mufflers smoke a little; side by side they share one plume that you can see from afar. Overloaded machines and TNT throw out a dark cloud, bigger the more they blow away. Smoke stays inside a room, and torches and lanterns do not smoke. Needs GTNH Lumen Fix.
- **Parallax mapping:** gaps between bricks and planks, and the seams and grilles of machines, are really recessed. They have depth when seen from the side and cast shadows in low sunlight. This is worked out for every block, with no resource pack needed. To give metals, gems and glass their own reflections, you can also add the [PBR pack](#pbr-pack).
- **GTNH blocks:** 1,755 of 4,293 are sorted into material classes (plants, leaves, lamps, molten metals, machine casings, ores, metal blocks and so on). The rest are drawn as ordinary blocks, and the ones that give off light still glow.
- **GTNH items and machines:** the ones with their own effects, such as Universium and the Eye of Harmony, show the right colours (needs GTNH Lumen Fix).
- **Dimensions:** the Overworld, Nether, End and Twilight Forest each have their own sky and lighting. Forty planets, moons and asteroid belts were checked one by one: Saturn in the sky, the thick fog on Venus and the dim days on Pluto all follow what the mods intend.
- **Settings:** picture-based presets for the common choices, and 395 settings if you want more. Each dimension can also be tuned on its own. Setting names are in English; the longer explanations are only in Chinese for now.

## Install

**Check first:**

- You need a GTNH 2.9.3 client. Angelica, which runs the shaders, already comes with the modpack. Other versions are untested.
- Your graphics card needs OpenGL 4.3, which nearly all dedicated cards of the last ten years have. macOS stops at 4.1, so it will not work there.

**Steps:**

1. Open [Releases](../../releases) and download the assets. The first two are needed, the third is optional. Do not unzip them, and skip "Source code".

   | File | Put it in |
   |---|---|
   | `GTNH-Lumen-Shaders-0.8.1.zip`, the shader pack | `.minecraft/shaderpacks` |
   | `gtnh-lumen-fix-0.8.1.jar`, the GTNH Lumen Fix mod | `.minecraft/mods` |
   | `GTNH-Lumen-PBR-1.1.zip`, optional, the [PBR pack](#pbr-pack) | `.minecraft/resourcepacks` |

   Keep the zip's name starting with `GTNH-Lumen`. GTNH Lumen Fix recognises the pack by it, and the speed-up is lost under any other name.

   Can't find the folders? In the game, go to Esc, Options, Video Settings, Shader Packs and click Open Shader Pack Folder. That opens `shaderpacks`; `mods` is right next to it.
2. Restart the game so that the mod loads.
3. Enter a world, go to Esc, Options, Video Settings, Shader Packs, select `GTNH-Lumen-Shaders-0.8.1.zip` and click Apply. After a few seconds the clouds turn three-dimensional, and you are done.

The shader pack works on its own, but without GTNH Lumen Fix frame rates are 30 to 40% lower and some items and machines look wrong, so we recommend both.

To switch the shaders on and off quickly, go to Options, Controls, Iris Keybinds and set a key for Toggle Shaders.

**Updating:** delete the old jar before adding the new one, because the game will not start with both. Your settings are stored in `shaderpacks`, in a `.txt` file named after the zip. Rename it to match the new zip and your settings carry over.

**Moving to a new modpack version:** copy the `shaderpacks` folder and `gtnh-lumen-fix-0.8.1.jar` over.

**Uninstalling:** delete these files.

## What it changes in your game

| Area | Effect |
|---|---|
| Frame rate | Lower. If you get several hundred fps without shaders, expect about 35% of that on the default profile and about 30% on Extreme; weaker cards lose more. A factory packed with machines is limited by the processor: about 100 fps even without shaders, and 20 to 30% less with them. **Install GTNH Lumen Fix as well**: without it you lose a further 30% on the default profile and 40% on Extreme. See the [measured frame rates](docs/testing.md) |
| Memory | At 1440p, about 0.5 GB more video memory on the default profile and 0.9 GB on Extreme. System memory barely changes, so there is no need to give the game more |
| Heat and fan noise | With no frame rate limit the graphics card runs at full load. If it gets too hot or loud, cap the frame rate at 60 in Video Settings; in our test the card was then about a quarter busy |
| Nights and caves | **Easier to see in.** Darkerer, which comes with the modpack, makes every unlit place pitch black. With the shaders on, moonlight shows the ground at night and caves show faint outlines. To keep the original difficulty, set Minimum cave brightness to 0 and Night brightness to its lowest value |
| Switching shaders | The first time takes a few seconds, during which the picture freezes |
| Saves | Not touched. Delete the files and everything is as before |
| Servers and other players | Only what you see changes, and how rain, thunder and steps on snow sound to you. Neither the server nor other players need anything |
| Mobs and machines | No change. Light levels, mob spawning and machines work as before |
| Weather | When it rains, for how long and where lightning strikes are as before. The size of the rain and the white cover while it snows only change what you see and hear |
| Vanilla video settings | While the shaders are on, the vanilla clouds, vignette and underwater overlay are off, because the pack draws its own |
| Other shader packs | They can sit side by side, and you can switch at any time. GTNH Lumen Fix also fixes a few display errors for them, see [the table below](#gtnh-lumen-fix) |

## Settings

Click Shader Pack Settings on the same screen. You don't need to go through every option; try these in order:

**1. Pick a quality profile.** Fast, Balanced (default), Beauty, Extreme or Ultimate. It only changes detail, not the look. With GTNH Lumen Fix installed the first four are close in frame rate: Extreme is only about 10% slower than the default, so unless your card is weak you can simply use it. Ultimate is meant for high-end cards and runs at about 40% of the default frame rate: smooth blocks reflect their surroundings, parallax mapping reaches 128 blocks, and shadows, clouds and volumetric light are far finer.

**2. Pick your presets.** Click Presets on the first page. Click a picture on the left and the game on the right changes at once; drag the right side to look around:

![The preset page](docs/images/presets.en.jpg)

- **Style:** Default, Realistic (photo-like colours, softer shadows, river-like water, light haze in the distance), Pixel (clouds built from small blocks, a square sun, moon and stars, and shadows, torchlight, waves and reflections lined up with the block pixels).
- **Sky:** Dynamic by default: about every seven minutes the sky drifts to a new random mix. You can also settle on one of 20, from a clear sky to a cumulonimbus. While it rains or snows the sky follows the weather, then goes back to the one you picked.
- **Purpose:** High visibility (brighter nights and caves, ores glow faintly), Clear distance (almost no fog), Atmospheric (more fog and volumetric light), True darkness.
- **Colour style:** Default, Vivid, Fresh, Warm, Cool, Vanilla colours.

GTNH Lumen Fix adds the pictures. Without it the page shows four ordinary options with the same choices. If you switch often, give Open shader presets a key under Options, Controls.

The first page also has a Common settings page with the twenty or so settings people change most. Every item is still on its own page too, and changing either one updates the same setting.

For most people this is enough. The next steps fine-tune what the presets give you.

**3. Change what bothers you.**

| Problem | Setting |
|---|---|
| Nights or caves are too dark | Raise Night brightness and Minimum cave brightness on the first page |
| The distance looks hazy | Lower Atmospheric fog on the first page. If the edge of the world is too white, change View distance fog under Fog and volumetric light |
| The picture is too bright or too dark | Exposure on the first page |
| Clouds, sand or snow are dazzling | Raise Highlight compression under Picture |
| Ores are hard to spot | Turn on Glowing ores under Materials, Emissive objects (also on Common settings) |
| The ground keeps getting brighter and darker | Those are the shadows of passing clouds. Lower Cloud shadow strength under Shadows, or turn Cloud shadows off |
| Machines are too shiny | Lower Metal reflection strength under Materials |
| You cannot see far under water | Raise Underwater visibility under Water, Underwater |
| The picture sways too much under water | Turn off Underwater distortion under Lens |
| Moving grass and leaves are distracting | Lower Sway amount under Plants and leaves |
| Rain streaks or snowflakes get in the way | Lower Rain and snow visibility under Weather |
| Rain is too dark, or you cannot see far in it | Under Weather, lower Rain fog and set Rain intensity to Light. Thunderstorms are always heavy, whatever the second one says |
| Lightning is too bright | Lower Lightning brightness under Weather, or turn it off |
| Snow cover hides what the ground is made of | Lower Snow accumulation under Weather, or turn it off |

**4. Mix your own sky.** On the Clouds page, Cloud style picks realistic clouds, block clouds built from small blocks, or misty blocks: square pillars that are solid at the bottom and fade out towards the top in steps. To mix cloud types, open Cloud types under Clouds. It has a slider each for the shape of low clouds, cirrus, altocumulus, cirrostratus and halo, lenticular clouds, cumulonimbus, mammatus and asperitas. Follow preset keeps the preset's share. Cloud cover, speed, Cloud resolution, Cloud billowing and Billowing direction are on Clouds; size, height and thickness are under Size and height, and colour and shading are under Colour and shading.

**5. Adjust the weather, footprints and water ripples.** The Weather page covers rain, thunder and snow. The game itself has only one kind of rain; the pack makes it heavier and lighter over time. The intensity follows the world time, so everyone on a server sees the same. You can also fix it at Light, Moderate or Heavy. Visibility of rain and snow, fog, wind, wet surfaces, puddles, lightning, snow accumulation and rainbows each have their own setting, and each can be turned off. Vanilla snow appearance gives the thin snow layers and snow blocks of the game the same look as the pack's own snow. Footprints on snow and sand are on the Weather page too. Ripples from players, animals, boats and dropped items moving in water are under Interactive ripples on the Water page. Both need GTNH Lumen Fix.

**6. Turn on seasons.** Seasons, on the first page, is off by default and applies only to the Overworld. You can lock one season or follow the 24 solar terms day by day, and set the hemisphere, latitude and days in a year. Foliage changes colour, day length follows the season, winter rain turns into snow, the climate (sky, clouds and fog) shifts gently through the year, and a short line on screen announces each new solar term. Only what you see and hear changes; game time, mob spawning, sleeping and crops stay as they are.

**7. Other sub-pages.**

- **Lighting by time of day and Fog by time of day:** under Lighting and Fog and volumetric light. Set brightness and temperature separately for dawn, midday and dusk, and fog for those and for the night.
- **Light sources:** under Lighting. Controls torch and lamp brightness, colours and the glow around light sources.
- **Held light:** under Light sources. Brightness, range, falloff and colour of a torch or lamp in your hand. Flashlight mode turns it into a beam that points where you look.
- **Moon and stars:** under Sky. Controls moon size and surface, night sky brightness, stars, the Milky Way, shooting stars and a comet.
- **Aurora:** under Sky. Sets when aurora appears, its colours, brightness and ambient light.
- **Extra planet:** under Sky. Puts another planet in the Overworld sky, with choices for its type, size and position.
- **Clouds:** besides Cloud types, there are pages for size and height, light and colour, the shape of realistic clouds, the look of block clouds, rain clouds and high clouds. Cloud layout keeps the kind of weather and moves the clouds around.
- **Ground mist and Light shafts:** under Fog and volumetric light. Height, speed and light of the mist; strength of the beams outdoors, indoors, at midday and seen from the side.
- **Underwater:** under Water. Controls underwater visibility, brightness, depth darkening, light rays and total internal reflection.
- **Emissive objects:** under Materials. Groups glowing ores, redstone, lava, portals, enchantment glint and beacon beams in one place.
- **Tone details:** under Picture. Black and white level, saturation of shadows and highlights, and hue.
- **Bloom, Depth of field and Vignette:** under Lens. Each has its own page.
- **Outlines:** under Picture. Draws dark or light comic-style outlines around objects, with strength and distance controls.
- **Retro screen:** under Picture. Turns the picture into chunky pixels and fewer colours like an old console, without changing the HUD.

**8. Tune one dimension on its own.** Under Dimensions, the Nether, End, Twilight Forest, and planets and space each have a page with their own colour style, brightness and fog. Nothing there affects the Overworld.

To start over, hold Shift and click Reset at the top right. The two small buttons next to it save your settings to a file and load them again, which is handy for another PC or for sharing.

## GTNH Lumen Fix

A shader pack decides how things are drawn, but it cannot change game code. Some problems sit in Angelica or in individual mods, and only a mod can fix those. That is what GTNH Lumen Fix is for. It also fills in what a shader pack cannot see or control: where around you it rains or snows, rain, thunder and snow footstep sounds, the seasonal sun and calendar, and footprints and ripples. Here are the same six items, with the shaders on in both pictures:

| Without GTNH Lumen Fix | With GTNH Lumen Fix |
|---|---|
| ![Without GTNH Lumen Fix: two items are white ghosts, three have lost their starry effect](docs/images/compare/mod-off.jpg) | ![With GTNH Lumen Fix: all correct](docs/images/compare/mod-on.jpg) |

| What it does | Helps other shader packs too? |
|---|---|
| Time wasted on redrawing the shadow map every frame and on switching between buffers. The fix makes the default profile 40% faster and Extreme 70% faster | GTNH-Lumen only |
| Starting the game with shaders already on made places with many leaves and plants slower for the whole session, even after turning shaders off. The fix makes them about 15% faster | GTNH-Lumen only |
| Items and machines with their own effects (Universium, the Eye of Harmony, antimatter and so on) losing them or showing the wrong colours | Yes |
| Bose-Einstein Condensate Cells and similar items turning into a white blob | Yes |
| A grey grid over the screen underwater | Yes, if the pack asks for the overlay to be off |
| Rings and beams of large machines such as the Forge of the Gods turning into flat grey or black | GTNH-Lumen only |
| With a PBR pack, about 140 textures registered twice (such as vanilla dirt and Chisel marble) lost their material on one of the two blocks. Both have it now | Yes, with any PBR pack too |
| Adds pictures to the Presets page of the shader settings; click one and see it at once | GTNH-Lumen only |
| Tells the shaders where it rains, where it snows and where it stays dry in the 256×256 blocks around you, so the edges of snowy places and deserts look right. In single player it knows in advance that rain is coming, so the clouds gather slowly first | GTNH-Lumen only |
| Rain gets louder and softer with its size. You see lightning first and hear the thunder a moment later; the further away, the later and duller | GTNH-Lumen only |
| Moves the sun and shadows for Seasons (for changing day length and the Southern Hemisphere sun path), matches the shader calendar to the day counter, turns winter rain into snow with the rain sound gone, and announces each new solar term on screen | GTNH-Lumen only |
| Follows the wood from the trunk to every leaf, so that a whole tree has one colour when it blossoms in spring or turns in autumn | GTNH-Lumen only |
| Tracks nearby players, animals, boats and dropped items so the shaders can draw footprints on snow and sand, ripples in water, and grass parting for other players and animals | GTNH-Lumen only |
| Replaces footsteps with snow footsteps on open ground covered in snow by the shaders | GTNH-Lumen only |
| A crash when holding an item that was never registered. Only one is known, and it cannot be obtained in normal play | Yes |
| Distant Horizons sends all distant terrain in view to the graphics card, even what nearby hills and trees cover. The fix sends only what you can see: 13 to 24% more frames with the same picture | Yes |
| With Distant Horizons, tells the shaders how high the ground is for thousands of blocks around, so that land, trees and water lose the direct sun when it sinks behind a mountain | GTNH-Lumen only |
| A crash with Distant Horizons when a Lapis Lamp from Random Things is nearby | Not related to shaders; always active |

Without GTNH Lumen Fix, the shader pack still runs, but you lose these features:

- Frame rates are 30 to 40% lower, lower still with Distant Horizons, and some items and machines with their own effects look wrong.
- The Presets page has no pictures and shows four ordinary options instead.
- Weather still works, but clouds do not gather in advance, rain or snow is decided only by the spot you stand on, and rain and thunder sounds stay as they were.
- Under Seasons, foliage colours, climate and winter snow visuals still work, but the sun and shadows do not move (no changing day length or Southern Hemisphere sun path), the calendar does not match the day counter, there are no solar term notices, and winter snow still plays the rain sound. Large trees with many branches can show several colours at once in spring and autumn.
- There are no footprints on snow or sand, no ripples from moving things in water, and no snow footstep sound on shader-covered snow. Grass only parts for you, not for other players or animals.
- With a PBR pack, about 140 textures registered twice still lack relief and reflections on one of the two blocks.
- With Distant Horizons, only the haze in front of a mountain turns dim when the sun sinks behind it; land and water stay sunlit.

It never goes online, does not read or write any files, and does not touch your saves or the real weather, time or seasons. If a fix does not match your version of Angelica, that fix alone turns itself off. To see which ones are active, search `logs/fml-client-latest.log` for `GTNH Lumen Fix`. The messages are in Chinese; 已启用 means enabled.

## Distant Horizons

![Mountains two thousand blocks away](docs/images/distant-horizons.jpg)

To see about two thousand blocks away, you can add Distant Horizons. Install the [build maintained by the GTNH team](https://github.com/GTNewHorizons/DistantHorizons/releases) (tested with 3.4.1.1). Distant terrain and water then get the same lighting, cloud shadows, fog and reflections as nearby ones. Distant mountains also block the sun: when it sinks behind them, their shadow falls over the valley and golden light comes in only through the gaps.

- **Install GTNH Lumen Fix as well.** Without it, a Lapis Lamp in range closes the game instantly, with no crash report. It also draws only the distant terrain you can see, so Distant Horizons costs far fewer frames.
- Distance and detail then hardly change the frame rate, but they do take video memory: with a radius of 256, about 0.3 GB at `"LOW"`, 0.7 GB at `"MEDIUM"` and 1.4 GB at `"HIGH"`. On a graphics card with 6 GB, stay at `"MEDIUM"` or below.
- It also needs a lot of main memory. On a PC with 16 GB, change these in `config/DistantHorizons.toml` and give the game 6 GB:

  | Setting | Value |
  |---|---|
  | `lodChunkRenderDistanceRadius` | `256` at most |
  | `horizontalQuality` | `"MEDIUM"` or `"LOW"` |
  | `numberOfThreads` | `4` |
  | `enableCloudRendering` | `false` (the shaders have their own clouds) |

## PBR pack

Optional. With it, steel plates, gold blocks, gems, screens and wood each reflect light in their own way, and the relief is more accurate:

| Without | With |
|---|---|
| ![Without the PBR pack](docs/images/compare/pbr-off.jpg) | ![With the PBR pack](docs/images/compare/pbr-on.jpg) |

1. Download `GTNH-Lumen-PBR-1.1.zip` from [Releases](../../releases) and put it in `.minecraft/resourcepacks` without unzipping it.
2. Enable it in the game under Options, Resource Packs, and wait for the game to reload.
3. In the shader settings, turn on PBR resource pack support on the Materials page.

**Sources and rights:** a program worked this pack out from the block textures of Minecraft and 115 mods. It holds only relief and reflection maps, none of the original textures. Those belong to their authors, who did not take part in the pack and do not endorse it. The pack is not covered by this repository's MIT licence and is for non-commercial use only. The mods and their authors are listed in [docs/pbr-credits.md](docs/pbr-credits.md) and inside the pack. If you are the author of one of these mods and want your part taken out, open an issue and it will be removed.

- **Same art style.** No texture is replaced. The pack only adds relief and reflections, at the resolution of the original textures.
- **How materials are told apart.** First by the texture name and the material the block is registered with; where that says nothing, an AI looked at the picture. Its answers are in `tools/looks.tsv`. If one is wrong, edit that file and run the tool again.
- **Cost.** Hardly any change in frame rate, and about 0.6 GB more video memory at 1440p.
- **Not covered.** Water, plants, fire, creatures and items in your hand.
- **Make your own.** The finished pack matches GTNH 2.9.3. For another version of the modpack, or if you added mods, you can make one yourself: install [Python](https://www.python.org/downloads/) 3.10 or newer, download and unzip the source code of this repository, open a command line in that folder and run the two lines below. After a minute or two you get `dist/GTNH-Lumen-PBR-1.1.zip`.

  ```
  pip install numpy pillow
  python tools/pbr.py --game "path to the .minecraft folder of GTNH"
  ```

## Troubleshooting

| Problem | Try this |
|---|---|
| The game does not start and reports a duplicate mod | There are two versions of GTNH Lumen Fix in `mods`. Delete the old one |
| Unusually low frame rates | Turn off Windows energy saver. If you stream with Sunshine or Apollo, turn off "Present OpenGL/Vulkan on top of DXGI"; it cost nearly half the frame rate in our test |
| Still too slow | Check that GTNH Lumen Fix is installed, then turn off Depth of field if you have it on. If that is not enough, turn off Temporal anti-aliasing and Real-time shadows; together they give over 30% more. Changing the quality profile helps little: Extreme is about 10% slower than the default, and Fast about 10% faster |
| Too bright or too dark | Change Exposure. If only nights or mines are too dark, change Night brightness and Minimum cave brightness |
| The picture is a little soft | Raise Sharpening |
| Using another PBR resource pack | It has to be in LabPBR format. Enable it under Options, Resource Packs, then turn on PBR resource pack support on the Materials page. Blocks the pack does not cover are still worked out automatically. It takes a lot of extra video memory, so leave it off if you have no such pack |
| GTNH-Lumen is not in the list | The zip has to sit directly in `shaderpacks`. Open the Shader Packs screen again after adding it |
| An item or machine looks wrong | Check that GTNH Lumen Fix is installed. If it is, please open an issue |
| Stuck while loading the shaders | Restart the game. If you edited the shader files, there is probably a mistake in them: Angelica does not report code it cannot parse, it just hangs. Run `parse.py` (see below) first |

**When opening an issue, please include** your GTNH version, graphics card and quality profile, which item or place is affected, a screenshot, and `logs/fml-client-latest.log`. The log may contain your PC user name; remove it first if you mind.

## Known limits

- AMD and Intel graphics are untested. Only a small server on a local network has been tried.
- On Fast and Balanced, other creatures cast no long shadows. Use Beauty or Extreme, or turn on Entity shadows.
- The only PBR pack tested is the one offered here, not packs made by others.
- Only the Overworld has volumetric clouds. While thunderstorms or lenticular clouds are in the sky, the frame rate is about 5% lower. A few planets have blocky vanilla clouds, which are hidden while the shaders are on. In other dimensions rain comes without these clouds, but its size and streaks work the same.
- Rain and snow lower the frame rate. On Extreme, light rain costs about 8%, heavy rain and thunderstorms about 14%, and snow 5 to 12%; with realistic clouds it is about a tenth more. Rain slows the game down without shaders too.
- A server does not say in advance that rain is coming, so there the clouds only gather once it has started, and you see the rain ten to fifteen seconds late.
- Cloud shadows do not fall on particles.
- Blocks added by later modpack updates are drawn as ordinary blocks. They display fine but have no special material.

## Building

The shader pack only needs Python 3.10 or newer:

```
python tools/build.py
```

To build GTNH Lumen Fix as well you also need JDK 21 and a GTNH instance, because it is compiled against the mods in it:

```
python tools/build.py --game "path to the .minecraft folder of GTNH"
```

The results go to `dist/`. After editing shaders, check them before you build:

```
pip install -r tools/requirements.txt
python tools/check.py quick
python tools/parse.py --game "path to the .minecraft folder of GTNH"
```

| Path | Contents |
|---|---|
| `shaders/program`, `shaders/lib` | The shaders and their shared parts |
| `shaders/world0`, `world-1`, … | Entry files for each dimension, generated by `build.py`. Do not edit |
| `tools/options.py` | Every setting and preset, defined once: name, explanation, values and default |
| `tools/blockmap.py` | Sorts blocks into classes and writes `block.properties`, using `blocks.tsv` |
| `tools/pbr.py` | Makes the PBR pack and the source list inside it. Materials that names do not reveal are listed in `looks.tsv` |
| `mod/src` | GTNH Lumen Fix. `mod/stubs` holds empty stand-ins for game classes, used only for compiling; `mod/assets/presets` holds the pictures of the preset page |

Code comments are in Chinese.

## License

[MIT](LICENSE). See [THIRD_PARTY.md](THIRD_PARTY.md) for third-party code and published methods. The PBR pack on the release page is not covered by it; see [docs/pbr-credits.md](docs/pbr-credits.md).
