shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 ice_color : source_color = vec4(0.48, 0.74, 0.88, 1.0);

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float scratch(vec2 p, float angle, float density) {
	vec2 dir = vec2(cos(angle), sin(angle));
	float line = abs(fract(dot(p, dir) * density + hash(floor(p * 0.7)) * 0.15) - 0.5);
	return 1.0 - smoothstep(0.455, 0.5, line);
}

void fragment() {
	vec2 world = world_xz;
	float grain = hash(floor(world * 18.0)) * 0.02;
	float marks = scratch(world, 0.35, 2.4) * 0.22 + scratch(world, 1.7, 3.1) * 0.16 + scratch(world + vec2(1.4, -0.8), 2.6, 4.2) * 0.12;
	float center = 1.0 - smoothstep(0.035, 0.07, abs(world.x));
	float blue = 1.0 - smoothstep(0.03, 0.065, abs(abs(world.x) - 3.4));
	float ring = abs(length(world) - 1.55);
	float circle = 1.0 - smoothstep(0.03, 0.07, ring);
	vec3 ice = mix(ice_color.rgb, vec3(0.78, 0.90, 0.96), 0.28) + vec3(grain) - vec3(0.08, 0.09, 0.10) * marks;
	ice = mix(ice, vec3(0.70, 0.22, 0.24), center * 0.42);
	ice = mix(ice, vec3(0.22, 0.42, 0.72), blue * 0.28);
	ice = mix(ice, vec3(0.24, 0.44, 0.74), circle * 0.24);
	ALBEDO = ice;
	ROUGHNESS = mix(0.05, 0.18, marks);
	METALLIC = 0.04;
	SPECULAR = 0.86;
	EMISSION = vec3(0.05, 0.09, 0.12) * (0.08 + grain);
}
