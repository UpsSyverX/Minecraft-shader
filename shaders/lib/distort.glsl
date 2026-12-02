// Shadow map distortion: spends more resolution close to the player.
#define SHADOW_DISTORT 0.85
#define SHADOW_Z_SCALE 0.4

float shadowDistortFactor(vec2 p) {
	return length(p) * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
}
vec3 distortShadow(vec3 p) {
	p.xy /= shadowDistortFactor(p.xy);
	p.z  *= SHADOW_Z_SCALE;
	return p;
}
