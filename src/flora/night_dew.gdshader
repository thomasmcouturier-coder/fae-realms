shader_type canvas_item;
render_mode unshaded;

// The finished, selectable attachment uses the same shader at its default endpoint.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float rise = smoothstep(0.18, 0.58, progress);
	float opal = smoothstep(0.52, 0.85, progress);
	float roundness = smoothstep(0.81, 1.0, progress);
	vec2 p = UV * 2.0 - 1.0;
	// Taper the upper neck and swell the lower meniscus until the pearl rounds off.
	p.x /= mix(0.57 + 0.22 * opal, 0.96, roundness);
	p.x /= mix(1.0 + 0.47 * p.y, 1.0, roundness);
	p.y /= 0.96;
	float r = length(p);
	float aa = max(fwidth(r), 0.01);
	float alpha = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
	vec3 glass = mix(vec3(0.035, 0.028, 0.14), vec3(0.39, 0.23, 0.66), rise);
	vec3 shell = mix(vec3(0.78, 0.63, 1.0), vec3(0.31, 0.97, 0.93),
		smoothstep(-0.45, 0.64, p.x + p.y));
	glass = mix(glass, shell, opal);
	glass = mix(glass, vec3(0.05, 0.04, 0.2), roundness * (1.0 - smoothstep(0.39, 0.72, r)));
	glass += (0.18 + 0.35 * opal) * smoothstep(0.57, 0.88, r) * vec3(0.65, 0.84, 1.0);
	glass = mix(glass, vec3(0.09, 0.08, 0.21), smoothstep(0.86, 1.0, r));
	glass += vec3(0.7, 0.85, 1.0) * (1.0 - smoothstep(0.04, 0.26, length(p + vec2(0.36, 0.39))));
	vec2 star = abs(p - vec2(0.09, -0.06));
	float glint = min(star.x + 0.2 * star.y, star.y + 0.26 * star.x);
	glass += roundness * vec3(1.5, 1.4, 1.2) * (1.0 - smoothstep(0.04, 0.15, glint));
	COLOR = tint * vec4(glass, alpha * (0.97 - 0.25 * rise * (1.0 - opal)));
}
