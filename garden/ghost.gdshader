// The see-through outline of the plant about to be planted; grey where it cannot go.
shader_type canvas_item;

uniform bool allowed = true;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 step = fwidth(UV) * 1.5;
	float inner = min(
		min(texture(TEXTURE, UV + vec2(step.x, 0.0)).a, texture(TEXTURE, UV - vec2(step.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, step.y)).a, texture(TEXTURE, UV - vec2(0.0, step.y)).a));
	float edge = clamp(tex.a - inner, 0.0, 1.0);
	float grey = dot(tex.rgb, vec3(0.3, 0.6, 0.1)) * 0.7;
	vec3 body = allowed ? tex.rgb : vec3(grey);
	vec3 line = allowed ? vec3(0.9, 1.0, 0.92) : vec3(0.55, 0.57, 0.62);
	COLOR = vec4(mix(body, line, edge), max(tex.a * (allowed ? 0.45 : 0.3), edge * (allowed ? 0.85 : 0.55)));
}
