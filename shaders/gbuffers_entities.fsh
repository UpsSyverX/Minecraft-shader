#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

uniform sampler2D gtexture;
uniform vec4 entityColor;   // red hurt flash / creeper flash

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outMaterial;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (tex.a < 0.1) discard;
	tex.rgb = mix(tex.rgb, entityColor.rgb, entityColor.a);
	outAlbedo   = vec4(toLinear(tex.rgb), tex.a);
	outNormal   = vec4(encodeNormal(normalize(viewNormal)), lmcoord);
	outMaterial = vec4(encodeId(MAT_SOLID), 0.0, 1.0, 0.0);
}
