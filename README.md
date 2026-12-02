# Golden Hour Shaders

A semi-realistic shader pack for **Minecraft Java Edition** with **Fabric + Sodium + Iris**.
It aims for "nice and realistic, but still Minecraft": soft sun shadows, vivid sunsets, deep water,
wet rainy weather and bright, readable caves.

![Preview](docs/preview.jpg)

*Offscreen test renders of the pack's real shaders on a small test scene. Left to right, top to bottom: noon,
afternoon, sunset, rain, night, through the leaves, cave lighting (fullbright). Rendered with
`tools/preview/run.py`, not in Minecraft. Vanilla textures are not used, so blocks are flat colors.*

## Features
- **Sunset palette**: a painted-looking dusk that fades from a gold horizon through coral and hot pink
  to magenta and a deep violet zenith, inspired by the *Graduation* album-cover look.
  Clouds pick up the same pink/orange at golden hour.
- **Round sun** with limb darkening and bloom (replaces the square vanilla sun). The moon keeps its phases.
- **A few realistic clouds**: a procedural cumulus layer with self-shadowing and silver lining.
  It becomes overcast while it rains.
- **Soft, colored shadows**: stained glass tints the sunlight. Shadows fade out smoothly at the shadow distance.
- **Sun shining through leaves, fences and windows**: shadow-mapped volumetric light (god rays),
  light glowing through leaves and grass, and dappled shadows from cutout blocks.
- **Water**: animated wave normals, depth-based color absorption, Fresnel reflections with
  screen-space reflections, a sky/cloud fallback and a sun glint. Underwater fog.
- **Rain**: darker, wetter ground, reflective puddles on exposed flat surfaces, thinner semi-transparent
  rain streaks, stormy grey sky and denser fog.
- **Lightning**: bright bolts plus a flickering flash that lights the sky and the world.
- **Bright caves ("fullbright")**: places without sky light get a configurable brightness floor
  (default 0.75, set it to 1.0 for daylight-like caves). Nights have their own setting.
- Waving plants and leaves, glowing light sources, held-torch light, bloom, ACES tonemapping and gentle grading.
- Nether and End keep their own skies, with fog and the cave brightness floor.

## Install
1. Install Fabric Loader, **Sodium** and **Iris** for your Minecraft version.
2. Download **`GoldenHour-Shaders.zip`** from this repository (open the file on GitHub, then click the download button).
   Don't use GitHub's green "Code → Download ZIP": that zip has an extra folder level and Iris won't detect it.
3. Put `GoldenHour-Shaders.zip` in `.minecraft/shaderpacks/` (don't unzip it).
4. In game: Options → Video Settings → Shader Packs → select it.

To rebuild the zip after editing the shaders, run `./build_zip.sh`.

## Performance
The defaults (the **Balanced** profile) are tuned for high frame rates while keeping the look:
- Shadow filtering uses hardware depth comparison (each tap is a free 2x2 filter). Pixels that are fully lit
  or fully shadowed stop after 4 taps; only shadow edges get the full soft kernel.
- Shadow distance is 96 blocks, entity shadows reach half of that, block entities (chests, signs) cast none,
  and Iris' advanced shadow culling is on.
- Bloom runs in its own pass at 1/4 × 1/4 resolution.
- Light rays run at 1/2 × 1/2 resolution, only toward the sun where they're visible, and are blurred when
  upscaled so their noise doesn't crawl when you look around.
- Clouds skip clear-sky pixels after two cheap noise octaves.
- Sun/light colors are computed once per frame instead of once per pixel.

In the offscreen test the full-screen passes take about **half the time** of the first version, with the same image.
Real FPS depends on your GPU, resolution and render distance, and can't be measured here.
Use the **Profile** button at the top of the settings:

| Profile | Shadows | Use it for |
|---|---|---|
| **Performance** | 1536 px, 64 blocks, no colored shadows | 144+ FPS on mid-range GPUs or laptops |
| **Balanced** (default) | 2048 px, 96 blocks | mid/high-end GPUs |
| **Quality** | 3072 px, 128 blocks | screenshots / high-end GPUs |

Render distance matters a lot too: 12–16 chunks is a good range with shaders.

### Smooth camera, no blur
The pack has **no motion blur and no temporal effects** (no TAA, no frame blending), so nothing smears or
ghosts when you move or turn. Shadows are snapped to a 2-block grid (Iris default) so they don't swim while
walking. For the smoothest frame pacing:
- Turn VSync off in Minecraft. With a G-Sync/FreeSync monitor, cap the FPS 3 below your refresh rate
  (e.g. 141 for 144 Hz) in the NVIDIA Control Panel or with Minecraft's Max Framerate.
- In Sodium's settings, leave chunk updates on the default threaded mode so new chunks don't stall the frame.
- Give Minecraft 4–6 GB of RAM. Much more can cause longer garbage-collection pauses.

## Settings
All options are under **Shader Pack Settings**: Shadows, Lighting (cave/night brightness), Sky & Clouds,
Water & Rain, Light Rays & Fog, and Post Processing.
For low-end GPUs, lower *Shadow Resolution*, *Shadow Quality*, *Sun Ray Quality* and *Reflection Quality*.

## Technical overview
| Pass | Job |
|---|---|
| `shadow` | Distorted shadow map + colored shadow buffer, waving plants |
| `gbuffers_*` | Albedo / normals / lightmap / material ids; translucents & particles are shaded here |
| `deferred` | Lighting for opaque geometry (shadows, sky, torches, fullbright floor), sky and clouds |
| `composite` | Volumetric light at half resolution |
| `composite1` | Water absorption, reflections, fog, blurred volumetric light |
| `composite2` | Bloom at quarter resolution |
| `final` | ACES tonemap, grading, vignette, dither |

Buffers: `colortex0` RGBA16F color, `colortex1` normal + lightmap, `colortex2` material/emissive/AO/reflectivity,
`colortex3` stars + moon, `colortex4` bloom, `colortex5` volumetric light.

## Testing without Minecraft
`tools/preview/run.py` runs the pack's real `gbuffers_terrain`, `gbuffers_water`, `deferred`, `composite*`
and `final` shaders on a small raytraced test scene with a raytraced shadow map, using offscreen OpenGL
(works with software rendering):
```bash
pip install moderngl numpy pillow
python3 tools/preview/run.py
```
It checks sky, lighting, shadows, water, fog, rain and post-processing. It does **not** exercise Iris itself
(program loading, vanilla geometry, the shadow pass vertex shader, entities, particles). Test those in game.
