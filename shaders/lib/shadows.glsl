// ============================================================================
//  Soft, colored shadows (PCF with a rotated Vogel disk).
//  Requires common, uniforms, settings, distort.
// ============================================================================
uniform sampler2D shadowtex0;    // everything (incl. stained glass)
uniform sampler2D shadowtex1;    // opaque only
uniform sampler2D shadowcolor0;  // colour of translucent shadow casters

vec2 vogelDisk(int i, int n, float phi) {
	float r = sqrt((float(i) + 0.5) / float(n));
	float a = float(i) * 2.39996323 + phi;
	return r * vec2(cos(a), sin(a));
}

// Projects a player-space position into distorted shadow-map space ([0,1]^3).
// Returns false when outside the shadow map.
bool toShadowSpace(vec3 playerPos, out vec3 shadowPos, out float distortF, out float edge) {
	vec4 sc = shadowProjection * (shadowModelView * vec4(playerPos, 1.0));
	distortF = shadowDistortFactor(sc.xy);
	edge = max(abs(sc.x), abs(sc.y));
	shadowPos = distortShadow(sc.xyz) * 0.5 + 0.5;
	return edge < 1.0 && shadowPos.z > 0.0 && shadowPos.z < 1.0;
}

vec3 getShadow(vec3 playerPos, vec3 worldNormal, vec3 lightDir, float dither, bool foliage) {
	// normal-offset bias, scaled with the (distorted) texel size at this spot
	vec4 sc0 = shadowProjection * (shadowModelView * vec4(playerPos, 1.0));
	float df0 = shadowDistortFactor(sc0.xy);
	float texelWorld = 2.0 * shadowDistance / float(shadowMapResolution) * df0;
	vec3 offset = foliage ? lightDir * texelWorld * 1.5 : worldNormal * texelWorld * 1.6;

	vec3 pos; float distortF; float edge;
	if (!toShadowSpace(playerPos + offset, pos, distortF, edge)) return vec3(1.0);
	pos.z -= foliage ? 0.0004 : 0.00006;

	float radius = max(0.06 * SHADOW_SOFTNESS / (2.0 * shadowDistance * distortF),
	                   1.0 / float(shadowMapResolution));

	vec3 result = vec3(0.0);
	float phi = dither * 2.0 * PI;
	for (int i = 0; i < SHADOW_SAMPLES; i++) {
		vec2 uv = pos.xy + vogelDisk(i, SHADOW_SAMPLES, phi) * radius;
		float opaque = step(pos.z, texture(shadowtex1, uv).r);
	#ifdef COLORED_SHADOWS
		float anything = step(pos.z, texture(shadowtex0, uv).r);
		vec3 tint = toLinear(texture(shadowcolor0, uv).rgb);
		result += opaque * mix(tint, vec3(1.0), anything);
	#else
		result += vec3(opaque);
	#endif
	}
	result /= float(SHADOW_SAMPLES);

	// fade out at the edge of the shadow distance instead of a hard cut
	return mix(result, vec3(1.0), smoothstep(0.85, 1.0, edge));
}

// Single tap, used by volumetric light
float shadowVisibility(vec3 playerPos) {
	vec3 pos; float distortF; float edge;
	if (!toShadowSpace(playerPos, pos, distortF, edge)) return 1.0;
	return step(pos.z - 0.0002, texture(shadowtex1, pos.xy).r);
}

// How much light makes it through thin foliage: compares the receiver depth with the
// first occluder in the shadow map and attenuates by the thickness in between (in blocks).
float foliageTransmission(vec3 playerPos) {
	vec3 pos; float distortF; float edge;
	if (!toShadowSpace(playerPos, pos, distortF, edge)) return 1.0;
	float occluder = texture(shadowtex1, pos.xy).r;
	const float depthPerBlock = SHADOW_Z_SCALE * 0.5 / 256.0 * 2.0;   // shadow depth units per block (approx.)
	float thickness = max(pos.z - occluder, 0.0) / depthPerBlock;
	return exp(-thickness * 0.9);
}
