#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

// Lightning bolts: bright blue-white core, glows through bloom
/* RENDERTARGETS: 0,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outMaterial;

void main() {
	vec3 bolt = vec3(0.53105, 0.64623, 1.00000) /* srgb 0.75, 0.82, 1.0 */ * 40.0 * max(glcolor.a, 0.3);
	outColor    = vec4(bolt, 1.0);
	outMaterial = vec4(encodeId(MAT_LIT), 0.0, 1.0, 1.0);
}
