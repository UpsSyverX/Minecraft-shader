#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex4;   // quarter-res bloom from composite2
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

void main() {
	vec3 color = texture(colortex0, texcoord).rgb;

#ifdef BLOOM
	vec2 halfTexel = 0.5 / vec2(viewWidth, viewHeight);   // keep bilinear inside the 1/4-res region
	vec3 bloom = texture(colortex4, min(texcoord * 0.25, vec2(0.25) - halfTexel)).rgb;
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
