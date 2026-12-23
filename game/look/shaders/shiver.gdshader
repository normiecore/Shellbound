shader_type spatial;
// Light that runs out over the ground from the foot of a stone while it hums.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

uniform float k = 0.0;  // 0 to 1, once through.

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float on = smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.7, k);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float r = k * 1.25 - 0.17 * float(i);
		float at = d - 0.22 - r * 0.75;
		a += exp(-at * at * 420.0) * smoothstep(1.0, 0.55, d) * step(0.0, r);
	}
	a += 0.55 * exp(-pow(max(d - 0.22, 0.0) * 5.0, 2.0));
	ALBEDO = vec3(1.0, 0.78, 0.42) * a * on * 0.75;
}
