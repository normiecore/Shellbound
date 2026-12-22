shader_type spatial;
// Sea water inside a cave, lit from underneath by the daylight outside. Vertex red is how near the bank a point is.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	vec2 p = here.xz;
	vec4 a = texture(brush, p * 0.11 + vec2(TIME * 0.010, TIME * 0.013));
	vec4 b = texture(brush, p * 0.31 + vec2(-TIME * 0.016, TIME * 0.011));
	float web = smoothstep(0.42, 0.62, a.a * 0.5 + b.b * 0.5);
	vec3 deep = vec3(0.012, 0.30, 0.36);
	vec3 bright = vec3(0.16, 0.86, 0.80);
	vec3 col = mix(deep, bright, clamp(0.35 + 0.45 * web - 0.35 * COLOR.r, 0.0, 1.0));
	col += vec3(0.55, 0.95, 0.85) * smoothstep(0.62, 0.80, web) * 0.18;
	col *= lin(g_light) * mix(1.0, 0.55, g_night);  // The moon does it too, a little.
	col = mix(col, vec3(0.75, 0.92, 0.88) * lin(g_light) * mix(1.0, 0.3, g_night), smoothstep(0.86, 0.97, COLOR.r + 0.06 * sin(TIME * 1.3 + p.x * 3.0)) * 0.6);
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
}
