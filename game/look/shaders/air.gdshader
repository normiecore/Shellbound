shader_type spatial;
// Small bright things in the air at the Green Pool: drops on their way up into the leaves, or fireflies.
// Each one's own four random numbers come with it, so nothing is worked out on the processor.
render_mode unshaded, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform float g_night;
uniform float glow = 0.0;
uniform float high = 6.0;
uniform float amount = 0.0;
varying float shine;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float size;
	if (glow < 0.5) {
		float t = fract(TIME * mix(0.13, 0.20, own.y) + own.x);
		float up = t * t * 0.6 + t * 0.4;  // Slow to leave the water.
		size = smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.90, t) * mix(0.8, 1.5, own.z) * step(own.w, amount);
		VERTEX.y *= mix(1.0, 3.4, smoothstep(0.02, 0.3, t));
		VERTEX = VERTEX * size + vec3(0.0, up * high, 0.0);
		shine = 0.75 + 0.5 * NORMAL.y;
	} else {
		float t = TIME * mix(0.25, 0.5, own.y);
		float blink = smoothstep(0.1, 0.8, sin(TIME * mix(0.8, 1.6, own.z) + own.w * 40.0));
		size = blink * amount * 1.1;
		VERTEX = VERTEX * size + vec3(sin(t + own.x * 30.0) * 1.1, 0.5 + own.x * high + 0.3 * sin(t * 1.7 + own.w * 20.0), cos(t * 0.8 + own.y * 30.0) * 1.1);
		shine = 1.0;
	}
}

void fragment() {
	vec3 col = glow > 0.5 ? vec3(0.98, 0.93, 0.45) : mix(g_light, g_top, 0.35) * shine * mix(1.0, 0.95, g_night);
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
