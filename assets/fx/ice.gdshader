shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 ice_color : source_color = vec4(0.42, 0.78, 0.94, 1.0);

void fragment() {
	float grain = sin(UV.x * 48.0 + UV.y * 17.0) * sin(UV.y * 36.0 - TIME * 0.4);
	float spark = step(0.985, fract(sin(dot(floor(UV * 28.0), vec2(12.9898, 78.233))) * 43758.5453 + TIME * 0.7));
	ALBEDO = ice_color.rgb + vec3(grain * 0.04);
	ROUGHNESS = 0.05;
	METALLIC = 0.08;
	SPECULAR = 0.7;
	EMISSION = vec3(0.55, 0.82, 1.0) * spark * 0.28;
}
