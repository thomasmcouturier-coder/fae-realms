shader_type canvas_item;
// Shows a reflected sky inside the pond drawing. The far shore reflects the horizon.

uniform vec3 horizon : source_color = vec3(0.24, 0.26, 0.5);
uniform vec3 zenith : source_color = vec3(0.04, 0.06, 0.2);
uniform float awake : hint_range(0.0, 1.0) = 0.0;
uniform float starlight : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.0;
// Size of the pond on the ground, so that stars and clouds are not stretched.
uniform vec2 ground_size = vec2(392.0, 120.0);

varying vec4 tint;

vec2 random_pair(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

float soft_noise(vec2 spot) {
	vec2 cell = floor(spot);
	vec2 blend = smoothstep(0.0, 1.0, fract(spot));
	float upper = mix(random_pair(cell).x, random_pair(cell + vec2(1.0, 0.0)).x, blend.x);
	float lower = mix(random_pair(cell + vec2(0.0, 1.0)).x, random_pair(cell + vec2(1.0, 1.0)).x, blend.x);
	return mix(upper, lower, blend.y);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	vec2 spot = UV * ground_size;
	spot.x += sin(spot.y * 0.35 + TIME * 0.9) * 0.8;

	vec3 sky = mix(horizon, zenith, smoothstep(0.0, 0.9, UV.y));

	vec2 drift = spot / vec2(46.0, 13.0) + vec2(TIME * 0.025, 0.0);
	float cloud = soft_noise(drift) * 0.65 + soft_noise(drift * 2.3 + 7.0) * 0.35;
	cloud = smoothstep(0.62 - 0.4 * cloud_cover, 0.9 - 0.25 * cloud_cover, cloud);
	vec3 cloud_color = mix(mix(horizon, vec3(1.0), 0.35), vec3(0.42, 0.45, 0.58), cloud_cover * 0.7);
	sky = mix(sky, cloud_color, cloud * mix(0.6, 0.15, starlight * (1.0 - cloud_cover)));

	vec2 cell = floor(spot / 9.0);
	vec2 random = random_pair(cell);
	float gap = distance(spot, (cell + 0.2 + 0.6 * random) * 9.0);
	float twinkle = 0.55 + 0.45 * sin(TIME * (0.5 + random.x) + random.y * 40.0);
	float star = step(0.62, random_pair(cell + 31.0).x) * smoothstep(1.1, 0.2, gap) * twinkle;
	sky += vec3(0.8, 0.86, 1.0) * star * starlight * 0.55;

	COLOR = vec4(mix(art.rgb, sky, awake * 0.55), art.a) * tint;
}
