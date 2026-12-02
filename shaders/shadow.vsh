#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/waving.glsl"

uniform mat4 shadowModelViewInverse;

in vec4 mc_Entity;
in vec2 mc_midTexCoord;

out vec2 texcoord;
out vec4 glcolor;
flat out int blockId;

void main() {
	texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
	glcolor  = gl_Color;
	blockId  = int(mc_Entity.x + 0.5);

	vec4 pos = shadowModelViewInverse * (gl_ModelViewMatrix * gl_Vertex); // player space
#ifdef WAVING_PLANTS
	pos.xyz += wavingOffset(pos.xyz + cameraPosition, blockId, texcoord.y < mc_midTexCoord.y);
#endif
	gl_Position = shadowProjection * (shadowModelView * pos);
	gl_Position.xyz = distortShadow(gl_Position.xyz);
}
