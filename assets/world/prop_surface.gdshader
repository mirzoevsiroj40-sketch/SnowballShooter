shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 1.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.55;
uniform float metallic_value = 0.0;
instance uniform float fade = 0.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 base = texture(albedo_tex, uv).rgb * tint.rgb;
	float rough = texture(rough_tex, uv).r;
	float up = smoothstep(0.42, 0.82, world_normal.y);
	vec3 snow = texture(snow_tex, world_pos.xz * 0.35).rgb;
	ALBEDO = mix(base, snow, up * snow_amount);
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	ROUGHNESS = mix(rough, 0.88, up * snow_amount);
	METALLIC = metallic_value * (1.0 - up * snow_amount);
	ALPHA = 1.0 - fade;
}
