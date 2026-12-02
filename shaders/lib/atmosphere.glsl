// ============================================================================
//  Sky, sun, clouds and light colours.
//  Requires lib/common.glsl, lib/uniforms.glsl and lib/settings.glsl.
//  All colours are linear HDR.
// ============================================================================

// Height of the sun above the horizon (-1..1) -> how much "golden hour" there is.
float sunsetAmount(float sunH) {
	float x = (sunH - 0.035) / 0.11;
	return exp(-x * x);
}
float dayAmount(float sunH)   { return smoothstep(-0.12, 0.18, sunH); }

// Rapid flicker while a lightning bolt exists
float lightningFlash() {
	if (lightningBoltPosition.w < 0.5) return 0.0;
	float f = hash12(vec2(floor(frameTimeCounter * 14.0), 7.0));
	return f > 0.35 ? f : 0.0;
}

// --- Sunset palette --------------------------------------------------------
// A vivid, almost painted dusk: a golden horizon blending into coral, hot pink
// and magenta, then a deep violet at the zenith. Colours are authored in sRGB.
vec3 sunsetGradient(float h, float towardSun) {
	vec3 gold    = vec3(1.00000, 0.48544, 0.07074) /* srgb 1.00, 0.72, 0.30 */;
	vec3 coral   = vec3(1.00000, 0.17261, 0.11899) /* srgb 1.00, 0.45, 0.38 */;
	vec3 pink    = vec3(1.00000, 0.08153, 0.34935) /* srgb 1.00, 0.32, 0.62 */;
	vec3 magenta = vec3(0.51560, 0.04737, 0.51560) /* srgb 0.74, 0.25, 0.74 */;
	vec3 violet  = vec3(0.04330, 0.01124, 0.21764) /* srgb 0.24, 0.13, 0.50 */;

	h = clamp(h, 0.0, 1.0);
	vec3 c = gold;
	c = mix(c, coral,   smoothstep(0.00, 0.10, h));
	c = mix(c, pink,    smoothstep(0.08, 0.24, h));
	c = mix(c, magenta, smoothstep(0.20, 0.45, h));
	c = mix(c, violet,  smoothstep(0.40, 0.95, h));

	// The side of the sky facing away from the sun stays pink/purple and darker
	vec3 away = mix(vec3(0.69939, 0.13321, 0.34935) /* srgb 0.85, 0.40, 0.62 */, violet, smoothstep(0.0, 0.6, h));
	c = mix(away * 0.55, c, 0.35 + 0.65 * towardSun);

	// saturation control
	c = mix(vec3(luma(c)), c, SUNSET_SATURATION);
	return c;
}

vec3 skyGradient(vec3 dir, vec3 sunDir) {
	float sunH  = sunDir.y;
	float day   = dayAmount(sunH);
	float dusk  = sunsetAmount(sunH);
	float h     = max(dir.y, 0.0);
	float horizon = pow(1.0 - h, 3.0);
	float cosT  = dot(dir, sunDir);
	float towardSun = pow(cosT * 0.5 + 0.5, 2.0);

	vec3 zenithDay    = vec3(0.05610, 0.21764, 0.83240) /* srgb 0.27, 0.50, 0.92 */;
	vec3 horizonDay   = vec3(0.48544, 0.68142, 0.95653) /* srgb 0.72, 0.84, 0.98 */;
	vec3 zenithNight  = vec3(0.00063, 0.00109, 0.00631) /* srgb 0.035, 0.045, 0.10 */;
	vec3 horizonNight = vec3(0.00288, 0.00386, 0.01540) /* srgb 0.07, 0.08, 0.15 */;

	vec3 col = mix(mix(zenithNight, zenithDay, day), mix(horizonNight, horizonDay, day), horizon);
	col = mix(col, sunsetGradient(h, towardSun), dusk);

	// soft glow around the sun (Mie-ish)
	float glow = pow(max(cosT, 0.0), 6.0) * 0.35 + pow(max(cosT, 0.0), 48.0) * 0.6;
	vec3 glowCol = mix(vec3(1.0, 0.85, 0.65), vec3(1.00000, 0.26841, 0.04737) /* srgb 1.0, 0.55, 0.25 */, dusk);
	col += glowCol * glow * smoothstep(-0.1, 0.05, sunH) * (0.5 + dusk);

	// below the horizon fade towards a darker "ground haze"
	if (dir.y < 0.0) col *= mix(1.0, 0.45, smoothstep(0.0, 0.4, -dir.y));

	// rain/storm: grey, darker
	vec3 stormy = vec3(luma(col)) * mix(0.55, 0.3, thunderStrength);
	col = mix(col, stormy, rainStrength * 0.85);

	col += vec3(0.55, 0.6, 0.9) * lightningFlash() * 0.6 * rainStrength;
	return col * 1.6;
}

// --- Sun and light colours -------------------------------------------------
vec3 sunColor(float sunH) {
	vec3 low  = vec3(1.00000, 0.23725, 0.06078) /* srgb 1.00, 0.52, 0.28 */;
	vec3 high = vec3(1.00000, 0.89329, 0.75485) /* srgb 1.00, 0.95, 0.88 */;
	return mix(low, high, smoothstep(0.02, 0.4, sunH));
}
vec3 moonColor() { return vec3(0.26841, 0.38762, 0.89329) /* srgb 0.55, 0.65, 0.95 */ * 0.12; }

// Colour of the direct (shadow-casting) light: sun by day, moon by night
vec3 directLightColor(vec3 sunDir) {
	float sunH = sunDir.y;
	vec3 c = sunH > 0.0 ? sunColor(sunH) * SUN_BRIGHTNESS : moonColor();
	c *= smoothstep(0.0, 0.05, abs(sunH));            // no popping when sun/moon swap
	c *= 1.0 - rainStrength * 0.88;
	return c;
}

