shader_type spatial;
// Inside the old ferry boathouse: tarred boards all round, drawings in chalk on the back wall, a sail hung over the hole
// that somebody left by, and the sky behind that. It is dark, but for a lantern and what comes in between the boards.
// Vertex colour: red says which part this is (0 the back wall, 0.25 the floor, 0.5 the sides, 0.75 the sail, 1 the sky).
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform sampler2D chalk : filter_linear_mipmap, hint_default_black;
uniform float day = 1.0;
uniform vec3 lantern = vec3(-1.7, 0.6, -1.25);
uniform float lit = 0.0;
uniform float drawn = 0.0;  // How far the sail has been pulled aside.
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
	if (kind > 0.62 && kind < 0.88) {  // The sail runs to the right along its rope, in folds.
		float k = smoothstep(0.0, 1.0, clamp(drawn * 1.35 - 0.35 * (1.0 - UV.x), 0.0, 1.0));
		VERTEX.x = mix(VERTEX.x, 1.62 + 0.55 * UV.x, k);
		VERTEX.z += (0.05 + 0.10 * k) * sin(UV.x * 34.0) * (1.0 - 0.5 * UV.y) + 0.05 * sin(TIME * 0.7 + UV.x * 5.0) * (1.0 - UV.y);
		VERTEX.y = min(VERTEX.y, 10.9 - abs(VERTEX.x) * 1.26);
		VERTEX.y -= 0.16 * sin(UV.x * 3.14159) * UV.y * (1.0 - k);
	}
	here = VERTEX;
}

// Boards that run along y, a hand wide: their colour, and how near the gap between two of them a point is.
vec3 boards(vec2 p, float wide, out float gap, out float id) {
	float x = p.x / wide;
	id = floor(x);
	gap = (0.5 - abs(fract(x) - 0.5)) * wide + 0.35 * fwidth(p.x) * step(0.012, fwidth(p.x));
	float tone = h(vec2(id, 3.0));
	vec3 c = mix(vec3(0.115, 0.068, 0.043), vec3(0.250, 0.155, 0.092), tone);
	float grain = soft(vec2(p.x * 38.0 + tone * 60.0, p.y * 1.7 + tone * 17.0)) * 0.6 + soft(vec2(p.x * 90.0, p.y * 4.0 + tone * 31.0)) * 0.4;
	c *= 0.66 + 0.62 * grain;
	vec2 knot = vec2(fract(x) - 0.3 - 0.4 * h(vec2(id, 5.0)), fract(p.y * 0.37 + tone * 3.0) - 0.5) * vec2(wide, 2.7);
	c *= 1.0 - 0.55 * smoothstep(0.05, 0.02, length(knot * vec2(1.0, 0.6)));
	return c;
}

