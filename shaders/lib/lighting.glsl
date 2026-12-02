// ============================================================================
//  Main lighting model. Requires common, uniforms, settings, distort,
//  atmosphere, shadows.
// ============================================================================

vec3 torchColor() { return toLinear(vec3(1.0, 0.66, 0.38)) * 2.4 * TORCH_BRIGHTNESS; }

// Amount of the "fullbright" floor, 0..1
float darkPlaceAmount(vec2 lm, vec3 sunDir) {
	float cave  = 1.0 - smoothstep(0.0, 0.9, lm.y);                // no sky access
	float night = (1.0 - dayAmount(sunDir.y)) * smoothstep(0.0, 0.9, lm.y);
	return CAVE_BRIGHTNESS * cave + NIGHT_BRIGHTNESS * night;
}

// albedo: linear colour. viewPos/viewNormal: view space.
// shadowIn: pass vec3(-1) to compute shadows here, otherwise the given value is used.
vec3 computeLighting(vec3 albedo, vec3 viewPos, vec3 viewNormal, vec2 lm, float ao,
                     int mat, float emissive, float dither, vec3 shadowIn, out vec3 shadowOut) {
	mat3 toPlayer = mat3(gbufferModelViewInverse);
	vec3 playerPos   = toPlayer * viewPos + gbufferModelViewInverse[3].xyz;
	vec3 worldNormal = normalize(toPlayer * viewNormal);
	vec3 sunDir      = normalize(toPlayer * sunPosition);
	vec3 lightDir    = normalize(toPlayer * shadowLightPosition);

	bool  foliage = mat == MAT_FOLIAGE;
	float NdotL   = dot(worldNormal, lightDir);

	// ---- direct sun / moon light ----
	vec3 lightCol = directLightColor(sunDir);
	float skyGate = smoothstep(0.02, 0.25, lm.y);  // never let sun leak into sealed caves
	vec3 shadow = vec3(0.0);
	if (shadowIn.x >= 0.0) shadow = shadowIn;
	else if ((NdotL > 0.0 || foliage) && skyGate > 0.0 && hasSkylight)
		shadow = getShadow(playerPos, worldNormal, lightDir, dither, foliage);
	shadowOut = shadow;

	float diffuse = max(NdotL, 0.0);
	vec3 subsurface = vec3(0.0);
	vec3 viewDirW = normalize(playerPos);
	if (foliage) {
		// light passes through thin leaves/grass
		diffuse = mix(diffuse, 0.65, 0.55);
	#ifdef SUBSURFACE
		// bright glow when looking towards the sun through leaves
		float sss = pow(max(dot(viewDirW, lightDir), 0.0), 6.0);
		if (sss > 0.001 && hasSkylight) {
			float trans = shadowIn.x >= 0.0 ? 1.0 : foliageTransmission(playerPos + lightDir * 0.05);
			subsurface = lightCol * sss * 1.6 * trans * skyGate * toLinear(vec3(0.85, 1.0, 0.6));
		}
	#endif
	}
	vec3 direct = lightCol * shadow * diffuse * skyGate;

	// ---- ambient sky light ----
	vec3 ambient = skyAmbientColor(sunDir) * lm.y * lm.y * (0.75 + 0.25 * worldNormal.y);
	if (!hasSkylight) ambient = toLinear(fogColor) * 0.25 + vec3(0.04);

	// ---- block light (torches etc.) ----
	float blockL = pow(lm.x, 2.4);
#ifdef HANDHELD_LIGHT
	float held = float(max(heldBlockLightValue, heldBlockLightValue2));
	float handL = clamp((held - length(playerPos)) / 15.0, 0.0, 1.0);
	blockL = max(blockL, pow(handL, 2.4));
#endif
	vec3 block = torchColor() * blockL;

	vec3 light = (ambient + block) * ao + direct + subsurface;

	// ---- "fullbright" floor for caves / night / dark places ----
	float darkAmt = darkPlaceAmount(lm, sunDir) * (1.0 - blindness) * (1.0 - darknessFactor);
	vec3 floorLight = vec3(1.0, 0.98, 0.95) * 1.1 * darkAmt * ao;
	light = max(light, floorLight);
	light = max(light, vec3(nightVision * 0.9));
	light += vec3(0.004);

	vec3 color = albedo * light;
	color += albedo * emissive * EMISSIVE_BRIGHTNESS * 2.0;
	return color;
}
