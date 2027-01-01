shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.25;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.55;
uniform float metallic_value = 0.0;
uniform float fade = 0.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 triplanar_weights(vec3 n) {
	vec3 blend = pow(abs(n), vec3(4.0));
	return blend / max(blend.x + blend.y + blend.z, 0.0001);
}

void fragment() {
	vec3 blend = triplanar_weights(world_normal);
	vec2 uv_x = world_pos.zy * uv_scale;
	vec2 uv_y = world_pos.xz * uv_scale;
	vec2 uv_z = world_pos.xy * uv_scale;
	vec3 base = (
		texture(albedo_tex, uv_x).rgb * blend.x
		+ texture(albedo_tex, uv_y).rgb * blend.y
		+ texture(albedo_tex, uv_z).rgb * blend.z
	) * tint.rgb;
	float rough = (
		texture(rough_tex, uv_x).r * blend.x
		+ texture(rough_tex, uv_y).r * blend.y
		+ texture(rough_tex, uv_z).r * blend.z
	);
	vec3 nrm = (
		texture(normal_tex, uv_x).rgb * blend.x
		+ texture(normal_tex, uv_y).rgb * blend.y
		+ texture(normal_tex, uv_z).rgb * blend.z
	);
	float up = smoothstep(0.42, 0.82, world_normal.y);
	vec3 snow = texture(snow_tex, world_pos.xz * 0.35).rgb * vec3(0.98, 1.0, 1.02);
	snow = mix(snow, vec3(0.94, 0.97, 1.0), 0.48);
	ALBEDO = mix(base, snow, up * snow_amount);
	NORMAL_MAP = nrm;
	ROUGHNESS = mix(rough, 0.88, up * snow_amount);
	METALLIC = metallic_value * (1.0 - up * snow_amount);
	if (fade > 0.01) {
		float dither = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
		if (dither < fade) {
			discard;
		}
	}
	ALPHA = 1.0;
}
