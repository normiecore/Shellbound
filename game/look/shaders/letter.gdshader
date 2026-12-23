shader_type spatial;
// A sheet of paper that has been rolled up for a long time, with a drawing on it.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform sampler2D drawings : filter_linear_mipmap, repeat_disable;
uniform float open = 0.0;
uniform float which = 0.0;
varying float curl;
varying float flat_;

void vertex() {
	float side = sign(VERTEX.x);
	float from = max(open * 0.5 - 0.02, 0.0);
	float past = max(abs(VERTEX.x) - from, 0.0);
	float r = 0.046;
	float a = past / r;
	r *= 1.0 - 0.018 * a;
	VERTEX.x = side * (min(abs(VERTEX.x), from) + r * sin(a));
	VERTEX.z = r * (1.0 - cos(a)) + 0.05 * (1.0 - open) * VERTEX.y * VERTEX.y + 0.10 * VERTEX.x * VERTEX.x;
	curl = a;
	flat_ = 1.0 - smoothstep(0.0, 0.25, a);
}

void fragment() {
	vec2 at = vec2((UV.x + which) / 3.0, UV.y);
	vec3 col = texture(drawings, at).rgb;
	vec3 back = vec3(0.90, 0.80, 0.62);
	float shade = 0.70 + 0.30 * abs(cos(curl * 0.5));
	bool behind = curl > 1.571 && mod(curl, 6.283) > 1.571 && mod(curl, 6.283) < 4.712;
	if (behind) col = back;
	vec2 e = min(UV, 1.0 - UV) * vec2(1.0, 0.75);
	col = mix(vec3(0.52, 0.36, 0.24), col, smoothstep(0.006, 0.010, min(e.x, e.y)));
	col *= shade * mix(mix(vec3(1.0), g_light, 0.5), vec3(0.86, 0.80, 0.72), g_night);
	if (!OUTPUT_IS_SRGB) col = lin(clamp(col, 0.0, 1.0));
	ALBEDO = col;
}
