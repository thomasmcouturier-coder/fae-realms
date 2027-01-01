shader_type canvas_item;

// Keep the broken edge in garden space so neighbouring patches share
// the same grain and the soil stays still while a wash spreads.
varying vec2 garden;

void vertex() {
	garden = VERTEX;
}

float grain(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise_at(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), f.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float roughness = noise_at(garden / 33.0) - 0.5
		+ 0.48 * (noise_at(garden / 11.0) - 0.5)
		+ 0.18 * (noise_at(garden / 4.0) - 0.5);
	// Perturb only the feather. The centre keeps its habitat colour and
	// the mask reaches zero before the outside of the drawing rectangle.
	float edge = d + roughness * d * max(0.0, 1.0 - d);
	COLOR.a = 0.90 * (1.0 - smoothstep(0.12, 1.0, edge));
}