void fragment() {
	vec3 sky = mix(mix(vec3(0.020, 0.035, 0.090), vec3(0.045, 0.080, 0.160), smoothstep(13.0, 4.0, here.y)), mix(vec3(0.16, 0.42, 0.72), vec3(0.62, 0.78, 0.80), smoothstep(13.0, 4.0, here.y)), day);
	vec3 col;
	if (kind > 0.88) {
		vec2 s = here.xy * 1.6;
		vec2 c = fract(s) - 0.5 - 0.6 * (vec2(h(floor(s)), h(floor(s) + 4.0)) - 0.5);
		sky += vec3(0.9, 0.9, 0.75) * smoothstep(0.05, 0.02, length(c)) * step(0.55, h(floor(s) + 9.0)) * (1.0 - day);
		float cloud = smoothstep(0.52, 0.75, soft(here.xy * vec2(0.45, 0.9) + vec2(TIME * 0.02, 0.0)) * 0.65 + soft(here.xy * vec2(1.3, 2.3) + vec2(TIME * 0.03, 0.0)) * 0.35);
		col = mix(sky, mix(vec3(0.07, 0.10, 0.17), vec3(0.93, 0.93, 0.88), day), cloud * 0.8);
	} else {
		float gap = 1.0, id = 0.0, seam = 0.0;
		vec3 c;
		float chalky = 0.0;
		if (kind < 0.12) {
			c = boards(on, 0.27, gap, id);
			// Broken off short where something went through.
			vec2 q = vec2((floor(on.x / 0.27) + 0.5) * 0.27, on.y) - vec2(0.0, 8.20);
			float r = length(q / vec2(1.74, 1.42)) + 0.20 * (h(vec2(id, floor(on.y / 3.0))) - 0.5) + 0.05 * sin(on.x * 60.0) ;
			if (r < 1.0) discard;
			c = mix(c, vec3(0.52, 0.36, 0.20), smoothstep(1.10, 1.01, r));  // Pale where it broke.
			vec2 uv = vec2((on.x + 1.8) / 3.6, 1.0 - on.y / 6.6);
			vec3 line = texture(chalk, uv).rgb;
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0) line = vec3(0.0);
			chalky = max(line.r, line.g) * (0.62 + 0.38 * smoothstep(0.25, 0.65, soft(on * vec2(60.0, 34.0)))) * smoothstep(0.004, 0.012, gap);
			vec3 off = here - lantern;
			chalky *= 0.10 + 0.90 * min(1.0, lit * 1.5 * exp(-dot(off * vec3(0.45, 1.0, 0.5), off * vec3(0.45, 1.0, 0.5)) * 0.34) + 0.35 * drawn);
			c = mix(c, lin(line / max(max(line.r, line.g), 0.05)) * 0.86, chalky);
			seam = 1.0;
		} else if (kind < 0.37) {
			c = boards(on.yx, 0.31, gap, id) * 1.25;
			c = mix(c, vec3(0.30, 0.25, 0.17), 0.35 * soft(on * 2.3));
		} else if (kind < 0.62) {
			c = boards(on, 0.29, gap, id);
			seam = step(on.y, 6.9);
		} else {  // Sailcloth, patched, with the number of the ferry gone from it.
			c = vec3(0.60, 0.52, 0.38) * (0.86 + 0.16 * soft(on * vec2(9.0, 7.0)) + 0.05 * sin(on.x * 600.0) * sin(on.y * 420.0));
			c *= 0.80 + 0.26 * sin(on.x * 34.0 + 1.2);
			vec2 patch_ = abs(on - vec2(0.36, 0.42)) - vec2(0.11, 0.13);
			c = mix(c, vec3(0.33, 0.44, 0.42), smoothstep(0.004, -0.004, max(patch_.x, patch_.y)));
			c *= 1.0 - 0.35 * smoothstep(0.004, 0.0, abs(max(patch_.x, patch_.y) + 0.014)) * step(0.5, fract((on.x + on.y) * 60.0));
		}
		c *= mix(1.0, 0.25, smoothstep(0.010, 0.002, gap));
		// What light there is.
		vec3 to = here - lantern;
		float d = length(to * vec3(0.62, 1.0, 0.8));
		float flicker = 0.965 + 0.035 * sin(TIME * 6.3 + 1.7 * sin(TIME * 9.1));
		vec3 light = vec3(0.030, 0.040, 0.062) + vec3(0.030, 0.034, 0.030) * day;
		light += lit * flicker * (vec3(2.7, 1.55, 0.72) * exp(-d * d * 0.42) + vec3(0.55, 0.26, 0.10) * exp(-d * d * 0.16));
		if (kind > 0.62) light += mix(vec3(0.03, 0.05, 0.09), vec3(0.62, 0.55, 0.38), day) * (1.0 - 0.6 * drawn);
		// By the door, and under the hole once it is open.
		vec3 door = here - vec3(2.5, 0.7, -1.0);
		light += mix(vec3(0.05, 0.10, 0.19), vec3(1.05, 0.98, 0.70), day) * exp(-dot(door, door) * 0.75);
		vec3 up = here - vec3(0.0, 8.0, -1.7);
		light += drawn * mix(vec3(0.16, 0.25, 0.44), vec3(1.15, 1.08, 0.86), day) * (exp(-dot(up, up) * 0.13) + 0.35 * exp(-dot(here.xz, here.xz) * 0.35) * step(kind, 0.3) * step(0.2, kind));
		col = c * light;
		// Thin lines of outside between the boards.
		float slit = seam * smoothstep(0.0045, 0.0015, gap) * step(0.52, h(vec2(floor(on.x / (kind < 0.12 ? 0.27 : 0.29) + 0.5), floor(on.y * 0.7) + 2.0))) * smoothstep(0.1, 0.5, on.y);
		col += slit * mix(vec3(0.05, 0.10, 0.20), vec3(0.95, 0.80, 0.42), day) * 0.7;
		// The door itself.
		vec2 way = abs(vec2(here.z + 1.0, here.y - 0.9)) - vec2(0.50, 0.90);
		if (kind > 0.4 && kind < 0.6 && here.x > 2.4 && max(way.x, way.y) < 0.0) col = mix(vec3(0.05, 0.12, 0.20), vec3(0.66, 0.90, 0.82), day) * (0.75 + 0.35 * smoothstep(0.4, 1.4, here.y));
	}
	if (kind < 0.12 && here.y > 11.1 - abs(here.x) * 1.26 || kind < 0.7 && abs(here.x) > 2.8) col = vec3(0.0);
	col *= smoothstep(3.4, 1.2, here.z);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
