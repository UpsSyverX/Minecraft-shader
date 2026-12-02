// ============================================================================
//  Per-frame constants (sun direction, light colours...).
//  Fullscreen passes compute them in the vertex shader (3 vertices) and pass them
//  as flat varyings instead of recomputing them for every pixel:
//    .vsh: #define FRAME_VARYINGS_OUT  ...  call computeFrameConstants() in main
//    .fsh: #define FRAME_VARYINGS_IN
//  Other programs just compute them inline.
//  Requires atmosphere.glsl.
// ============================================================================
#if defined FRAME_VARYINGS_OUT
	flat out vec3 fv_sunDir;
	flat out vec3 fv_lightDir;
	flat out vec3 fv_lightCol;
	flat out vec3 fv_skyAmbient;
	void computeFrameConstants() {
		fv_sunDir     = normalize(mat3(gbufferModelViewInverse) * sunPosition);
		fv_lightDir   = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
		fv_lightCol   = directLightColor(fv_sunDir);
		fv_skyAmbient = skyAmbientColor(fv_sunDir);
	}
#elif defined FRAME_VARYINGS_IN
	flat in vec3 fv_sunDir;
	flat in vec3 fv_lightDir;
	flat in vec3 fv_lightCol;
	flat in vec3 fv_skyAmbient;
	#define SUN_DIR     fv_sunDir
	#define LIGHT_DIR   fv_lightDir
	#define LIGHT_COLOR fv_lightCol
	#define SKY_AMBIENT fv_skyAmbient
#else
	#define SUN_DIR     normalize(mat3(gbufferModelViewInverse) * sunPosition)
	#define LIGHT_DIR   normalize(mat3(gbufferModelViewInverse) * shadowLightPosition)
	#define LIGHT_COLOR directLightColor(SUN_DIR)
	#define SKY_AMBIENT skyAmbientColor(SUN_DIR)
#endif
