#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

uniform sampler2D gtexture;
uniform int renderStage;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

/* RENDERTARGETS: 0,3 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSkyExtras;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (hasSkylight) {
		// The square vanilla sun is replaced by a round procedural one; the moon keeps its phases.
		if (renderStage != MC_RENDER_STAGE_MOON) discard;
		outColor     = vec4(0.0);
		outSkyExtras = vec4(toLinear(tex.rgb) * 2.5, tex.a);
	} else {
		outColor     = vec4(toLinear(tex.rgb), tex.a);   // End sky etc.
		outSkyExtras = vec4(0.0);
	}
}
