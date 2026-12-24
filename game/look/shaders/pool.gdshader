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
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;  // Slope, crest strokes and a net of light, as on the sea.
uniform float rain = 0.0;
uniform float sink = 0.0;  // How far the water has been let down, in metres.
uniform float from_behind = 0.0;  // 1 for somebody who has gone in behind the fall.
uniform vec4 drips[4];  // Where a stone frog spits into it: x, z, how long for, and how much.
uniform vec4 steps = vec4(0.0);  // x and z of the top step in the landing's space, and 1 once they are found.
varying vec3 world_pos;
varying vec3 here;

void vertex() {
	if (COLOR.g > 0.5) {  // The sides of the fall wander a little, as water does over stone.
		VERTEX.x *= 1.0 + COLOR.r * (0.09 * sin(VERTEX.y * 1.5 + VERTEX.x * 1.4) + 0.03 * sin(VERTEX.y * 2.9 - VERTEX.x * 2.0 + TIME * 0.9));
	}
	if (COLOR.g < 0.5) {
		VERTEX.y -= sink * step(VERTEX.z, -11.9);  // The outlet in front of the stepping stones keeps its water.
	} else if (VERTEX.z < -15.0) {
		VERTEX.y -= sink * COLOR.b;
	}
	here = VERTEX;
	if (COLOR.g > 0.5 && VERTEX.z < -15.0 && from_behind < 0.5) {  // Looking out to sea, the fall sinks away, or it would fill the picture.
		float eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).z;
		VERTEX.y = mix(VERTEX.y, 0.25, smoothstep(-19.5, -21.0, eye));
	}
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
	vec3 slip = vec3(0.80, 0.90, 0.82) * (lit * 0.92 + 0.04);
	float px = fwidth(here.x) + fwidth(here.y) + fwidth(here.z);
	vec3 col;
	if (COLOR.g > 0.5) {  // Falling: long strands, thick and thin, that part over dark water and gather towards the foot.
		vec4 a = texture(waves, vec2(here.y * 0.055 + TIME * 0.16, here.x * 0.42 + 0.3));
		vec4 b = texture(waves, vec2(here.y * 0.090 + TIME * 0.235, here.x * 0.71 + 0.1));
		float fold = (a.g - 0.502) * 1.2 + (b.g - 0.502) * 0.8;  // The slope of the waves, stood on end, makes the folds.
		float strand = max(a.b, b.b * 0.9) + 0.35 * fold + 0.10 * COLOR.b;
		col = mix(vec3(0.030, 0.150, 0.115), vec3(0.16, 0.42, 0.33), clamp(0.5 + fold * 1.4 + 0.25 * COLOR.b, 0.0, 1.0));
		col = mix(col, vec3(0.42, 0.68, 0.57), smoothstep(0.10, 0.10 + 0.05 + px, strand));
		col *= lit * 0.9 + 0.05;
		col = mix(col, slip, smoothstep(0.30, 0.34 + px, strand));
		float foot = COLOR.b + 0.20 * (a.a - 0.5) + 0.10 * (b.a - 0.5);
		col = mix(col, slip, smoothstep(0.93, 0.95, foot));
		if (from_behind > 0.5) {  // Lit from the other side, with the pool to be seen between the strands.
			if (strand < 0.115) discard;
			col = mix(col, slip * 1.1, 0.35);
		}
	} else {
		vec4 a = texture(waves, p * 0.070 + vec2(TIME * 0.0050, TIME * 0.0065));
		vec4 b = texture(waves, p.yx * 0.113 + vec2(-TIME * 0.0075, TIME * 0.0060));
		vec2 g = (a.rg - 0.502) * 0.20 + (b.gr - 0.502) * 0.16;
		float net = min(a.a, b.a) + 0.35 * a.a * b.a;
		vec2 out_ = p - vec2(0.0, -20.9);
		float d = length(out_);
		vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
		// Clear over the stones at the bank, bottle green in the middle.
		float down = clamp(1.0 - COLOR.r * 1.12 + g.x * 0.5, 0.0, 1.0);
		vec3 bed = mix(vec3(0.20, 0.21, 0.085), vec3(0.085, 0.125, 0.050), smoothstep(0.46, 0.50, a.a * 0.4 + b.b * 0.3 + b.g * 0.5));
		bed *= 0.8 + 1.5 * smoothstep(0.42, 0.85, net) * (1.0 - 0.6 * down);
		if (steps.z > 0.0) {
			vec2 s = p - steps.xy + g * 0.35;  // Under the water, and wavering with it.
			float at = s.x / 0.42;
			float on = step(0.0, s.x) * smoothstep(0.50, 0.47, abs(s.y)) * step(s.x, 1.4);
			vec2 w = p - vec2(-2.5, 0.0) + g * 0.35;  // And from their foot, a way along the bottom towards the fall.
			float along = (steps.y - p.y) / 1.0;
			float way = smoothstep(0.46, 0.42, abs(w.x)) * step(-0.4, along) * step(p.y, steps.y) * smoothstep(5.4, 2.6, along);
			at = mix(at, along * 1.4 + 3.4, step(on, way) * way);
			on = max(on, way * 0.75);
			vec3 tread = vec3(0.36, 0.38, 0.26) * mix(0.55, 1.0, smoothstep(0.0, 0.2, fract(at)));
			bed = mix(bed, tread, on);
			down = mix(down, clamp(at * 0.085, 0.0, 0.62), on);
		}
		col = mix(vec3(0.004, 0.075, 0.058), bed * exp(-down * vec3(3.2, 1.0, 2.0)) + vec3(0.004, 0.085, 0.052) * down, smoothstep(0.95, 0.25, down));
		col *= (1.0 + 2.2 * g.y) * (lit * 0.9 + lin(g_horizon) * 0.2);
		// It mirrors leaves nearly everywhere, and sky only in the gap overhead: in hard-edged pieces, as glaze does.
		float low = 1.0 - max(dot(n, v), 0.0);
		vec3 gap = mix(lin(g_horizon), lin(g_top), 0.5);
		col = mix(col, vec3(0.012, 0.075, 0.036) * (lit + 0.15), 0.05 + 0.45 * low * low * low);
		float open = smoothstep(4.6, 1.0, length(p - vec2(1.0, -15.5)));
		col = mix(col, gap, 0.42 * smoothstep(0.0, 0.03 + px * 0.5, a.g * 0.55 + b.r * 0.45 - 0.70 + 0.14 * open));
		// White slip: rings that leave the foot of the fall, broken where the water is rough, and its foam.
		float t = d * 0.62 - TIME * 0.16;
		float ring = abs(fract(t) - 0.5) / 0.62 + (a.a - 0.5) * 0.10;
		float arc = smoothstep(-0.5, 0.6, sin(atan(out_.x, out_.y) * 2.0 + floor(t) * 2.4));  // None goes all the way round: they taper off.
		float white = smoothstep(0.055 * arc + px, 0.055 * arc, ring) * step(0.05, arc) * step(0.40, b.g * 0.6 + a.a * 0.4) * step(1.6, d) * step(d, 6.2 - a.a * 1.5);
		white = max(white, smoothstep(0.0, 0.03 + px, COLOR.b - 0.52 - 0.42 * a.a + 0.10 * sin(TIME * 0.9 + p.x * 2.0)));
		white = max(white, smoothstep(0.0, 0.03 + px, COLOR.r - 0.80 - 0.18 * b.a) * 0.65);
		for (int i = 0; i < 4; i++) {
			if (drips[i].w > 0.0) {
				float r = length(p - drips[i].xy);
				float k = r * 1.35 - TIME * 0.9;
				white = max(white, smoothstep(0.10 + px, 0.10, abs(fract(k) - 0.5) + 0.12 * a.a) * smoothstep(1.7, 0.5, r) * drips[i].w);
				white = max(white, smoothstep(0.24 + px, 0.24, r + 0.12 * a.a) * drips[i].w);
			}
		}
		if (rain > 0.0) {  // Each drop leaves from the middle of a ring that closes, instead of starting one that opens.
			for (int i = 0; i < 2; i++) {
				vec2 q = p * 1.5 + float(i) * vec2(0.37, 0.61);
				vec2 cell = floor(q);
				float k = fract(TIME * 0.62 + rnd(cell + float(i) * 7.0));
				vec2 c = q - cell - 0.5 - (vec2(rnd(cell + 3.1), rnd(cell + 5.7)) - 0.5) * 0.4;
				white = max(white, smoothstep(0.045, 0.02, abs(length(c) - 0.34 * (1.0 - k))) * k * (1.0 - k) * 3.4 * step(rnd(cell + 1.3), rain));
			}
		}
		vec3 sun = normalize(g_sun);
		col += lit * smoothstep(0.35, 0.6, pow(max(dot(n, normalize(sun + v)), 0.0), 160.0)) * 0.7;
		col = mix(col, slip, clamp(white, 0.0, 1.0));
	}
	col = mix(col, lin(g_horizon), (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.92);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	ALBEDO = col;
}
