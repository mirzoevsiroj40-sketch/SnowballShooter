shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
instance uniform vec4 team_color : source_color = vec4(0.12, 0.38, 0.95, 1.0);
instance uniform float fade = 1.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float luma = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	ALBEDO = mix(tex.rgb, team_color.rgb * (0.45 + 0.7 * luma), 0.82) * fade;
	ROUGHNESS = 0.78;
}
