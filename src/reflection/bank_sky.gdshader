shader_type canvas_item;

uniform float seconds;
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
	COLOR = vec4(mix(sky, vec3(0.25, 0.34, 0.58), rim * 0.8), 1.0);
}
