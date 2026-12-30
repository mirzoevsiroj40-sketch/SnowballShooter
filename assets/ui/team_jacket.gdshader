shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 team_color : source_color = vec4(0.08, 0.36, 0.98, 1.0);
uniform float fade = 1.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float luma = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	float dark_gear = 1.0 - smoothstep(0.08, 0.20, luma);
	vec3 team_rgb = team_color.rgb * (0.55 + 0.55 * luma);
	ALBEDO = mix(team_rgb, tex.rgb * 0.35, dark_gear) * fade;
	ROUGHNESS = 0.72;
}
