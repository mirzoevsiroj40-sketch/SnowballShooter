shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;

uniform float outline_width = 0.018;
instance uniform vec4 outline_color : source_color = vec4(0.10, 0.22, 0.38, 1.0);

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
