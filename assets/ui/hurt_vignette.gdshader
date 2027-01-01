shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float edge = smoothstep(0.42, 1.12, length(centered));
	COLOR = vec4(0.72, 0.06, 0.07, edge * strength * 0.42);
}
