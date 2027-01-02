shader_type canvas_item;

// Composite the finished pose once, so the far limbs never bleed through.
// All offsets here are in garden pixels, independent of display resolution.
uniform float seconds;
uniform float supersample;
uniform vec2 origin;
uniform float pitch;
varying vec2 pond;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	vec2 axis = vec2(cos(pitch), sin(pitch));
	pond = origin + mat2(axis, vec2(-axis.y, axis.x)) * VERTEX / supersample;
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE * supersample;
	float wave = sin(pond.y * 0.49 + seconds * 1.55 + sin(0.13 * pond.x + seconds));
	vec2 uv = UV + texel * vec2(0.17 * wave, 0.14 * cos(pond.x * 0.31 + seconds));
	vec2 step_x = vec2(texel.x, 0.0);
	vec2 step_y = vec2(0.0, texel.y);
	vec4 fur = 0.25 * (texture(TEXTURE, uv + texel * 0.20) + texture(TEXTURE, uv - texel * 0.20)
		+ texture(TEXTURE, uv + texel * vec2(-0.20, 0.20)) + texture(TEXTURE, uv + texel * vec2(0.20, -0.20)));
	vec3 coat = fur.rgb / max(fur.a, 0.001);
	// The glow fades outward. A soft, inward light catches the silhouette.
	vec2 ring;
	for (int i = 0; i < 2; i++) {
		vec2 x = step_x * (1.0 + 1.6 * float(i));
		vec2 y = step_y * (1.0 + 1.6 * float(i));
		vec2 a = (x + y) * 0.707;
		vec2 b = (x - y) * 0.707;
		ring[i] = 0.125 * (texture(TEXTURE, uv + x).a + texture(TEXTURE, uv - x).a
			+ texture(TEXTURE, uv + y).a + texture(TEXTURE, uv - y).a
			+ texture(TEXTURE, uv + a).a + texture(TEXTURE, uv - a).a
			+ texture(TEXTURE, uv + b).a + texture(TEXTURE, uv - b).a);
	}
	float near_edge = ring.x;
	float glow = ring.y;
	float rim = smoothstep(0.08, 0.60, 1.0 - 0.76 * near_edge - 0.24 * glow);
	float band = smoothstep(0.84, 1.0, wave);
	vec3 water = mix(vec3(0.13, 0.68, 0.85), vec3(0.50, 0.39, 0.86), smoothstep(0.24, 0.78, UV.y));
	// Retain the pale straw markings, the blue eyes and the tortoiseshell highlights.
	float warm = smoothstep(0.09, 0.25, coat.r - coat.b);
	vec3 spirit = mix(coat * 0.85 + water * 0.26, coat * 1.20, 0.90 * warm);
	spirit += vec3(0.50, 0.89, 1.0) * (0.15 * band + 0.06 * glow);
	vec3 ice = vec3(0.68, 1.0, 1.0);
	spirit = mix(spirit, ice, rim);
	float opacity = fur.a * (0.69 + 0.16 * rim);
	float haze = (1.0 - fur.a) * (0.87 * near_edge + 0.48 * glow);
	float alpha = opacity + haze;
	COLOR = vec4((spirit * opacity + ice * haze) / max(0.001, alpha), alpha) * tint;
}
