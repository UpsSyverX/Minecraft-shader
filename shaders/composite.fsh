#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"
#include "/lib/atmosphere.glsl"
#define FRAME_VARYINGS_IN
#include "/lib/frame.glsl"
#include "/lib/shadows.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D depthtex0;  // with translucents
uniform sampler2D depthtex1;  // without translucents

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 toView(vec2 uv, float depth) {
	return projectAndDivide(gbufferProjectionInverse, vec3(uv, depth) * 2.0 - 1.0);
}
vec3 toScreen(vec3 viewPos) {
	return projectAndDivide(gbufferProjection, viewPos) * 0.5 + 0.5;
}

// Screen space reflections. Returns rgb + hit confidence in a.
vec4 screenSpaceReflection(vec3 viewPos, vec3 dir, float dither) {
	float stepLen = 0.6;
	vec3 pos = viewPos + dir * stepLen * dither;
	for (int i = 0; i < SSR_STEPS; i++) {
		pos += dir * stepLen;
		vec3 sp = toScreen(pos);
		if (sp.x < 0.0 || sp.x > 1.0 || sp.y < 0.0 || sp.y > 1.0 || sp.z > 1.0 || pos.z > -near) break;
		float sceneDepth = texture(depthtex0, sp.xy).r;
		if (sceneDepth >= 1.0) { stepLen *= 1.35; continue; }
		vec3 scenePos = toView(sp.xy, sceneDepth);
		float diff = scenePos.z - pos.z;   // > 0: ray is behind the surface
		if (diff > 0.0 && diff < stepLen * 2.0 + 0.5) {
			// binary refinement
			vec3 a = pos - dir * stepLen, b = pos;
			for (int j = 0; j < 4; j++) {
				vec3 m = (a + b) * 0.5;
				vec3 ms = toScreen(m);
				float md = toView(ms.xy, texture(depthtex0, ms.xy).r).z;
				if (md - m.z > 0.0) b = m; else a = m;
			}
			vec3 hit = toScreen(b);
			vec2 edge = smoothstep(0.0, 0.08, hit.xy) * (1.0 - smoothstep(0.92, 1.0, hit.xy));
			return vec4(texture(colortex0, hit.xy).rgb, edge.x * edge.y);
		}
		stepLen *= 1.35;
	}
	return vec4(0.0);
}

float hgPhase(float cosT, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * PI * pow(1.0 + g2 - 2.0 * g * cosT, 1.5));
}

