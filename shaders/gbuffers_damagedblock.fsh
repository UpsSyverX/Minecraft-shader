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

// block breaking cracks: only modulates the albedo, never touches normals/material
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (tex.a < 0.1) discard;
	outColor = vec4(toLinear(tex.rgb), tex.a);
}
