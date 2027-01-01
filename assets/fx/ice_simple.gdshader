shader_type spatial;

uniform vec4 ice_color : source_color = vec4(0.46, 0.72, 0.86, 1.0);

void fragment() {
	ALBEDO = ice_color.rgb;
	ROUGHNESS = 0.38;
	METALLIC = 0.0;
	SPECULAR = 0.22;
}
