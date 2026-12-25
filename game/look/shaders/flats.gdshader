shader_type spatial;
// High water over the flats at the far end of Long Sand: a hand's breadth, still, and clear enough to see the sand.
// Vertex colour: alpha is how much of it there is, so that it ends softly where the open sea takes over.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform float g_night;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;  // Slope, crest strokes and a net of light, as on the sea.
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 lit = lin(g_light) * mix(1.0, 0.34, g_night);
	vec4 a = texture(waves, p * 0.060 + vec2(TIME * 0.0050, TIME * 0.0065));
	vec4 b = texture(waves, p.yx * 0.101 + vec2(-TIME * 0.0075, TIME * 0.0060));
	vec2 g = (a.rg - 0.502) * 0.16 + (b.gr - 0.502) * 0.12;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float low = 1.0 - max(dot(n, v), 0.0);
	float net = min(a.a, b.a) + 0.35 * a.a * b.a;
	vec3 sky = mix(lin(g_horizon), lin(g_top), 0.35);
	vec3 col = mix(vec3(0.05, 0.40, 0.34) * (lit + 0.08), sky, clamp(0.04 + 0.55 * low * low, 0.0, 1.0));
	col += lit * 0.16 * smoothstep(0.42, 0.85, net);
	vec3 sun = normalize(g_sun);
	col += lit * smoothstep(0.35, 0.6, pow(max(dot(n, normalize(sun + v)), 0.0), 160.0)) * 0.7;
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	ALBEDO = col;
	ALPHA = COLOR.a * clamp(0.40 + 0.40 * low * low, 0.0, 0.8);
}
