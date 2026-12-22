shader_type spatial;
// The soft dark patch where a thing meets the ground. Vertex alpha is how dark it is.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, cull_disabled;

void fragment() {
	float d = length(pow(abs(UV - 0.5) * 2.0, vec2(1.6)));
	vec3 c = mix(vec3(1.0), vec3(0.16, 0.24, 0.30), smoothstep(1.0, 0.25, d) * COLOR.a);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
