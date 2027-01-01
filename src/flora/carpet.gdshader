shader_type canvas_item;

// Sprite alpha carries the light-step radius so all patches share one material.
varying float radius;
void vertex() {
	radius = COLOR.a;
	COLOR.a = 1.0;
}

void fragment() {
	vec2 point = fract(UV * 2.0) * 2.0 - 1.0;
	float edge = length(point) + 0.035 * sin(point.x * 12.0) * sin(point.y * 17.0);
	COLOR.a *= 1.0 - smoothstep(radius * 0.58, radius, edge);
}
