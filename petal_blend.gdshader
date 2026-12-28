shader_type canvas_item;
// Shifts only the petals towards a borrowed colour. Stems, leaves and outlines keep theirs.

uniform vec3 petal_color : source_color = vec3(1.0, 0.3, 0.3);
uniform vec3 borrowed_color : source_color = vec3(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

vec3 hue_direction(vec3 color) {
	vec3 chroma = color - dot(color, LUMA);
	return chroma / max(length(chroma), 0.02);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Read the untinted drawing, so shade does not make leaves look like petals.
	vec4 art = texture(TEXTURE, UV);
	float petal = smoothstep(0.3, 0.7, dot(hue_direction(art.rgb), hue_direction(petal_color)));
	// Keep part of the original brightness so the drawing's shading survives.
	float brightness = dot(art.rgb, LUMA) / max(dot(petal_color, LUMA), 0.05);
	vec3 borrowed = borrowed_color * clamp(brightness, 0.0, 1.25);
	COLOR = vec4(mix(art.rgb, borrowed, petal * amount), art.a) * tint;
}
