shader_type canvas_item;

uniform sampler2D grove_texture : source_color, filter_linear;
uniform float grove_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 solitary = texture(TEXTURE, UV);
	vec4 grove = texture(grove_texture, UV);
	COLOR *= mix(solitary, grove, grove_amount);
}
