#version 330 compatibility
#include "/lib/common.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec4 glcolor;
flat in int blockId;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 shadowColorOut;

void main() {
	// water doesn't cast a shadow (light under water is handled by absorption instead)
	if (blockId == BLOCK_WATER) discard;
	vec4 c = texture(gtexture, texcoord) * glcolor;
	if (c.a < 0.1) discard;
	shadowColorOut = c;
}
