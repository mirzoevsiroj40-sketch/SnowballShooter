shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.02, 0.16, 0.36, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.16, 0.58, 0.76, 1.0);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(world.x * 1.55 + TIME * 2.1) * 0.11 + cos(world.z * 0.95 - TIME * 1.6) * 0.08;
	wave += sin((world.x + world.z) * 0.72 + TIME * 1.2) * 0.05;
	VERTEX.y += wave;
}

void fragment() {
	float wave = sin(UV.x * 36.0 + TIME * 2.1) * 0.5 + sin(UV.y * 22.0 - TIME * 1.6) * 0.5;
	float crest = smoothstep(-0.25, 0.62, wave);
	float foam = smoothstep(0.62, 0.94, crest);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, clamp(0.18 + crest * 0.62, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(0.78, 0.90, 0.96), foam * 0.38);
	ROUGHNESS = mix(0.16, 0.34, foam);
	METALLIC = 0.04;
	SPECULAR = 0.42;
	EMISSION = vec3(0.04, 0.18, 0.28) * crest * 0.08 + vec3(0.28, 0.46, 0.58) * foam * 0.08;
}
