shader_type spatial;
render_mode cull_back;

uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 snow_color : source_color = vec4(0.86, 0.92, 0.98, 1.0);
uniform vec4 packed_color : source_color = vec4(0.70, 0.80, 0.90, 1.0);
instance uniform float fade = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = world_pos.xz * 0.18;
	vec3 tex = texture(snow_tex, uv).rgb;
	float sparkle = step(0.985, hash(floor(world_pos.xz * 14.0)));
	ALBEDO = mix(packed_color.rgb, tex * snow_color.rgb, 0.72);
	ALBEDO += vec3(0.18) * sparkle;
	ROUGHNESS = 0.78;
	NORMAL_MAP = texture(snow_nor, uv).rgb;
	NORMAL_MAP_DEPTH = 0.45;
	ALPHA = 1.0 - fade;
}
