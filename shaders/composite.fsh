#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/atmosphere.glsl"
#define FRAME_VARYINGS_IN
#include "/lib/frame.glsl"
#include "/lib/shadows.glsl"

// Volumetric light (sun shafts through leaves, fences, windows), rendered at half
// resolution (scale.composite=0.5) and blurred while upsampling in composite1.
/*
const int colortex5Format = RGBA16F;
*/
const bool colortex5Clear = false;

uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 outVL;

float hgPhase(float cosT, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * PI * pow(1.0 + g2 - 2.0 * g * cosT, 1.5));
}

void main() {
	vec3 color = vec3(0.0);
#ifdef VOLUMETRIC_LIGHT
	if (hasSkylight && isEyeInWater == 0) {
		float d0 = texture(depthtex0, texcoord).r;
		vec3 vp0 = projectAndDivide(gbufferProjectionInverse, vec3(texcoord, d0) * 2.0 - 1.0);
		mat3 toPlayer = mat3(gbufferModelViewInverse);
		vec3 dirW     = normalize(toPlayer * vp0);
		vec3 sunDir   = SUN_DIR;
		vec3 lightDir = LIGHT_DIR;
		vec3 lightCol = LIGHT_COLOR;
		float dither  = ign(gl_FragCoord.xy);
		float eyeSky  = float(eyeBrightnessSmooth.y) / 240.0;
		float cosT  = dot(dirW, lightDir);
		float phase = mix(0.06, hgPhase(cosT, 0.65), 0.75);
		float dusk  = sunsetAmount(sunDir.y);
		float caveFade = smoothstep(0.2, 0.7, eyeSky);
		vec3 endPos = toPlayer * vp0 + gbufferModelViewInverse[3].xyz;
		float rayLen = d0 >= 1.0 ? shadowDistance * 0.9 : min(length(endPos), shadowDistance * 0.9);
		float density = 0.0035 * (1.0 + dusk * 2.0 + rainStrength * 2.0);
		float scatter = 1.0 - exp(-rayLen * density);

		// Looking away from the light the rays are nearly invisible: skip the march there
		// and use an average visibility (saves the shadow lookups on most of the screen).
		float vis = 0.75;
		float marchWeight = smoothstep(0.05, 0.1, phase);
		if (marchWeight > 0.0 && caveFade > 0.0) {
			vec3 stepVec = dirW * rayLen / float(VL_SAMPLES);
			vec3 p = gbufferModelViewInverse[3].xyz + stepVec * dither;
			vis = 0.0;
			for (int i = 0; i < VL_SAMPLES; i++) {
				vis += shadowVisibility(p);
				p += stepVec;
			}
			vis = mix(0.75, vis / float(VL_SAMPLES), marchWeight);
		}
		color += lightCol * vis * scatter * phase * 0.6 * VL_STRENGTH * caveFade;
	}
#endif
	outVL = vec4(color, 1.0);
}
