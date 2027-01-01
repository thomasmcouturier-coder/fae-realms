shader_type canvas_item;

uniform float seconds;
uniform float u_nacreous_strength : hint_range(0.0, 1.0) = 0.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 p = spot / vec2(196.0, 60.0);
	float drift = sin(spot.y * 0.36 + seconds * 0.82);
	float billow = sin(p.x * 6.0 + seconds * 0.08) + 0.36 * cos(p.x * 17.0);
	float cloud = 1.0 - smoothstep(0.0, 0.28, abs(p.y + 0.24 + 0.13 * billow + drift * 0.036));
	float rim = smoothstep(0.5, 1.03, length(p));
	vec3 sky = mix(vec3(0.69, 0.79, 0.94), vec3(0.45, 0.48, 0.76), 0.5 + 0.5 * p.y);
	sky += vec3(0.12, 0.10, 0.06) * cloud;
	sky += 0.025 * drift + vec3(0.1, 0.12, 0.12) * (1.0 - smoothstep(0.0, 0.55, length(p)));
	// Long ice veils catch different colours along the same rippled sheet.
	if (u_nacreous_strength > 0.0) {
		float sheet = p.y + 0.20 * sin(4.0 * p.x + seconds * 0.12)
			+ 0.08 * sin(11.0 * p.x - seconds * 0.19) + 0.042 * drift;
		float folds = sin(p.x * 18.0 - sheet * 9.0 + seconds * 0.18);
		float ice = 0.5 + 0.5 * sin(p.x * 9.0 + 3.0 * sheet + 0.7 * folds);
		float fringe = 17.0 * sheet + 1.6 * sin(5.0 * p.x - seconds * 0.16) + folds * 0.55;
		float crest = 0.5 + 0.5 * cos(fringe + 0.32 * drift);
		vec3 opal = mix(vec3(0.98, 0.70, 0.85), vec3(0.52, 0.91, 0.90), crest);
		opal = mix(opal, vec3(0.99, 0.91, 0.77), 0.47 * pow(ice * crest, 2.0));
		float veil = 1.0 - smoothstep(0.02, 0.66, abs(sheet + 0.08 + 0.09 * folds));
		float glint = pow(0.5 + 0.5 * cos(2.5 * fringe), 6.0);
		vec3 dusk = mix(vec3(0.27, 0.28, 0.54), vec3(0.63, 0.51, 0.77), cloud);
		vec3 pearl = mix(dusk, opal + glint * 0.12, veil * (0.71 + 0.26 * ice));
		sky = mix(sky, pearl, u_nacreous_strength);
	}
	COLOR = vec4(mix(sky, vec3(0.25, 0.34, 0.58), rim * 0.8), 1.0);
}
