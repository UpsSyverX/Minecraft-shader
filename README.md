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
2. Zip the *contents* of this repository so the `shaders/` folder sits at the root of the zip
   (`GoldenHour.zip/shaders/...`), or copy the whole folder.
3. Put it in `.minecraft/shaderpacks/`.
4. In game: Options → Video Settings → Shader Packs → select it.

```bash
zip -r GoldenHour.zip shaders README.md
```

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
| `composite` | Water absorption, reflections, fog, volumetric light |
| `final` | Bloom (mipmaps), ACES tonemap, grading, vignette, dither |

Buffers: `colortex0` RGBA16F color, `colortex1` normal + lightmap, `colortex2` material/emissive/AO/reflectivity,
`colortex3` stars + moon.

## Testing without Minecraft
`tools/preview/run.py` runs the pack's real `gbuffers_terrain`, `gbuffers_water`, `deferred`, `composite`
and `final` shaders on a small raytraced test scene with a raytraced shadow map, using offscreen OpenGL
(works with software rendering):
```bash
pip install moderngl numpy pillow
python3 tools/preview/run.py
```
It checks sky, lighting, shadows, water, fog, rain and post-processing. It does **not** exercise Iris itself
(program loading, vanilla geometry, the shadow pass vertex shader, entities, particles). Test those in game.
