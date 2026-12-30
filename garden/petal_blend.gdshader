shader_type canvas_item;
// Shifts only the petals towards a borrowed colour. Stems, leaves and outlines keep theirs.

uniform sampler2D petal_mask : filter_linear, repeat_disable;
uniform vec3 borrowed_color : source_color = vec3(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float petal = texture(petal_mask, UV).a;
	float brightness = dot(art.rgb, LUMA);
	vec3 borrowed = borrowed_color * clamp(sqrt(brightness) * 1.2, 0.0, 1.0);
	COLOR = vec4(mix(art.rgb, borrowed, petal * amount), art.a) * tint;
}
