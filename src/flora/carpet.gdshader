shader_type canvas_item;

// All stamps share one material. Vertex alpha carries the committed radius.
varying float radius;
void vertex() {
	radius = COLOR.a;
	COLOR.a = 1.0;
}

void fragment() {
	vec2 p = fract(UV * 4.0) * 2.0 - 1.0;
	float contour = length(p) * (1.0 + 0.11 * sin(9.0*p.x + 6.0*p.y)
		+ 0.08 * cos(13.0*p.y - 8.0*p.x) + 0.05 * sin(27.0*p.x) * sin(21.0*p.y));
	COLOR.a *= (1.0 - smoothstep(radius * 0.49, radius, contour))
		* (1.0 - smoothstep(0.82, 1.0, max(abs(p.x), abs(p.y))));
}
