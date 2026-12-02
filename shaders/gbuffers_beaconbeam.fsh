#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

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
	if (tex.a < 0.02) discard;
	outColor    = vec4(toLinear(tex.rgb) * 4.0, tex.a);
	outMaterial = vec4(encodeId(MAT_LIT), 0.0, 1.0, tex.a > 0.5 ? 1.0 : 0.0);
}
