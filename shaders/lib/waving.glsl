// Wind animation for plants and leaves. worldPos = absolute world position of the vertex.
// Requires: frameTimeCounter, rainStrength
vec3 wavingOffset(vec3 worldPos, int id, bool isTopVertex) {
	float t = frameTimeCounter;
	float strength = WAVING_STRENGTH * (1.0 + rainStrength * 1.5);

	bool plantMoves = (id == BLOCK_PLANT && isTopVertex)
	               || (id == BLOCK_PLANT_LOWER && isTopVertex)
	               ||  id == BLOCK_PLANT_UPPER;

	// gust: slow large-scale variation so the whole field doesn't move in sync
	float gust = 0.6 + 0.4 * sin(t * 0.35 + worldPos.x * 0.05 + worldPos.z * 0.03);

	if (plantMoves) {
		float wx = sin(t * 1.6 + worldPos.x * 0.55 + worldPos.z * 0.35) * 0.65
		         + sin(t * 2.7 + worldPos.x * 1.30 - worldPos.z * 0.90) * 0.35;
		float wz = cos(t * 1.3 + worldPos.z * 0.60 - worldPos.x * 0.25) * 0.65
		         + cos(t * 3.1 - worldPos.z * 1.10 + worldPos.x * 0.70) * 0.35;
		return vec3(wx * 0.07, 0.0, wz * 0.05) * strength * gust;
	}
	if (id == BLOCK_LEAVES || id == BLOCK_VINE) {
		float w = sin(t * 1.9 + worldPos.x * 0.9 + worldPos.y * 0.6 + worldPos.z * 0.7);
		float v = cos(t * 2.3 + worldPos.z * 0.8 - worldPos.y * 0.4);
		return vec3(w * 0.025, v * 0.012, (w + v) * 0.015) * strength * gust;
	}
	return vec3(0.0);
}
