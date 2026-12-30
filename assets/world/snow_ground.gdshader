shader_type spatial;
render_mode cull_back;

uniform vec4 snow_color : source_color = vec4(0.70, 0.80, 0.90, 1.0);
uniform vec4 packed_color : source_color = vec4(0.52, 0.64, 0.76, 1.0);
uniform float roughness_value = 0.92;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = world_pos.xz;
	float n = noise(uv * 0.55) * 0.55 + noise(uv * 1.8) * 0.30 + noise(uv * 6.5) * 0.15;
	ALBEDO = mix(packed_color.rgb, snow_color.rgb, n) * 0.78;
	ROUGHNESS = roughness_value;
	float nx = noise(uv * 3.4 + 12.0) - 0.5;
	float nz = noise(uv * 3.4 + 47.0) - 0.5;
	NORMAL_MAP = normalize(vec3(nx * 0.35, nz * 0.35, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.35;
}
