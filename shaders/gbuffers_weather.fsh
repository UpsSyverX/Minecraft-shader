#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 viewPos;

// Rain and snow: thin, slightly translucent streaks lit by the sky
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
	vec4 tex = texture(gtexture, texcoord) * glcolor;
	if (tex.a < 0.02) discard;
	vec3 sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
	vec3 light = skyAmbientColor(sunDir) * 1.8 + vec3(0.03) + vec3(1.00000, 0.40086, 0.11899) /* srgb 1.0, 0.66, 0.38 */ * pow(lmcoord.x, 2.4);
	outColor = vec4(toLinear(tex.rgb) * light, tex.a * 0.45);
}
