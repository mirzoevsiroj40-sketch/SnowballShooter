shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 ice_color : source_color = vec4(0.28, 0.68, 0.88, 1.0);

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 world = world_xz;
	float grain = sin(world.x * 18.0 + world.y * 7.0) * sin(world.y * 14.0 - TIME * 0.4);
	float crack_a = 1.0 - smoothstep(0.0, 0.08, abs(sin(world.x * 2.4 + world.y * 0.9)));
	float crack_b = 1.0 - smoothstep(0.0, 0.07, abs(sin(world.y * 1.8 - world.x * 0.7 + 0.7)));
	float crack_c = 1.0 - smoothstep(0.0, 0.05, abs(sin((world.x + world.y) * 3.1)));
	float crack = clamp(crack_a + crack_b + crack_c * 0.7, 0.0, 1.0);
	float spark = step(0.93, fract(sin(dot(floor(world * 7.0), vec2(12.9898, 78.233))) * 43758.5453 + TIME * 0.9));
	ALBEDO = mix(ice_color.rgb, vec3(0.06, 0.22, 0.38), crack * 0.92);
	ALBEDO += vec3(grain * 0.08);
	ALBEDO = mix(ALBEDO, vec3(0.94, 0.98, 1.0), spark * 0.72);
	ROUGHNESS = mix(0.04, 0.28, crack);
	METALLIC = 0.12;
	SPECULAR = 0.95;
	EMISSION = vec3(0.42, 0.78, 1.0) * spark * 0.85 + vec3(0.18, 0.42, 0.62) * crack * 0.12;
}
