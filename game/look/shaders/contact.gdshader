shader_type spatial;
// The soft dark patch where a thing meets the ground. Vertex alpha is how dark it is, and one without red is the shade of leaves. Plain see-through paint, not a
// multiplying one, because the iPhone renderer stores light at half strength and multiplying then shows square edges.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	bool leaves = COLOR.r < 0.5;  // Under a tree: spots of light between the leaves, over three squares by three.
	float d = length(pow(abs(UV - 0.5) * 2.0, vec2(1.6)));
	vec3 c = vec3(0.006, 0.018, 0.012);
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
	float dark = 1.0 - smoothstep(0.25, 1.0, d);
	if (leaves) {
		vec2 p = UV * 19.0;
		p += 1.3 * sin(p.yx * 0.63 + vec2(1.7, 0.4));
		float light = sin(p.x) * sin(p.y) + 0.45 * sin(p.x * 0.57 + p.y * 1.31);
		dark = (1.0 - smoothstep(0.62, 1.0, d + 0.10 * light)) * (1.0 - 0.85 * smoothstep(0.30, 0.62, light));
	}
	ALPHA = dark * COLOR.a * (OUTPUT_IS_SRGB ? 0.86 : 1.0);
}
