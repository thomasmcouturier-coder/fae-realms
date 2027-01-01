shader_type canvas_item;

// One pausable clock per bank. A coherent gust travels across neighbouring roots.
uniform float wind_time;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xy;
	float phase = dot(root, vec2(0.042, 0.029)) + wind_time * 1.35;
	float wind = 0.044 * sin(phase) + 0.017 * sin(phase * 2.37);
	// Mirrored studies still bend downwind. Leave the soil and contact shadow anchored.
	VERTEX.x += max(0.0, -VERTEX.y) * wind * sign(MODEL_MATRIX[0].x);
}
