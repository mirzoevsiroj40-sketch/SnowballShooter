shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap;
uniform float team_amount : hint_range(0.0, 1.0) = 1.0;
instance uniform vec4 team_color : source_color = vec4(0.12, 0.38, 0.95, 1.0);
instance uniform float fade = 1.0;
uniform vec3 rim_color : source_color = vec3(0.78, 0.92, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.42;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float luma = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	float maxc = max(tex.r, max(tex.g, tex.b));
	float minc = min(tex.r, min(tex.g, tex.b));
	float sat = maxc - minc;
	float blue_panel = smoothstep(0.05, 0.18, tex.b - max(tex.r, tex.g));
	float light_body = smoothstep(0.28, 0.48, luma) * (1.0 - smoothstep(0.18, 0.38, sat));
	float snowflake = blue_panel * step(0.22, sat) * step(luma, 0.42);
	float mask = clamp(max(blue_panel, light_body) * (1.0 - snowflake * 0.85), 0.0, 1.0);
	vec3 team_rgb = team_color.rgb * (0.55 + 0.55 * luma);
	ALBEDO = mix(tex.rgb, team_rgb, mask * team_amount) * fade;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = clamp(texture(roughness_tex, UV).g, 0.28, 0.95);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim * rim_strength;
}
