#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/frame.glsl"
#include "/lib/shadows.glsl"
#include "/lib/lighting.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

/* RENDERTARGETS: 0,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outMaterial;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (tex.a < 0.1) discard;
	vec3 shadow;
	// no shadow lookup for the hand (it would shadow itself); sky light is used instead
	vec3 lit = computeLighting(toLinear(tex.rgb), viewPos, normalize(viewNormal), lmcoord, 1.0,
	                           MAT_SOLID, 0.0, 0.0, vec3(lmcoord.y), shadow);
	outColor    = vec4(lit, tex.a);
	outMaterial = vec4(encodeId(MAT_LIT), 0.0, 1.0, 1.0);
}
