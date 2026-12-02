// Uniforms shared by most programs. Unused ones are optimised away by the driver.
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;

uniform vec4 lightningBoltPosition;   // Iris: player-space position, w = 1 while a bolt exists

uniform float frameTimeCounter;
uniform float rainStrength;
uniform float wetness;
uniform float thunderStrength;
uniform float nightVision;
uniform float blindness;
uniform float darknessFactor;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform float screenBrightness;

uniform int   isEyeInWater;
uniform int   heldBlockLightValue;
uniform int   heldBlockLightValue2;
uniform int   worldTime;
uniform ivec2 eyeBrightnessSmooth;

uniform bool  hasSkylight;   // Iris: false in the Nether and the End
