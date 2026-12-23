shader_type spatial;
// Sea water inside a cave, lit from underneath by the daylight outside. Vertex red is how near the bank a point is.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;  // Slope, crest strokes and a net of light, as on the sea.
varying vec3 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	vec2 p = here.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	vec4 a = texture(waves, p * 0.075 + vec2(TIME * 0.0060, TIME * 0.0075));
	vec4 b = texture(waves, p.yx * 0.118 + vec2(-TIME * 0.0090, TIME * 0.0070));
	float net = min(a.a, b.a) + 0.35 * a.a * b.a;
	float down = clamp(1.0 - COLOR.r * 1.15 + (a.r - 0.5) * 0.3, 0.0, 1.0);
	vec3 col = mix(vec3(0.045, 0.40, 0.38), vec3(0.003, 0.10, 0.20), smoothstep(0.15, 0.95, down));
	col *= 0.85 + 1.1 * (a.g - 0.5) + 0.8 * (b.g - 0.5);
	col += mix(vec3(0.16, 0.62, 0.50), vec3(0.02, 0.34, 0.42), down) * smoothstep(0.40, 0.85, net);
	col = mix(col, vec3(0.70, 0.98, 0.88), smoothstep(0.95, 1.0 + px, net) * 0.8);
	col = mix(col, vec3(0.78, 0.94, 0.88), smoothstep(0.0, 0.03 + px, COLOR.r - 0.72 - 0.20 * b.a + 0.02 * sin(TIME * 0.8 + p.x * 2.0)) * 0.85);
	col *= lin(g_light) * mix(1.0, 0.55, g_night);  // The moon does it too, a little.
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
}
