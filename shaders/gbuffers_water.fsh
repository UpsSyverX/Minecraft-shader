#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/frame.glsl"
#include "/lib/shadows.glsl"
#include "/lib/lighting.glsl"
#include "/lib/water.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;
in vec3 playerPos;
flat in int blockId;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outMaterial;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	float dither = ign(gl_FragCoord.xy);
	vec3 n = normalize(viewNormal);
	float ao = mix(1.0, glcolor.a, 0.85);

	if (blockId == BLOCK_WATER) {
	#ifdef WATER_WAVES
		vec3 wn = mat3(gbufferModelViewInverse) * n;
		if (abs(wn.y) > 0.5) {
			vec3 waveN = waterNormalWorld(playerPos.xz + cameraPosition.xz);
			waveN.y *= sign(wn.y);
			n = normalize(mat3(gbufferModelView) * waveN);
		}
	#endif
		// The water surface itself is only a faint tint; depth absorption and
		// reflections are added in composite, which is what makes it look deep.
		vec3 albedo = toLinear(glcolor.rgb) * 0.35 + vec3(0.0, 0.015, 0.02);
		vec3 shadow;
		vec3 lit = computeLighting(albedo, viewPos, n, lmcoord, 1.0, MAT_SOLID, 0.0, dither, vec3(-1.0), shadow);
		outColor    = vec4(lit, 0.18);
		outNormal   = vec4(encodeNormal(n), lmcoord);
		outMaterial = vec4(encodeId(MAT_WATER), 0.0, luma(shadow), 1.0);
		return;
	}

	// stained glass, ice, slime, honey, ...
	if (tex.a < 0.01) discard;
	vec3 albedo = toLinear(tex.rgb);
	vec3 shadow;
	vec3 lit = computeLighting(albedo, viewPos, n, lmcoord, ao, MAT_SOLID, 0.0, dither, vec3(-1.0), shadow);
	outColor    = vec4(lit, tex.a);
	outNormal   = vec4(encodeNormal(n), lmcoord);
	outMaterial = vec4(encodeId(MAT_TRANSLUCENT), 0.0, luma(shadow), 0.5);
}
