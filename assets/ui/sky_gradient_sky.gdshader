shader_type sky;
render_mode disable_fog;

void sky() {
	float height = clamp(EYEDIR.y, -0.05, 1.0);
	vec3 horizon = vec3(0.78, 0.88, 0.98);
	vec3 mid = vec3(0.38, 0.64, 0.94);
	vec3 zenith = vec3(0.10, 0.28, 0.68);
	vec3 color = mix(horizon, mid, smoothstep(0.0, 0.26, height));
	color = mix(color, zenith, smoothstep(0.22, 0.90, height));
	COLOR = color;
}
