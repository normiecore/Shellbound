shader_type spatial;
// Lights in the night sky while the ice is in: long folds of green that hang from nothing, violet where they end. They move
// slowly enough that nobody sees them do it. One curtain at the back of the sky, so they cost one drawing.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://look/shaders/far_sky.gdshaderinc"
global uniform float g_cover;
uniform float strength = 0.0;
uniform float clock = 0.0;
varying vec3 way;

void vertex() {
	way = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
}

// One fold: how bright at this place, from where its foot hangs there. `a` goes once round the sky, so it is only used in
// whole turns.
float fold(float a, float y, float seed, float foot, float high) {
	float line = foot + 0.075 * sin(a * 3.0 + seed + clock * 0.05) + 0.030 * sin(a * 8.0 - seed * 2.0 + clock * 0.08);
	float up = (y - line) / high;
	float rays = 0.62 + 0.38 * sin(a * 41.0 + 5.0 * sin(a * 6.0 + clock * 0.07) + seed);
	rays *= 0.75 + 0.25 * sin(a * 97.0 + seed * 3.0 - clock * 0.11);
	float body = smoothstep(-0.05, 0.05, up) * exp(-max(up, 0.0) * mix(4.2, 2.4, rays));
	return body * (0.45 + 0.55 * rays) * (0.74 + 0.26 * sin(a * 2.0 + seed * 1.7 + clock * 0.04));
}

void fragment() {
	float a = UV.x * TAU;
	float y = UV.y;
	float one = fold(a, y, 0.0, 0.25, 0.60);
	float two = fold(a, y, 2.6, 0.40, 0.45) * 0.7;
	vec3 low = vec3(0.20, 0.92, 0.60);
	vec3 high = vec3(0.50, 0.34, 0.82);
	vec3 col = one * mix(low, high, smoothstep(0.34, 0.80, y)) + two * mix(vec3(0.16, 0.70, 0.76), high, smoothstep(0.48, 0.9, y));
	col *= smoothstep(1.0, 0.75, y) * strength * night_() * (1.0 - 0.8 * g_cover) * off_moon(normalize(way)) * 1.15;
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
