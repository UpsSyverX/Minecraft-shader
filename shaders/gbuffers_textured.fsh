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

// particles and other simple textured geometry: shaded right here
/* RENDERTARGETS: 0,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outMaterial;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (tex.a < 0.1) discard;
	vec3 shadow;
	// particles can cover the screen many times over (smoke, rain splashes):
	// one hardware-filtered shadow tap is plenty for them
	vec3 playerPos = mat3(gbufferModelViewInverse) * viewPos + gbufferModelViewInverse[3].xyz;
	vec3 particleShadow = vec3(shadowVisibility(playerPos));
	// particles face the camera, so treat them like foliage (lit from any side)
	vec3 lit = computeLighting(toLinear(tex.rgb), viewPos, normalize(viewNormal), lmcoord, 1.0,
	                           MAT_FOLIAGE, 0.0, 0.0, particleShadow, shadow);
	outColor    = vec4(lit, tex.a);
	// alpha 0/1 so blending never produces an in-between material id
	outMaterial = vec4(encodeId(MAT_LIT), 0.0, 1.0, tex.a > 0.5 ? 1.0 : 0.0);
}
