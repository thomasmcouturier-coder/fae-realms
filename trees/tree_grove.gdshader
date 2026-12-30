shader_type canvas_item;

uniform sampler2D grove_texture : source_color, filter_linear;
uniform float grove_amount : hint_range(0.0, 1.0) = 0.0;
// Width and height relative to the artwork, stretched from the roots.
uniform vec2 grove_stretch = vec2(1.0, 1.0);
// Root position in the sprite's own pixels.
uniform vec2 root_anchor = vec2(0.0, 200.0);
// 0 in the open, 1 deep inside a large grove.
uniform float deep_shade : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	VERTEX = root_anchor + (VERTEX - root_anchor) * grove_stretch;
}

void fragment() {
	vec4 solitary = texture(TEXTURE, UV);
	vec4 grove = texture(grove_texture, UV);
	vec4 art = mix(solitary, grove, grove_amount);
	// Lower foliage sits in the grove's own shade; the crown top keeps its light.
	float lower = smoothstep(0.25, 0.95, UV.y);
	art.rgb = mix(art.rgb, art.rgb * vec3(0.66, 0.76, 0.84), deep_shade * (0.45 + 0.55 * lower));
	COLOR *= art;
}
