shader_type spatial;
// Rings on the sea round the cup, in the same white as the rings round the crab's feet.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform float now = 0.0;
uniform float amount = 0.0;
uniform float splash = 9.0;  // Seconds since it came down.
uniform float afloat = 0.0;  // 1 while the cup sits in the water.
uniform vec4 visitor = vec4(0.0);  // Where somebody goes round it under the water, how far round, and how clearly.
varying vec2 here;

void vertex() {
	here = VERTEX.xz;
}

void fragment() {
	float r = length(here) + 0.007 * sin(atan(here.y, here.x) * 3.0 + now * 0.8);
	float white = smoothstep(0.050, 0.028, abs(r - 0.235)) * 0.9 * afloat;
	for (int i = 0; i < 3; i++) {
		float t = fract(now * 0.16 + float(i) / 3.0);
		white = max(white, smoothstep(0.040, 0.018, abs(r - 0.26 - t * 1.25)) * (1.0 - t) * smoothstep(0.0, 0.1, t) * afloat);
	}
	white = max(white, smoothstep(0.075, 0.035, abs(r - 0.2 - splash * 1.1)) * clamp(1.0 - splash * 0.75, 0.0, 1.0));
	// A small dark shape with a tail, nose first along its circle.
	float dark = 0.0;
	if (visitor.w > 0.0) {
		vec2 to = here - visitor.xy;
		vec2 along = vec2(-sin(visitor.z), cos(visitor.z));
		float x = dot(to, along) / 1.35;
		float y = dot(to, vec2(along.y, -along.x)) / 1.35 + 0.030 * sin(x * 11.0 + now * 9.0) * smoothstep(0.10, -0.25, x);
		float body = 0.062 * sqrt(max(0.0, 1.0 - pow((x - 0.02) / 0.20, 2.0)));
		float tail = smoothstep(-0.15, -0.29, x) * 0.075 * step(-0.29, x);
		dark = smoothstep(0.012, -0.012, abs(y) - max(body, tail)) * step(-0.30, x) * step(x, 0.23) * visitor.w;
	}
	vec3 col = mix(vec3(0.95, 0.97, 0.94), g_light * 0.55, g_night);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
	white *= amount * 0.92;
	vec3 deep = mix(vec3(0.03, 0.17, 0.25), vec3(0.01, 0.04, 0.10), g_night);
	if (!OUTPUT_IS_SRGB) deep = lin(deep);
	ALBEDO = mix(deep, ALBEDO, clamp(white * 1.6, 0.0, 1.0));
	ALPHA = max(white, dark * 0.85);
}
