// ============================================================================
//  Golden Hour Shaders - user settings
//  Every option here shows up in Iris' "Shader Pack Settings" menu.
// ============================================================================

// ---- Shadows ---------------------------------------------------------------
const int   shadowMapResolution = 2048; // [1024 1536 2048 3072 4096]
const float shadowDistance      = 96.0;  // [64.0 80.0 96.0 112.0 128.0 160.0 192.0 256.0]
const float sunPathRotation     = -25.0; // [-40.0 -35.0 -30.0 -25.0 -20.0 -15.0 -10.0 0.0 10.0 20.0 30.0]
const float shadowDistanceRenderMul = 1.0;
const float entityShadowDistanceMul = 0.5;   // mobs/players cast shadows up to half the shadow distance
const bool  shadowHardwareFiltering = false;

#define SHADOW_SOFTNESS 1.0   // [0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define SHADOW_SAMPLES 8      // [4 8 12 16 24]  (extra taps, only used inside shadow edges)
#define COLORED_SHADOWS       // Stained glass tints sunlight

// ---- Lighting ---------------------------------------------------------------
#define SUN_BRIGHTNESS 3.0    // [2.0 2.5 3.0 3.5 4.0 5.0]
#define AMBIENT_BRIGHTNESS 1.0 // [0.6 0.8 1.0 1.2 1.4]
#define TORCH_BRIGHTNESS 1.0  // [0.5 0.75 1.0 1.25 1.5 2.0]
#define EMISSIVE_BRIGHTNESS 2.0 // [0.0 1.0 1.5 2.0 3.0 4.0]
#define HANDHELD_LIGHT        // Torches in your hand light up the area
#define SUBSURFACE            // Sunlight glows through leaves and grass

// "Fullbright" in caves / dark places. 0 = vanilla darkness, 1 = full daylight brightness.
#define CAVE_BRIGHTNESS 0.75  // [0.0 0.25 0.4 0.5 0.6 0.75 0.85 1.0]
// Same idea for the surface at night (keeps nights moody but playable).
#define NIGHT_BRIGHTNESS 0.35 // [0.0 0.1 0.2 0.35 0.5 0.75 1.0]

// ---- Sky ----------------------------------------------------------------------
#define CLOUDS
#define CLOUD_COVERAGE 0.35   // [0.15 0.25 0.35 0.45 0.55 0.65]
#define CLOUD_HEIGHT 320.0    // [192.0 256.0 320.0 400.0 512.0]
#define SUN_SIZE 1.0          // [0.5 0.75 1.0 1.5 2.0 3.0]
#define SUNSET_SATURATION 1.0 // [0.5 0.75 1.0 1.25 1.5]

// ---- Volumetric light (sun rays through leaves, fences, windows...) -----------
#define VOLUMETRIC_LIGHT
#define VL_STRENGTH 1.0       // [0.25 0.5 0.75 1.0 1.5 2.0]
#define VL_SAMPLES 12         // [6 8 12 16 24]  (half resolution)

// ---- Water / rain ------------------------------------------------------------
#define WATER_WAVES
#define WATER_WAVE_HEIGHT 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0]
#define WATER_REFLECTIONS
#define SSR_STEPS 16          // [8 12 16 24 32]
#define RAIN_PUDDLES          // Wet, reflective ground while it rains

// ---- Waving --------------------------------------------------------------------
#define WAVING_PLANTS
#define WAVING_STRENGTH 1.0   // [0.25 0.5 0.75 1.0 1.5 2.0]

// ---- Fog -----------------------------------------------------------------------
#define FOG_DENSITY 1.0       // [0.0 0.5 0.75 1.0 1.5 2.0 3.0]

// ---- Post processing --------------------------------------------------------------
#define BLOOM
#define BLOOM_STRENGTH 0.08   // [0.0 0.04 0.06 0.08 0.12 0.16 0.24]
#define EXPOSURE 1.0          // [0.5 0.75 0.9 1.0 1.1 1.25 1.5 2.0]
#define SATURATION 1.05       // [0.8 0.9 1.0 1.05 1.1 1.2 1.3]
#define CONTRAST 1.03         // [0.9 0.95 1.0 1.03 1.06 1.1]
#define VIGNETTE 0.2          // [0.0 0.1 0.2 0.3 0.5]
