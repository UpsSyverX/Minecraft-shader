uniform vec2 resolution;
uniform float skyLight;
void main() {
	vec2 uv = gl_FragCoord.xy / resolution;
	vec3 vpFar = projectAndDivide(gbufferProjectionInverse, vec3(uv * 2.0 - 1.0, 1.0));
	vec3 rd = normalize(mat3(gbufferModelViewInverse) * vpFar);
	vec3 ro = gbufferModelViewInverse[3].xyz;
	Hit h = traceScene(ro, rd, false);
	if (h.kind == 0) discard;
	vec3 p = ro + rd * h.t;
	vec3 base; int id = -1; float ao = 1.0;
	if (h.kind == 1) { float n = valueNoise((p.xz + 100.0) * 1.7); base = mix(vec3(0.33,0.52,0.20), vec3(0.42,0.60,0.25), n); }
	else if (h.kind == 2) base = vec3(0.86, 0.80, 0.58);
	else if (h.kind == 4) { base = vec3(0.24, 0.47, 0.14) * (0.85 + 0.3 * hash12(floor(p.xz * 4.0))); id = BLOCK_LEAVES; }
	else if (h.sub == 0) base = vec3(0.52) * (0.9 + 0.2 * hash12(floor(p.xy * 4.0 + p.z)));
	else if (h.sub == 1) base = vec3(0.42, 0.31, 0.20);
	else if (h.sub == 2) { base = vec3(0.98, 0.85, 0.50); id = BLOCK_EMISSIVE; }
	else base = vec3(0.62, 0.48, 0.30);
	// set the "varyings" of gbuffers_terrain.fsh
	texcoord = vec2(0.5);
	glcolor = vec4(base, ao);
	viewNormal = mat3(gbufferModelView) * h.n;
	playerPos = p;
	blockId = id;
	float under = (p.x > -11.0 && p.x < -6.0 && p.z > -21.0 && p.z < -16.0 && p.y < 1.3) ? 0.9 : 1.0;
	lmcoord = vec2(h.sub == 2 && h.kind == 3 ? 1.0 : 0.0, skyLight * under);
	terrain_main();
	vec4 clip = gbufferProjection * (gbufferModelView * vec4(p, 1.0));
	gl_FragDepth = clip.z / clip.w * 0.5 + 0.5;
}
