#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

uniform int renderStage;

/* RENDERTARGETS: 0,3 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSkyExtras;

void main() {
	if (hasSkylight) {
		// Overworld: sky is drawn procedurally in deferred; keep only the stars.
		if (renderStage != MC_RENDER_STAGE_STARS) discard;
		outColor     = vec4(0.0);
		outSkyExtras = vec4(toLinear(glcolor.rgb) * 1.5, glcolor.a);
	} else {
		outColor     = vec4(toLinear(glcolor.rgb), glcolor.a);
		outSkyExtras = vec4(0.0);
	}
}
