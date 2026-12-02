// ============================================================================
//  Shared constants and helpers
// ============================================================================

// ---- block ids (see block.properties) ----
#define BLOCK_PLANT        10001  // short plants: top vertices wave
#define BLOCK_PLANT_LOWER  10002  // lower half of tall plants
#define BLOCK_PLANT_UPPER  10003  // upper half of tall plants
#define BLOCK_LEAVES       10004
#define BLOCK_VINE         10005
#define BLOCK_WATER        10008
#define BLOCK_LAVA         10009
#define BLOCK_EMISSIVE     10010
#define BLOCK_GLASS        10011
#define BLOCK_ICE          10012


// ---- material ids written to colortex2.r ----
#define MAT_NONE        0   // nothing / sky
#define MAT_SOLID       1   // lit in deferred
#define MAT_FOLIAGE     2   // lit in deferred with subsurface scattering
#define MAT_EMISSIVE    3   // lit in deferred + glow
#define MAT_LIT         4   // already shaded (particles, hand, lines...)
#define MAT_WATER       5
#define MAT_TRANSLUCENT 6   // stained glass, ice, slime...

const float PI = 3.14159265359;

float encodeId(int id)    { return float(id) / 255.0; }
int   decodeId(float v)   { return int(v * 255.0 + 0.5); }

float luma(vec3 c)        { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3  toLinear(vec3 c)    { return pow(max(c, 0.0), vec3(2.2)); }
vec3  toGamma(vec3 c)     { return pow(max(c, 0.0), vec3(1.0 / 2.2)); }

// Octahedral normal encoding (unit vector -> [0,1]^2)
vec2 octWrap(vec2 v) {
	return (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0);
}
vec2 encodeNormal(vec3 n) {
	n /= abs(n.x) + abs(n.y) + abs(n.z);
	n.xy = n.z >= 0.0 ? n.xy : octWrap(n.xy);
	return n.xy * 0.5 + 0.5;
}
vec3 decodeNormal(vec2 f) {
	f = f * 2.0 - 1.0;
	vec3 n = vec3(f.x, f.y, 1.0 - abs(f.x) - abs(f.y));
	float t = clamp(-n.z, 0.0, 1.0);
	n.x += n.x >= 0.0 ? -t : t;
	n.y += n.y >= 0.0 ? -t : t;
	return normalize(n);
}

// Interleaved gradient noise - cheap, good-looking per-pixel dither
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float valueNoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i),                  hash12(i + vec2(1.0, 0.0)), u.x),
	           mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec3 projectAndDivide(mat4 m, vec3 p) {
	vec4 h = m * vec4(p, 1.0);
	return h.xyz / h.w;
}

// Minecraft lightmap coords come in ~[1/32, 31/32]; remap to [0,1]
vec2 remapLightmap(vec2 lm) {
	return clamp((lm * 33.05 / 32.0) - 1.05 / 32.0, 0.0, 1.0);
}
