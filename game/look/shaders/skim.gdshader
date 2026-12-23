shader_type spatial;
// What a stone does to the sea: rings that spread and lie on it, and the drops it throws up. White glaze by day, gold at
// dusk, and at night the blue-green light that small sea life gives when it is touched.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_deep;
global uniform vec3 g_sea;
global uniform vec3 g_sun;
global uniform vec2 g_fog;
uniform float ring = 1.0;  // 1 for rings, 0 for drops.
uniform float gold = 0.0;
uniform float dark = 0.0;
varying float across;
varying float fade;
varying float lit;
varying vec3 world_pos;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;  // For a ring: age from 0 to 1, a number of its own, how wide it grows, how thick it is.
	fade = 1.0;
	across = 1.0;
	if (ring > 0.5) {
		float band = UV.y;  // 0 is the outer ring, 1 the smaller one that follows it.
		float age = clamp(own.x - 0.10 * band, 0.0, 1.0);
		float a = atan(VERTEX.z, VERTEX.x);
		float open = 1.0 - (1.0 - age) * (1.0 - age);
		float wobble = 1.0 + 0.045 * sin(a * 3.0 + own.y * 40.0 + TIME * 1.1) + 0.03 * sin(a * 5.0 - own.y * 23.0 - TIME * 1.5);
		float r = own.z * mix(0.12, 1.0, open) * wobble * mix(1.0, 0.56, band);
		float thick = own.w * mix(0.15, 0.055, age) * mix(1.0, 0.75, band) * smoothstep(0.0, 0.05, age) * smoothstep(1.0, 0.72, age);
		float u = UV.x;
		VERTEX = vec3(cos(a) * (r + (u - 0.5) * thick), 0.012 + thick * 0.55 * sin(u * 3.14159), sin(a) * (r + (u - 0.5) * thick));
		across = u;
		fade = step(0.002, thick);
		lit = 1.0;
	} else {
		lit = 0.72 + 0.34 * dot(normalize(mat3(MODEL_MATRIX) * NORMAL), normalize(g_sun + vec3(0.0, 0.8, 0.0)));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fade < 0.5) discard;
	vec3 crest = mix(mix(g_light, vec3(1.0), 0.5), vec3(1.0, 0.74, 0.30), gold);
	vec3 foot = mix(mix(g_deep, g_sea, 0.4), vec3(0.62, 0.30, 0.20), gold * 0.8);
	crest = mix(crest, vec3(0.42, 0.98, 0.90), dark);
	foot = mix(foot, vec3(0.04, 0.42, 0.56), dark);
	vec3 col = mix(foot, crest, smoothstep(0.30, 0.46, across)) * mix(1.0, lit, 1.0 - 0.5 * dark);
	float away = length(CAMERA_POSITION_WORLD - world_pos);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.8 * (1.0 - 0.6 * dark));
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
