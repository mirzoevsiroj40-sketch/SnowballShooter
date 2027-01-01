shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.07, 0.27, 0.46, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.27, 0.62, 0.78, 1.0);

void fragment() {
	float wave = sin(UV.x * 22.0 + TIME * 1.3) * 0.5 + sin(UV.y * 16.0 - TIME * 0.9) * 0.5;
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, clamp(0.48 + wave * 0.16, 0.0, 1.0));
	ROUGHNESS = 0.07;
	METALLIC = 0.04;
	SPECULAR = 0.55;
}
