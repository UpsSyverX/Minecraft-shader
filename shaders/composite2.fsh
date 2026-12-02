#version 330 compatibility
#include "/lib/settings.glsl"

// Bloom, rendered at 1/4 x 1/4 resolution (see scale.composite2 in shaders.properties):
// 1/16th of the pixels of a full-screen pass.
/*
const int colortex4Format = RGBA16F;
*/
const bool colortex4Clear = false;
const bool colortex0MipmapEnabled = true;

uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;

in vec2 texcoord;

/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 outBloom;

vec3 bloomTap(float lod) {
	// 4 bilinear taps on the diagonals = smooth 4x4 tent on that mip level
	vec2 px = exp2(lod) / vec2(viewWidth, viewHeight) * 0.75;
	vec3 s = textureLod(colortex0, texcoord + vec2( px.x,  px.y), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2(-px.x,  px.y), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2( px.x, -px.y), lod).rgb;
	s += textureLod(colortex0, texcoord + vec2(-px.x, -px.y), lod).rgb;
	return s * 0.25;
}

void main() {
#ifdef BLOOM
	vec3 bloom = bloomTap(2.0) * 0.30 + bloomTap(3.0) * 0.25 + bloomTap(4.0) * 0.20
	           + bloomTap(5.0) * 0.15 + bloomTap(6.0) * 0.10;
	outBloom = vec4(bloom, 1.0);
#else
	outBloom = vec4(0.0);
#endif
}
