shader_type spatial;
// Light that comes up a flight of steps and out over the ground, off water that is never quite still.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

void fragment() {
	float out_ = 1.0 - UV.x;  // 0 at the door, 1 at the far end.
	float wide = mix(0.20, 0.46, out_);
	float side = abs(UV.y - 0.5) / wide;
	float a = smoothstep(1.0, 0.45, side) * smoothstep(1.0, 0.0, out_) * smoothstep(0.0, 0.06, out_);
	float lap = 0.5 + 0.5 * sin(out_ * 15.0 - TIME * 1.3 + 1.6 * sin(UV.y * 11.0 + TIME * 0.7));
	a *= 0.62 + 0.38 * lap * lap;
	ALBEDO = vec3(0.16, 0.74, 0.72) * a * (0.80 + 0.12 * sin(TIME * 0.8));
}
