// Procedural water waves (height field in world space)
float waterHeight(vec2 p) {
	float t = frameTimeCounter;
	float h = 0.0;
	h += sin(dot(p, vec2( 0.80,  0.60)) * 0.9 + t * 1.10) * 0.30;
	h += sin(dot(p, vec2(-0.45,  0.90)) * 1.7 + t * 1.55) * 0.16;
	h += sin(dot(p, vec2( 0.95, -0.30)) * 3.1 + t * 2.30) * 0.07;
	h += (valueNoise(p * 1.6 + vec2(t * 0.55, t * 0.35)) - 0.5) * 0.30;
	h += (valueNoise(p * 4.5 - vec2(t * 0.80, -t * 0.4)) - 0.5) * 0.10;
	return h * (1.0 + rainStrength * 0.6);
}

vec3 waterNormalWorld(vec2 worldXZ) {
	const float e = 0.06;
	float h  = waterHeight(worldXZ);
	float hx = waterHeight(worldXZ + vec2(e, 0.0));
	float hz = waterHeight(worldXZ + vec2(0.0, e));
	float s = 0.09 * WATER_WAVE_HEIGHT;
	return normalize(vec3(-(hx - h) / e * s, 1.0, -(hz - h) / e * s));
}
