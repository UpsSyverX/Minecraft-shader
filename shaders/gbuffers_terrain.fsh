#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 playerPos;
flat in int blockId;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outMaterial;

void main() {
	vec4 tex = texture(gtexture, texcoord);
	if (tex.a < 0.1) discard;

	// separateAo=true: rgb = biome tint, a = vanilla ambient occlusion
	vec3 albedo = toLinear(tex.rgb * glcolor.rgb);
	float ao = mix(1.0, glcolor.a, 0.85);

	int mat = MAT_SOLID;
	float emissive = 0.0;
	if (blockId == BLOCK_PLANT || blockId == BLOCK_PLANT_LOWER || blockId == BLOCK_PLANT_UPPER ||
	    blockId == BLOCK_LEAVES || blockId == BLOCK_VINE) {
		mat = MAT_FOLIAGE;
	} else if (blockId == BLOCK_LAVA) {
		mat = MAT_EMISSIVE; emissive = 1.0;
	} else if (blockId == BLOCK_EMISSIVE) {
		mat = MAT_EMISSIVE;
		// only the bright parts of e.g. a torch texture glow
		emissive = smoothstep(0.35, 0.85, luma(tex.rgb));
	}

	// ---- rain puddles / wet ground ----
	float reflectivity = 0.0;
#ifdef RAIN_PUDDLES
	vec3 worldNormal = mat3(gbufferModelViewInverse) * viewNormal;
	float exposedToRain = smoothstep(0.88, 0.97, lmcoord.y) * wetness;
	if (exposedToRain > 0.001 && mat == MAT_SOLID) {
		vec2 wp = playerPos.xz + cameraPosition.xz;
		float puddle = smoothstep(0.55, 0.68, valueNoise(wp * 0.35) * 0.65 + valueNoise(wp * 1.3) * 0.35);
		float up = smoothstep(0.9, 0.99, worldNormal.y);
		float wet = exposedToRain;                        // everything gets a bit darker
		albedo *= mix(1.0, 0.65, wet * (0.5 + 0.5 * up));
		reflectivity = up * exposedToRain * mix(0.06, 0.8, puddle);
	}
#endif

	outAlbedo   = vec4(albedo, 1.0);
	outNormal   = vec4(encodeNormal(normalize(viewNormal)), lmcoord);
	outMaterial = vec4(encodeId(mat), emissive, ao, reflectivity);
}
