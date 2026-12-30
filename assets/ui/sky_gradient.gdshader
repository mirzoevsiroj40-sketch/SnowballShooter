shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;

varying float sky_height;

void vertex() {
	sky_height = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz).y;
}

void fragment() {
	float t = clamp(sky_height * 0.85 + 0.18, 0.0, 1.0);
	vec3 horizon = vec3(0.78, 0.90, 0.99);
	vec3 zenith = vec3(0.36, 0.64, 0.93);
	ALBEDO = mix(horizon, zenith, t);
}
