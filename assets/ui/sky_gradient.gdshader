shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;

varying float sky_height;

void vertex() {
	sky_height = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz).y;
}

void fragment() {
	float t = clamp(sky_height * 1.15 + 0.08, 0.0, 1.0);
	vec3 horizon = vec3(0.78, 0.88, 0.98);
	vec3 mid = vec3(0.38, 0.64, 0.94);
	vec3 zenith = vec3(0.10, 0.28, 0.68);
	ALBEDO = mix(horizon, mid, smoothstep(0.0, 0.42, t));
	ALBEDO = mix(ALBEDO, zenith, smoothstep(0.38, 1.0, t));
}
