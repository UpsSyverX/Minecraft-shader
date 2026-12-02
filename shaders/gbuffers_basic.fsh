#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

// lines, block outline, leashes...
/* RENDERTARGETS: 0,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outMaterial;

void main() {
	outColor    = vec4(toLinear(glcolor.rgb), glcolor.a);
	outMaterial = vec4(encodeId(MAT_LIT), 0.0, 1.0, 0.0);
}
