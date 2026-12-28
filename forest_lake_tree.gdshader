shader_type canvas_item;

uniform vec2 pond_center;
uniform vec2 water_radius = vec2(196.0, 60.0);
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float distance_from_water = length((world_position - pond_center) / water_radius);
	float above_water = smoothstep(0.82, 1.08, distance_from_water);
	COLOR.a *= mix(0.18, 1.0, above_water);
}
