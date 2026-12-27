shader_type canvas_item;
render_mode blend_add;

// Glows only where a third flower would complete the triangle.
uniform vec2 first_flower;
uniform vec2 second_flower;
uniform float min_distance;
uniform float max_distance;
uniform float min_height;
uniform vec4 glow : source_color = vec4(1.0, 0.85, 0.45, 1.0);

varying vec2 ground;

void vertex() {
	ground = VERTEX;
}

void fragment() {
	float to_first = distance(ground, first_flower);
	float to_second = distance(ground, second_flower);
	vec2 along = normalize(second_flower - first_flower);
	vec2 offset = ground - first_flower;
	float height = abs(along.x * offset.y - along.y * offset.x);
	float inside = min(max_distance - max(to_first, to_second), min(to_first, to_second) - min_distance);
	inside = min(inside, height - min_height);
	float breath = 0.26 + 0.1 * sin(TIME * 2.0);
	COLOR = vec4(glow.rgb, smoothstep(0.0, 26.0, inside) * breath * COLOR.a);
}
