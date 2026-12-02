uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjectionInverse;
uniform float smRes;
void main() {
	vec2 d = gl_FragCoord.xy / smRes * 2.0 - 1.0;              // distorted ndc
	float a = SHADOW_DISTORT, b = 1.0 - SHADOW_DISTORT;
	float r = length(d);
	vec2 ndc = d * b / max(1.0 - a * r, 1e-4);                 // undistort
	vec3 o = projectAndDivide(shadowProjectionInverse, vec3(ndc, -1.0));
	vec3 f = projectAndDivide(shadowProjectionInverse, vec3(ndc,  1.0));
	vec3 ro = (shadowModelViewInverse * vec4(o, 1.0)).xyz;
	vec3 rd = normalize((shadowModelViewInverse * vec4(f, 1.0)).xyz - ro);
	Hit h = traceScene(ro, rd, true);
	if (h.kind == 0) { gl_FragDepth = 1.0; shadowColorOut = vec4(1.0); return; }
	vec3 p = ro + rd * h.t;
	vec4 sc = shadowProjection * (shadowModelView * vec4(p, 1.0));
	gl_FragDepth = sc.z * SHADOW_Z_SCALE * 0.5 + 0.5;
	shadowColorOut = vec4(1.0);
}
