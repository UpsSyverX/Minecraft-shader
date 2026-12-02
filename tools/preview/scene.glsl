// ---- tiny raytraced test scene in player space (camera at origin, ground at y=-1.7) ----
const int NB = 20;
uniform vec3 boxMin[NB];
uniform vec3 boxMax[NB];
uniform int  boxMat[NB];   // 0 stone, 1 trunk, 2 glowstone, 3 fence wood
uniform int  numBoxes;
const vec3 pitMin = vec3(-4.0, -4.7, -16.0), pitMax = vec3(6.0, -1.7, -7.0);
const vec3 canMin = vec3(-11.0, 1.3, -21.0); // canopy 5x4x5 voxels

struct Hit { float t; vec3 n; int kind; int sub; };   // kind: 0 none,1 ground,2 pit,3 box,4 leaf

vec2 slab(vec3 ro, vec3 rd, vec3 bmin, vec3 bmax, out vec3 nEnter, out vec3 nExit) {
	vec3 inv = 1.0 / rd;
	vec3 t0 = (bmin - ro) * inv, t1 = (bmax - ro) * inv;
	vec3 tmin = min(t0, t1), tmax = max(t0, t1);
	float tn = max(max(tmin.x, tmin.y), tmin.z);
	float tf = min(min(tmax.x, tmax.y), tmax.z);
	nEnter = -sign(rd) * step(tmin.yzx, tmin) * step(tmin.zxy, tmin);
	nExit  = -sign(rd) * step(tmax, tmax.yzx) * step(tmax, tmax.zxy);
	return vec2(tn, tf);
}
bool leafVoxel(ivec3 c) {
	if (any(lessThan(c, ivec3(0))) || any(greaterThanEqual(c, ivec3(5, 4, 5)))) return false;
	float h = fract(sin(dot(vec3(c), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	return h < 0.62;
}
Hit traceScene(vec3 ro, vec3 rd, bool forShadow) {
	Hit h; h.t = 1e9; h.kind = 0; h.n = vec3(0.0); h.sub = 0;
	// ground plane with pit
	if (rd.y < 0.0) {
		float t = (-1.7 - ro.y) / rd.y;
		vec3 p = ro + rd * t;
		bool inPit = p.x > pitMin.x && p.x < pitMax.x && p.z > pitMin.z && p.z < pitMax.z;
		if (t > 0.0 && !inPit) { h.t = t; h.n = vec3(0, 1, 0); h.kind = 1; }
		if (t > 0.0 && inPit) {
			vec3 ne, nx; vec2 s = slab(ro, rd, pitMin, pitMax, ne, nx);
			h.t = s.y; h.n = -nx; h.kind = 2;
		}
	}
	for (int i = 0; i < NB; i++) {
		if (i >= numBoxes) break;
		vec3 ne, nx; vec2 s = slab(ro, rd, boxMin[i], boxMax[i], ne, nx);
		if (s.x < s.y && s.x > 0.0 && s.x < h.t) { h.t = s.x; h.n = ne; h.kind = 3; h.sub = boxMat[i]; }
	}
	// voxel canopy (DDA)
	vec3 ne, nx; vec2 s = slab(ro, rd, canMin, canMin + vec3(5, 4, 5), ne, nx);
	if (s.x < s.y && s.y > 0.0 && max(s.x, 0.0) < h.t) {
		float t = max(s.x, 0.0) + 1e-4;
		vec3 p = ro + rd * t - canMin;
		ivec3 c = ivec3(floor(p));
		vec3 stepv = sign(rd);
		vec3 tDelta = abs(1.0 / rd);
		vec3 tMax = (stepv * (vec3(c) - p) + (stepv * 0.5) + 0.5) * tDelta;
		vec3 n = ne;
		for (int i = 0; i < 24; i++) {
			if (leafVoxel(c)) { if (t < h.t) { h.t = t; h.n = n; h.kind = 4; } break; }
			if (tMax.x < tMax.y && tMax.x < tMax.z) { t = max(s.x,0.0) + tMax.x; tMax.x += tDelta.x; c.x += int(stepv.x); n = vec3(-stepv.x, 0, 0); }
			else if (tMax.y < tMax.z) { t = max(s.x,0.0) + tMax.y; tMax.y += tDelta.y; c.y += int(stepv.y); n = vec3(0, -stepv.y, 0); }
			else { t = max(s.x,0.0) + tMax.z; tMax.z += tDelta.z; c.z += int(stepv.z); n = vec3(0, 0, -stepv.z); }
			if (t > s.y) break;
		}
	}
	return h;
}
