shader_type spatial;
render_mode cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.04, 0.22, 0.42, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.18, 0.52, 0.70, 1.0);

void fragment() {
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, 0.45);
	ROUGHNESS = 0.28;
	METALLIC = 0.0;
	SPECULAR = 0.2;
}
