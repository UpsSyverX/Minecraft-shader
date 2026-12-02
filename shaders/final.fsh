#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

const bool colortex0MipmapEnabled = true;   // used for cheap bloom

uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;

in vec2 texcoord;

layout(location = 0) out vec4 outColor;

// ACES fitted curve (Stephen Hill)
const mat3 ACESIn  = mat3(0.59719, 0.07600, 0.02840,
                          0.35458, 0.90834, 0.13383,
                          0.04823, 0.01566, 0.83777);
const mat3 ACESOut = mat3( 1.60475, -0.10208, -0.00327,
                          -0.53108,  1.10813, -0.07276,
                          -0.07367, -0.00605,  1.07602);
vec3 acesFitted(vec3 c) {
	c = ACESIn * c;
	vec3 a = c * (c + 0.0245786) - 0.000090537;
	vec3 b = c * (0.983729 * c + 0.4329510) + 0.238081;
	return clamp(ACESOut * (a / b), 0.0, 1.0);
}

vec3 bloomTap(float lod) {
	vec2 px = exp2(lod) / vec2(viewWidth, viewHeight);
	vec3 s = textureLod(colortex0, texcoord, lod).rgb * 4.0;
	s += textureLod(colortex0, texcoord + vec2( px.x, 0.0), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2(-px.x, 0.0), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2(0.0,  px.y), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2(0.0, -px.y), lod).rgb;
	return s / 8.0;
}

void main() {
	vec3 color = texture(colortex0, texcoord).rgb;

#ifdef BLOOM
	vec3 bloom = bloomTap(2.0) * 0.30 + bloomTap(3.0) * 0.25 + bloomTap(4.0) * 0.20
	           + bloomTap(5.0) * 0.15 + bloomTap(6.0) * 0.10;
	color = mix(color, bloom, BLOOM_STRENGTH);
#endif

	color *= EXPOSURE * 1.25;
	color = toGamma(acesFitted(color));

	// gentle grading (in display space)
	color = mix(vec3(luma(color)), color, SATURATION);
	color = clamp((color - 0.5) * CONTRAST + 0.5, 0.0, 1.0);

	vec2 vc = texcoord - 0.5;
	color *= 1.0 - dot(vc, vc) * VIGNETTE * 1.6;

	color += (ign(gl_FragCoord.xy) - 0.5) / 255.0;   // dither against banding
	outColor = vec4(color, 1.0);
}
