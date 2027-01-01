shader_type spatial;
render_mode cull_back;

uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 snow_color : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec4 packed_color : source_color = vec4(0.86, 0.91, 0.96, 1.0);
uniform float fade = 0.0;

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
	float grain = dot(tex, vec3(0.333));
	float patch = smoothstep(0.74, 0.90, hash(floor(world_pos.xz * 0.09)));
	float lane = smoothstep(1.15, 0.25, abs(world_pos.x)) * smoothstep(12.0, 5.0, abs(world_pos.z));
	float packed_amount = clamp(max(patch * 0.28, lane * 0.42), 0.0, 0.42);
	float sparkle = step(0.985, hash(floor(world_pos.xz * 14.0))) * (1.0 - packed_amount);
	vec3 snow = mix(vec3(0.93, 0.96, 0.99), vec3(0.99, 0.995, 1.0), grain) * snow_color.rgb;
	ALBEDO = mix(snow, packed_color.rgb, packed_amount);
	ALBEDO += vec3(0.08) * sparkle;
	ROUGHNESS = mix(0.72, 0.84, packed_amount);
	NORMAL_MAP = texture(snow_nor, uv).rgb;
	NORMAL_MAP_DEPTH = 0.28;
	ALPHA = 1.0 - fade;
}
