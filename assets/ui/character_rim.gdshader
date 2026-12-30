shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform vec3 rim_color : source_color = vec3(0.78, 0.92, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.8;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.28;
uniform float roughness_value = 0.82;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALBEDO = tex.rgb * albedo_tint.rgb * fade;
	ROUGHNESS = roughness_value;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim * rim_strength;
}
