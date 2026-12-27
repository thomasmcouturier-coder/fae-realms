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

vec2 random_pair(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

// One small light per cell wanders in a loop, blinking in its own rhythm.
float fireflies(vec2 spot) {
	const float cell_size = 30.0;
	vec2 cell = floor(spot / cell_size);
	float light = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			vec2 random = random_pair(other);
			float pace = TIME * (0.5 + random.x * 0.7) + random.y * 6.283;
			vec2 wander = vec2(sin(pace) + 0.4 * sin(pace * 2.7), cos(pace * 1.3) + 0.4 * sin(pace * 3.1)) * 11.0;
			vec2 position = (other + 0.25 + random * 0.5) * cell_size + wander;
			float blink = smoothstep(0.1, 1.0, sin(pace * 1.7 + random.x * 6.283));
			float gap = distance(spot, position);
			light += blink * (smoothstep(2.2, 0.6, gap) + 0.3 * smoothstep(8.0, 0.0, gap));
		}
	}
	return light;
}

void fragment() {
	float to_first = distance(ground, first_flower);
	float to_second = distance(ground, second_flower);
	vec2 along = normalize(second_flower - first_flower);
	vec2 offset = ground - first_flower;
	float height = abs(along.x * offset.y - along.y * offset.x);
	float inside = min(max_distance - max(to_first, to_second), min(to_first, to_second) - min_distance);
	inside = min(inside, height - min_height);
	float area = smoothstep(0.0, 26.0, inside);
	float haze = 0.05 + 0.02 * sin(TIME * 1.2);
	COLOR = vec4(glow.rgb, area * min(haze + fireflies(ground) * 0.6, 0.65) * COLOR.a);
}