// Sky ambient light (what lights shadowed areas outdoors)
vec3 skyAmbientColor(vec3 sunDir) {
	float sunH = sunDir.y;
	float day  = dayAmount(sunH);
	float dusk = sunsetAmount(sunH);
	vec3 c = mix(vec3(0.02899, 0.04330, 0.11899) /* srgb 0.20, 0.24, 0.38 */ * 0.25, vec3(0.51560, 0.64623, 0.91411) /* srgb 0.74, 0.82, 0.96 */ * 0.5, day);
	c = mix(c, vec3(0.69939, 0.21764, 0.45626) /* srgb 0.85, 0.50, 0.70 */ * 0.40, dusk * 0.6);
	c = mix(c, vec3(luma(c)) * 0.75, rainStrength * 0.6);
	c += vec3(0.5, 0.55, 0.8) * lightningFlash() * rainStrength;
	return c * AMBIENT_BRIGHTNESS;
}

// --- Sun disc --------------------------------------------------------------
vec3 sunDisc(vec3 dir, vec3 sunDir) {
	float cosT = dot(dir, sunDir);
	float radius = 0.022 * SUN_SIZE;              // angular radius (radians)
	if (cosT < cos(radius * 1.2)) return vec3(0.0);   // cheap reject before acos
	float theta = acos(min(cosT, 1.0));
	float r = theta / radius;
	float disc = 1.0 - smoothstep(0.92, 1.0, r);
	float limb = pow(max(1.0 - r * r, 0.0), 0.35);  // limb darkening -> looks round, not flat
	return sunColor(sunDir.y) * disc * mix(0.6, 1.0, limb) * 60.0 * (1.0 - rainStrength);
}

// --- Clouds ------------------------------------------------------------------
// fbm split in two so clear sky can exit after the 2 cheap low-frequency octaves
const mat2 cloudRot = mat2(0.8, -0.6, 0.6, 0.8);
float cloudFbmLow(vec2 p, out vec2 pNext) {
	float v = 0.5 * valueNoise(p);
	p = cloudRot * p * 2.03 + 11.7;
	v += 0.25 * valueNoise(p);
	pNext = cloudRot * p * 2.03 + 11.7;
	return v;
}
float cloudFbmHigh(vec2 p, int octaves) {          // octaves 3.., amplitude starts at 0.125
	float v = 0.0, a = 0.125;
	for (int i = 0; i < octaves; i++) {
		v += a * valueNoise(p);
		p = cloudRot * p * 2.03 + 11.7;
		a *= 0.5;
	}
	return v;
}
const float CLOUD_HIGH_MAX = 0.125 + 0.0625 + 0.03125;   // max contribution of 3 high octaves

// rgb = cloud colour, a = opacity
vec4 cloudLayer(vec3 dir, vec3 sunDir) {
#ifndef CLOUDS
	return vec4(0.0);
#else
	float heightAbove = CLOUD_HEIGHT - cameraPosition.y;
	if (dir.y < 0.01 || heightAbove <= 0.0) return vec4(0.0);

	float dist = heightAbove / dir.y;
	vec2  pos  = cameraPosition.xz + dir.xz * dist;
	vec2  wind = vec2(frameTimeCounter * 2.0, frameTimeCounter * 0.6);
	vec2  p    = (pos + wind) * 0.0016;

	float coverage = mix(CLOUD_COVERAGE, 0.95, rainStrength);
	vec2 pHigh;
	float d = cloudFbmLow(p, pHigh);
	if (d + CLOUD_HIGH_MAX < 1.0 - coverage) return vec4(0.0);   // clear sky: early out
	d += cloudFbmHigh(pHigh, 3);
	float density = smoothstep(1.0 - coverage, 1.0 - coverage + 0.28, d);
	if (density <= 0.001) return vec4(0.0);

	// fake self shadowing: compare with density a little towards the sun (cheaper 3-octave lookup)
	vec2 toSun = normalize(sunDir.xz + 1e-4) * 0.06;
	vec2 pHigh2;
	float d2 = cloudFbmLow(p + toSun, pHigh2) + cloudFbmHigh(pHigh2, 1) + 0.04;
	float lit = clamp(0.55 + (d - d2) * 3.5, 0.0, 1.0);

	vec3 lightCol = directLightColor(sunDir) / SUN_BRIGHTNESS * 1.6;
	vec3 ambCol   = skyGradient(vec3(0.0, 1.0, 0.0), sunDir) * 0.7;
	// golden hour: clouds pick up the pink/orange of the sunset
	float dusk = sunsetAmount(sunDir.y);
	lightCol = mix(lightCol, vec3(1.00000, 0.17261, 0.17261) /* srgb 1.0, 0.45, 0.45 */ * 1.4, dusk * 0.6);

	vec3 col = ambCol + lightCol * lit;
	// silver lining when looking towards the sun
	col += lightCol * pow(max(dot(dir, sunDir), 0.0), 12.0) * (1.0 - density) * 2.0;
	col = mix(col, vec3(luma(col)) * 0.5, rainStrength * 0.7);

	float fade = smoothstep(0.01, 0.15, dir.y) * exp(-dist * 0.00012);
	return vec4(col, density * fade * 0.92);
#endif
}

// Full sky: gradient + sun + clouds. includeSun=false for reflections that add their own highlight.
vec3 getSky(vec3 dir, vec3 sunDir, bool includeSun) {
	vec3 col = skyGradient(dir, sunDir);
	if (includeSun) col += sunDisc(dir, sunDir);
	vec4 clouds = cloudLayer(dir, sunDir);
	col = mix(col, clouds.rgb, clouds.a);
	return col;
}
