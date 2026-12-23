shader_type spatial;
// A rainbow after a shower, painted in glaze: six solid bands that grow out of the sea from one foot to the other, and
// later go the same way.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_horizon;
global uniform vec3 g_light;
uniform float from_ = 0.0;
uniform float to_ = 0.0;
varying vec3 tint;

void vertex() {
	float k = clamp(UV.x, from_, to_);
	float ends = min(smoothstep(0.0, 0.05, k - from_), smoothstep(0.0, 0.05, to_ - k));  // Both ends are rounded, like a brush mark.
	float r = 0.945 + (UV.y - 0.945) * sqrt(max(ends, 0.0));
	VERTEX = vec3(cos(k * PI) * r, sin(k * PI) * r, 0.0);
	tint = COLOR.rgb;
}

void fragment() {
	vec3 col = mix(tint * mix(vec3(1.0), g_light, 0.6), g_horizon, 0.26);
	if (!OUTPUT_IS_SRGB) col = lin(clamp(col, 0.0, 1.0));
	ALBEDO = col;
}