void main() {
	vec3  color = texture(colortex0, texcoord).rgb;
	float d0 = texture(depthtex0, texcoord).r;
	float d1 = texture(depthtex1, texcoord).r;
	vec4  matData = texture(colortex2, texcoord);
	vec4  nl  = texture(colortex1, texcoord);
	int   mat = decodeId(matData.r);

	vec3 vp0 = toView(texcoord, d0);
	vec3 vp1 = toView(texcoord, d1);
	mat3 toPlayer = mat3(gbufferModelViewInverse);
	vec3 dirW     = normalize(toPlayer * vp0);
	vec3 sunDir   = SUN_DIR;
	vec3 lightDir = LIGHT_DIR;
	float dither  = ign(gl_FragCoord.xy);
	float eyeSky  = float(eyeBrightnessSmooth.y) / 240.0;
	float dist    = length(vp0);
	vec3 lightCol = LIGHT_COLOR;

	// ---- 1. water depth absorption (seen from above) ----
	if (mat == MAT_WATER && isEyeInWater == 0) {
		float waterDepth = d1 >= 1.0 ? 64.0 : length(vp1 - vp0);
		vec3 absorb = exp(-vec3(0.42, 0.10, 0.07) * waterDepth);
		float lmY = nl.a;
		vec3 scatterCol = toLinear(vec3(0.06, 0.22, 0.26)) *
			(SKY_AMBIENT * lmY * lmY + lightCol * 0.15 * matData.b + 0.02);
		color = color * absorb + scatterCol * (1.0 - absorb);
	}

	// ---- 2. reflections: water, glass, wet ground ----
#ifdef WATER_REFLECTIONS
	float reflAmt = 0.0, f0 = 0.02;
	if (mat == MAT_WATER)            { reflAmt = 1.0; f0 = 0.02; }
	else if (mat == MAT_TRANSLUCENT) { reflAmt = 0.6; f0 = 0.04; }
	else if (mat == MAT_SOLID)       { reflAmt = matData.a; f0 = 0.03; }

	if (reflAmt > 0.01 && d0 < 1.0 && !(mat == MAT_WATER && isEyeInWater == 1)) {
		vec3 n = decodeNormal(nl.rg);
		vec3 v = normalize(vp0);
		vec3 r = reflect(v, n);
		float NdotV = max(dot(-v, n), 0.0);
		float fresnel = f0 + (1.0 - f0) * pow(1.0 - NdotV, 5.0);

		vec3 rW = toPlayer * r;
		float skyAccess = smoothstep(0.3, 0.9, nl.a);
		vec3 refl = hasSkylight ? getSky(rW, sunDir, false) * skyAccess + vec3(0.02) * (1.0 - skyAccess)
		                        : toLinear(fogColor) * 0.3;
		vec4 ssr = screenSpaceReflection(vp0, r, dither);
		refl = mix(refl, ssr.rgb, ssr.a);

		// sun glint
		vec3 lv = normalize(shadowLightPosition);
		float spec = pow(max(dot(r, lv), 0.0), mat == MAT_WATER ? 900.0 : 300.0) * (mat == MAT_WATER ? 40.0 : 8.0);
		vec3 sunSpec = lightCol * spec * matData.b * skyAccess;
		if (mat == MAT_SOLID) sunSpec = vec3(0.0);   // no per-pixel shadow stored for puddles

		if (mat == MAT_SOLID) fresnel = min(fresnel, 0.08 + 0.6 * smoothstep(0.3, 0.8, reflAmt));
		color = mix(color, refl, clamp(fresnel * reflAmt, 0.0, 1.0)) + sunSpec;
	}
#endif

	// ---- 3. fog ----
	if (isEyeInWater == 1) {
		vec3 absorb = exp(-vec3(0.30, 0.07, 0.05) * dist);
		vec3 waterFog = toLinear(vec3(0.05, 0.22, 0.28)) * (SKY_AMBIENT * eyeSky + lightCol * 0.1 * eyeSky + 0.08);
		color = color * absorb + waterFog * (1.0 - absorb);
	} else if (isEyeInWater == 2) {
		color = mix(color, toLinear(vec3(1.0, 0.35, 0.05)) * 2.0, 1.0 - exp(-dist * 1.2));
	} else if (isEyeInWater == 3) {
		color = mix(color, vec3(0.75, 0.82, 0.9), 1.0 - exp(-dist * 1.0));
	} else if (d0 < 1.0) {
		if (hasSkylight) {
			vec3 hDir = normalize(vec3(dirW.x, max(dirW.y, 0.0) * 0.6, dirW.z));
			vec3 fogCol = skyGradient(hDir, sunDir);
			// underground: neutral dim haze instead of bright sky colour
			fogCol = mix(vec3(0.06), fogCol, smoothstep(0.1, 0.6, eyeSky));
			float density = 0.0016 * FOG_DENSITY * (1.0 + rainStrength * 5.0) * mix(0.4, 1.0, eyeSky);
			float fog = 1.0 - exp(-dist * density);
			float border = smoothstep(far * 0.7, far, dist);
			color = mix(color, fogCol, max(fog, border));
		} else {
			vec3 fogCol = toLinear(fogColor);
			float fog = 1.0 - exp(-dist * 0.012 * FOG_DENSITY);
			color = mix(color, fogCol, max(fog, smoothstep(far * 0.6, far, dist)));
		}
	}
	// blindness / darkness effects fade to black
	color *= exp(-dist * (blindness + darknessFactor * 0.3) * 0.4);

	// ---- 4. volumetric light: sun shafts through leaves, fences, windows ----
#ifdef VOLUMETRIC_LIGHT
	if (hasSkylight && isEyeInWater == 0) {
		float cosT  = dot(dirW, lightDir);
		float phase = mix(0.06, hgPhase(cosT, 0.65), 0.75);
		float dusk  = sunsetAmount(sunDir.y);
		float caveFade = smoothstep(0.2, 0.7, eyeSky);
		vec3 endPos = toPlayer * vp0 + gbufferModelViewInverse[3].xyz;
		float rayLen = d0 >= 1.0 ? shadowDistance * 0.9 : min(length(endPos), shadowDistance * 0.9);
		float density = 0.0035 * (1.0 + dusk * 2.0 + rainStrength * 2.0);
		float scatter = 1.0 - exp(-rayLen * density);

		// Looking away from the light the rays are nearly invisible: skip the march there
		// and use an average visibility (saves the shadow lookups on most of the screen).
		float vis = 0.75;
		float marchWeight = smoothstep(0.05, 0.1, phase);
		if (marchWeight > 0.0 && caveFade > 0.0) {
			vec3 stepVec = dirW * rayLen / float(VL_SAMPLES);
			vec3 p = gbufferModelViewInverse[3].xyz + stepVec * dither;
			vis = 0.0;
			for (int i = 0; i < VL_SAMPLES; i++) {
				vis += shadowVisibility(p);
				p += stepVec;
			}
			vis = mix(0.75, vis / float(VL_SAMPLES), marchWeight);
		}
		color += lightCol * vis * scatter * phase * 0.6 * VL_STRENGTH * caveFade;
	}
#endif

	outColor = vec4(color, 1.0);
}
