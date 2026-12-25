shader_type spatial;
// Rain on a window pane: drops that sit still, and now and then one that runs down and leaves a wet line behind it.
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_back;

uniform float rain = 0.0;  // 0 to 1. How many there are.
uniform vec2 size = vec2(1.7, 0.86);

float chance(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y) * size;
	vec2 grid = at / 0.055;
	vec2 cell = floor(grid);
	vec2 off = fract(grid) - 0.5 - 0.45 * (vec2(chance(cell), chance(cell + 7.0)) - 0.5);
	float big = 0.10 + 0.20 * chance(cell + 3.0);
	float a = step(chance(cell + 11.0), 0.30 * rain) * 0.6 * smoothstep(big, big * 0.6, length(off));
	float lane = floor(at.x / 0.095);
	float luck = chance(vec2(lane, 2.0));
	float middle = (lane + 0.5) * 0.095 + 0.012 * sin(at.y * 17.0 + luck * 40.0);
	float along = fract(TIME * (0.10 + 0.13 * luck) + luck * 9.0) * 1.6;
	float head = size.y * (1.15 - along);
	float gap = abs(at.x - middle);
	float above = at.y - head;
	float runs = step(luck, 0.35 + 0.65 * rain) * smoothstep(0.0, 0.3, rain);
	a = max(a, runs * smoothstep(0.012, 0.006, length(vec2(gap, above * 0.7))));
	a = max(a, runs * 0.45 * smoothstep(0.007, 0.002, gap) * step(0.0, above) * smoothstep(0.42, 0.0, above));
	ALBEDO = vec3(0.86, 0.93, 0.97);
	ALPHA = a * 0.7;
}
