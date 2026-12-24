shader_type spatial;
// The sides of the ferry lamps: oiled paper with a picture cut in each. Dull until it is lit.
render_mode unshaded, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform sampler2D pictures : filter_linear_mipmap, hint_default_black;
uniform float lit = 0.0;

void fragment() {
	float cut = smoothstep(0.40, 0.60, texture(pictures, UV).r);
	vec2 at = vec2(fract(UV.x * 4.0), UV.y) - 0.5;
	vec3 day = lin(g_light) * mix(1.0, 0.34, g_night);
	float shade = 0.80 + 0.20 * NORMAL.z;
	vec3 paper = vec3(0.20, 0.30, 0.30) * day * shade;
	vec3 hole = vec3(0.86, 0.80, 0.62) * day * shade;
	float flicker = 0.96 + 0.04 * sin(TIME * 6.0 + sin(TIME * 9.7));
	vec3 warm = mix(vec3(0.40, 0.13, 0.035), vec3(0.62, 0.24, 0.06), exp(-dot(at, at) * 7.0));
	paper = mix(paper, max(paper, warm * flicker), lit);
	hole = mix(hole, vec3(1.0, 0.80, 0.40) * 1.25 * flicker, lit);
	vec3 col = clamp(mix(paper, hole, cut), 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
