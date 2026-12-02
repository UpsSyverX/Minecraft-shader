#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/atmosphere.glsl"
#define FRAME_VARYINGS_IN
#include "/lib/frame.glsl"
#include "/lib/shadows.glsl"
#include "/lib/lighting.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA16F;
*/
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex2ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex3ClearColor = vec4(0.0, 0.0, 0.0, 0.0);

uniform sampler2D colortex0;  // albedo (linear)
uniform sampler2D colortex1;  // rg = normal, ba = lightmap
uniform sampler2D colortex2;  // r = material, g = emissive, b = ao, a = reflectivity
uniform sampler2D colortex3;  // stars + moon
uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
	vec4  albedo = texture(colortex0, texcoord);
	vec4  matData = texture(colortex2, texcoord);
	int   mat   = decodeId(matData.r);
	float depth = texture(depthtex0, texcoord).r;

	if (mat == MAT_LIT) { outColor = albedo; return; }

	vec3 viewPos = projectAndDivide(gbufferProjectionInverse, vec3(texcoord, depth) * 2.0 - 1.0);
	vec3 sunDir  = SUN_DIR;

	// ---- sky ----
	if (depth >= 1.0) {
		if (!hasSkylight) { outColor = albedo; return; }   // Nether / End keep their own sky
		vec3 dir = normalize(mat3(gbufferModelViewInverse) * viewPos);
		vec3 sky = skyGradient(dir, sunDir) + sunDisc(dir, sunDir);
		sky += texture(colortex3, texcoord).rgb * (1.0 - rainStrength);   // stars, moon
		vec4 clouds = cloudLayer(dir, sunDir);
		outColor = vec4(mix(sky, clouds.rgb, clouds.a), 1.0);
		return;
	}
	if (mat == MAT_NONE) { outColor = albedo; return; }

	// ---- opaque geometry ----
	vec4 nl = texture(colortex1, texcoord);
	vec3 normal = decodeNormal(nl.rg);
	vec3 shadow;
	vec3 lit = computeLighting(albedo.rgb, viewPos, normal, nl.ba, matData.b, mat, matData.g,
	                           ign(gl_FragCoord.xy), vec3(-1.0), shadow);
	outColor = vec4(lit, 1.0);
}
