shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap;
uniform vec4 team_color : source_color = vec4(0.16, 0.42, 0.92, 1.0);
uniform float team_amount : hint_range(0.0, 1.0) = 1.0;
uniform float fade = 1.0;
uniform vec3 rim_color : source_color = vec3(0.78, 0.92, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.42;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float blue_mask = smoothstep(0.06, 0.20, tex.b - max(tex.r, tex.g));
	vec3 team_rgb = team_color.rgb * (0.42 + 0.70 * max(tex.b, 0.25));
	ALBEDO = mix(tex.rgb, team_rgb, blue_mask * team_amount) * fade;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = clamp(texture(roughness_tex, UV).g, 0.28, 0.95);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim * rim_strength;
}
