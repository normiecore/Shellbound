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

// One fold: how bright at this place, from where its foot hangs there.
float fold(vec2 p, float seed, float foot, float high) {
	float line = foot + 0.10 * sin(p.x * 7.0 + seed + clock * 0.05) + 0.045 * sin(p.x * 19.0 - seed * 2.0 + clock * 0.08);
	float up = (p.y - line) / high;
	float rays = 0.62 + 0.38 * sin(p.x * 95.0 + 5.0 * sin(p.x * 13.0 + clock * 0.07) + seed);
	rays *= 0.75 + 0.25 * sin(p.x * 211.0 + seed * 3.0 - clock * 0.11);
	float body = smoothstep(-0.05, 0.05, up) * exp(-max(up, 0.0) * mix(4.2, 2.4, rays));
	return body * (0.45 + 0.55 * rays) * (0.55 + 0.45 * sin(p.x * 5.0 + seed * 1.7 + clock * 0.04));
}

void fragment() {
	vec2 p = UV;
	float ends = smoothstep(0.0, 0.22, p.x) * smoothstep(1.0, 0.78, p.x) * smoothstep(1.0, 0.75, p.y);
	float a = fold(p, 0.0, 0.26, 0.55);
	float b = fold(p, 2.6, 0.40, 0.42) * 0.6;
	vec3 low = vec3(0.16, 0.78, 0.52);
	vec3 high = vec3(0.42, 0.30, 0.72);
	vec3 col = a * mix(low, high, smoothstep(0.30, 0.80, p.y)) + b * mix(vec3(0.14, 0.60, 0.66), high, smoothstep(0.45, 0.9, p.y));
	col *= ends * strength * night_() * (1.0 - 0.85 * g_cover) * off_moon(normalize(way)) * 0.62;
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
