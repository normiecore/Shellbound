shader_type spatial;
// The dark that gathers along the edge of something lying on a table. Vertex alpha is how dark.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(0.020, 0.007, 0.003);
	ALPHA = COLOR.a;
}
