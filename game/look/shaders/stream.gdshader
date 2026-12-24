shader_type spatial;
// Water spat in a long arc, and the drops that jump where it lands. Vertex colour: red is how far along the arc a point
// is, green how far round it, blue 1 for a drop. A drop keeps its way in NORMAL and its luck in green.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform float g_night;
uniform float grown = 0.0;  // How much of the arc has left the mouth.
uniform float gone = 0.0;  // How much has already landed after the mouth ran dry.
uniform float drops = 1.0;
varying vec3 how;

void vertex() {
	how = COLOR.rgb;
	if (COLOR.b > 0.5) {
		float t = fract(TIME * 1.7 + COLOR.g);
		VERTEX += (NORMAL * vec3(0.42, 0.0, 0.42)) * t + vec3(0.0, NORMAL.y * 1.5 * t - 2.3 * t * t, 0.0);
	} else {
		VERTEX += NORMAL * 0.012 * sin(COLOR.r * 38.0 - TIME * 17.0);
	}
}

void fragment() {
	vec3 lit = lin(g_light) * mix(1.0, 0.36, g_night);
	vec3 slip = vec3(0.80, 0.90, 0.82) * (lit * 0.92 + 0.04);
	vec3 col = slip;
	if (how.b > 0.5) {
		if (grown < 1.0 || gone > 0.9 || drops < 0.5) discard;
	} else {
		if (how.r > grown || how.r < gone) discard;
		float strand = sin(how.g * 18.85 + sin(how.r * 9.0 - TIME * 6.0) * 1.3) + 0.6 * sin(how.r * 46.0 - TIME * 21.0 + how.g * 6.3);
		col = mix(vec3(0.20, 0.50, 0.42) * (lit * 0.9 + 0.05), slip, smoothstep(-0.35, 0.25, strand));
	}
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	ALBEDO = col;
}
