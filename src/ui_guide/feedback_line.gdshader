shader_type canvas_item;

uniform bool loop = false;
uniform bool dashed = false;

void fragment() {
	// Taper the luminous core and its soft penumbra together at both ends.
	float taper = loop ? 1.0 : 0.18 + 0.82 * smoothstep(0.0, 0.24, min(UV.x, 1.0 - UV.x));
	float d = abs(UV.y - 0.5) * 2.0 / taper;
	float core = 1.0 - smoothstep(0.12, 0.47, d);
	float edge = 1.0 - smoothstep(0.15, 1.0, d);
	COLOR.rgb *= mix(vec3(0.28, 0.44, 0.38), vec3(1.0), core);
	COLOR.a *= max(core, edge * 0.44) * taper;
	if (dashed) {
		float pixels = UV.x / max(length(vec2(dFdx(UV.x), dFdy(UV.x))), 0.0001);
		COLOR.a *= 1.0 - smoothstep(2.5, 3.5, abs(mod(pixels, 12.0) - 6.0));
	}
}
