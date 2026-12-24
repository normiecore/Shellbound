shader_type spatial;
// Inside the buried hut: driftwood boards all round, sand that has come in over the floor, and a sheet hung on the back wall
// with a candle shining on it.
// Vertex colour: red says which part this is (0 the back wall, 0.25 the floor, 0.5 the sides and the roof, 0.75 the sheet).
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform float day = 1.0;
uniform vec3 flame = vec3(0.0, 0.56, 0.42);
varying vec3 here;
varying vec2 on;
varying float kind;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	kind = COLOR.r;
	on = UV;
	here = VERTEX;
}

vec3 boards(vec2 p, float wide) {
	float x = p.x / wide;
	float id = floor(x);
	float gap = (0.5 - abs(fract(x) - 0.5)) * wide;
	float tone = h(vec2(id, 3.0));
	vec3 c = mix(vec3(0.200, 0.135, 0.085), vec3(0.360, 0.255, 0.165), tone);
	c = mix(c, vec3(0.20, 0.31, 0.30), 0.55 * step(0.74, h(vec2(id, 8.0))));  // A few have been a boat.
	c *= 0.66 + 0.62 * (soft(vec2(p.x * 38.0 + tone * 60.0, p.y * 1.7 + tone * 17.0)) * 0.6 + soft(vec2(p.x * 90.0, p.y * 4.0)) * 0.4);
	return c * mix(1.0, 0.22, smoothstep(0.011, 0.003, gap));
}

void fragment() {
	vec3 c;
	if (kind < 0.12) {
		c = boards(on, 0.24);
	} else if (kind < 0.37) {
		float grain = soft(on * 90.0) * 0.5 + soft(on * 23.0) * 0.5;
		c = vec3(0.62, 0.43, 0.23) * (0.80 + 0.26 * grain) * (0.94 + 0.08 * sin(on.y * 21.0 + 2.0 * sin(on.x * 3.0)));
	} else if (kind < 0.62) {
		c = boards(on, 0.26);
	} else {
		c = vec3(0.80, 0.72, 0.56) * (0.93 + 0.07 * sin(on.x * 900.0) * sin(on.y * 900.0)) * (0.92 + 0.10 * soft(on * vec2(6.0, 9.0)));
		c *= 0.93 + 0.07 * sin(on.x * 29.0) * on.y;
		vec2 edge = min(on, 1.0 - on);
		c = mix(c, vec3(0.55, 0.24, 0.17), smoothstep(0.016, 0.012, abs(min(edge.x, edge.y) - 0.045)) * 0.6);
	}
	// The candle sends its light at the sheet. The rest of the room gets what comes back.
	float flicker = 0.975 + 0.025 * sin(TIME * 5.3 + 1.7 * sin(TIME * 7.7));
	vec3 light = vec3(0.075, 0.060, 0.060);
	if (kind < 0.12 || kind > 0.62) {
		vec2 off = (here.xy - vec2(0.0, 1.72)) * vec2(0.80, 0.72);
		light += flicker * vec3(1.45, 1.02, 0.60) * exp(-dot(off, off) * 0.85);
	} else {
		float d = distance(here * vec3(1.0, 0.8, 0.9), vec3(0.0, 0.9, -1.2));
		light += flicker * vec3(0.62, 0.38, 0.19) * exp(-d * d * 0.30);
		vec3 to = here - flame;
		light += flicker * vec3(0.70, 0.40, 0.16) * exp(-dot(to, to) * 2.2);
	}
	// Daylight, or the moon, down the ladder.
	vec3 door = (here - vec3(-1.45, 1.5, -1.35)) * vec3(1.35, 0.55, 1.15);
	light += mix(vec3(0.06, 0.11, 0.20), vec3(1.05, 1.00, 0.76), day) * exp(-dot(door, door) * 1.35) * (kind > 0.62 ? 0.25 : 1.0);
	vec3 col = c * light;
	if (kind < 0.12 && abs(here.x) > mix(1.78, 0.0, clamp((here.y - 2.3) / 2.0, 0.0, 1.0)) || here.y > 4.3) col = vec3(0.0);
	col *= smoothstep(3.0, 1.0, here.z);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
