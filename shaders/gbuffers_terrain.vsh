#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/waving.glsl"

in vec4 mc_Entity;
in vec2 mc_midTexCoord;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 viewNormal;
out vec3 playerPos;
flat out int blockId;

void main() {
	texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
	lmcoord  = remapLightmap((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy);
	glcolor  = gl_Color;
	blockId  = int(mc_Entity.x + 0.5);

	viewNormal = normalize(gl_NormalMatrix * gl_Normal);
	// plants: point normals up so they shade like the ground they stand on
	if (blockId == BLOCK_PLANT || blockId == BLOCK_PLANT_LOWER || blockId == BLOCK_PLANT_UPPER)
		viewNormal = normalize(mat3(gbufferModelView) * vec3(0.0, 1.0, 0.0));

	vec4 pos = gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex);
#ifdef WAVING_PLANTS
	pos.xyz += wavingOffset(pos.xyz + cameraPosition, blockId, texcoord.y < mc_midTexCoord.y);
#endif
	playerPos = pos.xyz;
	gl_Position = gl_ProjectionMatrix * (gbufferModelView * pos);
}
