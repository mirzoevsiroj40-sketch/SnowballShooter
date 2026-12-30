shader_type canvas_item;

uniform float remaining = 0.0;
uniform vec4 fill_color : source_color = vec4(0.18, 0.42, 0.72, 0.55);
uniform vec4 ready_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		COLOR = vec4(0.0);
	} else {
		float angle = atan(p.x, -p.y);
		float turn = (angle + PI) / TAU;
		float cooled = step(turn, remaining);
		COLOR = mix(ready_color, fill_color, cooled * step(0.02, remaining));
	}
}
