shader_type canvas_item;

// All overlay particles share one unit quad, instance tint and transform.
varying flat float shape;

void vertex() {
	shape = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float r = length(p);
	float edge = max(fwidth(r) * 0.55, 0.015);
	float glow = 1.0 - smoothstep(0.0, 1.0, r);
	if (shape < 0.5) {
		// Small moss and reach dots.
		COLOR.a *= 1.0 - smoothstep(0.72 - edge, 0.72 + edge, r);
	} else if (shape < 1.5) {
		// Amber foot with a dark rim for legibility over pale grass.
		COLOR.rgb = mix(COLOR.rgb, vec3(0.33, 0.17, 0.09), smoothstep(0.46, 0.68, r));
		COLOR.a *= 1.0 - smoothstep(0.66, 0.98, r);
	} else {
		float ray = shape < 2.5 ? p.y * 6.0 + p.x : min(p.x * 5.0 + p.y, p.y * 5.0 + p.x * 1.4);
		float core = 1.0 - smoothstep(0.19, 0.43, r);
		COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 1.0, 0.87), core);
		COLOR.a *= max(core, max(glow * 0.68, 1.0 - smoothstep(0.55, 1.0, ray)));
	}
}
