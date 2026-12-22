shader_type spatial;
// The Green Pool: still, dark, green water under trees, the fall behind it and the weir in front.
// Vertex colour: red is how near the bank, green is 1 where it falls, blue is how near the foot of the fall.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform float g_night;
global uniform vec2 g_fog;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float rain = 0.0;
uniform vec4 steps = vec4(0.0);  // x and z of the top step in the landing's space, and 1 once they are found.
varying vec3 world_pos;
varying vec3 here;

void vertex() {
	here = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = here.xz;
	vec3 v = CAMERA_POSITION_WORLD - world_pos;
	float away = length(v);
	v /= away;
	vec3 lit = lin(g_light) * mix(1.0, 0.34, g_night);
	vec3 col;
	if (COLOR.g > 0.5) {  // Falling: long streaks, whiter towards the foot.
		float a = texture(brush, vec2(here.x * 0.34, here.y * 0.05 + TIME * 0.34)).a;
		float b = texture(brush, vec2(here.x * 0.95 + 0.4, here.y * 0.11 + TIME * 0.52)).a;
		float white = smoothstep(0.40, 0.66, a * 0.55 + b * 0.45 + COLOR.b * 0.13 + COLOR.r * 0.06);
		col = mix(vec3(0.05, 0.22, 0.17), vec3(0.72, 0.84, 0.78), white) * (lit * 0.9 + lin(g_horizon) * 0.16);
	} else {
		vec4 a = texture(brush, p * 0.10 + vec2(TIME * 0.008, TIME * 0.011));
		vec4 b = texture(brush, p * 0.27 + vec2(-TIME * 0.013, TIME * 0.009));
		vec2 g = (a.rg - 0.502) * 0.22 + (b.rg - 0.502) * 0.12;
		vec2 out_ = p - vec2(0.0, -20.9);
		float d = length(out_);
		g += out_ / max(d, 0.1) * cos(d * 5.0 - TIME * 4.2) * 0.10 * exp(-d * 0.42);  // Rings from the fall.
		float ring = 0.0;
		if (rain > 0.0) {  // Each drop leaves from the middle of a ring that closes, instead of starting one that opens.
			for (int i = 0; i < 2; i++) {
				vec2 q = p * 1.5 + float(i) * vec2(0.37, 0.61);
				vec2 cell = floor(q);
				float t = fract(TIME * 0.62 + rnd(cell + float(i) * 7.0));
				vec2 c = q - cell - 0.5 - (vec2(rnd(cell + 3.1), rnd(cell + 5.7)) - 0.5) * 0.4;
				float r = 0.34 * (1.0 - t);
				ring = max(ring, smoothstep(0.045, 0.0, abs(length(c) - r)) * t * (1.0 - t) * 4.0 * step(rnd(cell + 1.3), rain));
			}
		}
		vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
		vec3 deep = vec3(0.006, 0.072, 0.056);
		vec3 shallow = vec3(0.075, 0.27, 0.12);
		col = mix(deep, shallow, smoothstep(0.25, 0.95, COLOR.r + (a.b - 0.5) * 0.25));
		if (steps.z > 0.0) {
			vec2 s = p - steps.xy + g * 0.35;  // Under the water, and wavering with it.
			float down = s.x / 0.42;
			float on = step(0.0, s.x) * smoothstep(0.50, 0.44, abs(s.y)) * smoothstep(8.5, 0.5, down);
			col = mix(col, vec3(0.36, 0.38, 0.26) * mix(0.55, 1.0, smoothstep(0.0, 0.35, fract(down))), on * 0.72);
		}
		col *= lit * 0.85 + lin(g_horizon) * 0.25;
		// It mirrors leaves nearly everywhere, and sky only in the gap overhead.
		vec3 r = reflect(-v, n);
		vec3 gap = mix(lin(g_horizon), lin(g_top), 0.5);
		vec3 leaves = vec3(0.018, 0.085, 0.040) * (lit + 0.15);
		vec3 mirror = mix(leaves, gap, smoothstep(0.48, 0.80, r.y + (a.a - 0.5) * 0.5));
		col = mix(col, mirror, 0.10 + 0.80 * pow(1.0 - max(dot(n, v), 0.0), 4.0));
		vec3 sun = normalize(g_sun);
		col += lit * pow(max(dot(n, normalize(sun + v)), 0.0), 260.0) * 0.9;
		float foam = smoothstep(0.62, 0.80, COLOR.b + (b.a - 0.5) * 0.9);
		foam = max(foam, smoothstep(0.80, 0.86, COLOR.r + (b.b - 0.5) * 0.10) * 0.22);
		col = mix(col, vec3(0.70, 0.82, 0.75) * (lit * 0.9 + 0.05), clamp(foam + ring * 0.85, 0.0, 1.0));
	}
	col = clamp(col, 0.0, 1.0);
	col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.92);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
