shader_type canvas_item;

// One pausable clock per bank. A coherent gust travels across neighbouring roots.
uniform float wind_time;
instance uniform vec4 open_light = vec4(1.0);
instance uniform float wind_response = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR * open_light;
	vec2 root = MODEL_MATRIX[3].xy;
	float phase = dot(root, vec2(0.042, 0.029)) + wind_time * 1.35;
	float wind = 0.044 * sin(phase) + 0.017 * sin(phase * 2.37);
	// Mirrored studies still bend downwind. Leave the soil and contact shadow anchored.
	VERTEX.x += max(0.0, -VERTEX.y) * wind_response * wind * sign(MODEL_MATRIX[0].x);
}

void fragment() {
	// Classify ink before woodland shade and hover change the pigment.
	vec4 paint = texture(TEXTURE, UV);
	float luminance = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	float ink = 1.0 - smoothstep(0.06, 0.18, luminance);
	vec3 moss_charcoal = vec3(40.0, 54.0, 46.0) / 255.0;
	paint.rgb = mix(paint.rgb, moss_charcoal, ink * 0.72);
	COLOR = paint * tint;
}
