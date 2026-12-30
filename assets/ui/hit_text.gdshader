shader_type canvas_item;

uniform float label_height = 80.0;
uniform vec4 top_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.62, 0.86, 1.0, 1.0);
uniform float shine = 0.0;

varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float t = clamp(local_y / max(label_height, 1.0), 0.0, 1.0);
	vec3 icy = mix(top_color.rgb, bottom_color.rgb, t);
	float band = smoothstep(0.0, 0.18, 1.0 - abs((t + shine) * 2.0 - 1.0));
	icy += vec3(0.18, 0.22, 0.24) * band * shine;
	float luma = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	vec3 shaded = luma < 0.42 ? tex.rgb : icy;
	COLOR = vec4(shaded, tex.a * COLOR.a);
}
