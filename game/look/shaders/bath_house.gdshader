shader_type spatial;
// The old bath house behind the Green Pool: walls, floor and the warm bath sunk in it, all tiles. It keeps its own light:
// a slant of day through the hole in the roof, two oil lamps by night, and the green that comes in at the door.
// Vertex colour: red says which part this is (0 wall, 0.25 floor, 0.5 the bath, 0.75 what is outside).
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform float day = 1.0;
uniform float soft_edge = 0.0;
uniform vec3 door = vec3(-3.05, 1.0, -2.55);
uniform float bath_at = 1.0;
uniform float bath_wide = 1.75;
uniform float water = -0.10;
varying vec3 here;
varying vec3 out_;
varying float kind;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

// One tile: how far in from its edge, and a number of its own.
vec2 tile(vec2 p, out vec2 at) {
	vec2 id = floor(p);
	at = fract(p) - 0.5;
	return vec2(0.5 - max(abs(at.x), abs(at.y)), h(id));
}

float crab(vec2 p) {  // Laid in the bottom of the bath, in white.
	p.x = abs(p.x);
	float d = length(p / vec2(0.34, 0.24)) - 1.0;
	d = min(d * 0.24, length((p - vec2(0.50, 0.30)) / vec2(0.13, 0.17)) * 0.14 - 0.14);
	vec2 q = p - vec2(0.36, 0.12);
	d = min(d, max(abs(q.x - q.y * 0.6) - 0.035, abs(q.y - 0.06) - 0.10));
	for (int i = 0; i < 3; i++) {
		vec2 l = p - vec2(0.36, -0.04 - 0.10 * float(i));
		d = min(d, max(abs(l.y + abs(l.x - 0.08) * 0.9) - 0.028, abs(l.x - 0.05) - 0.15));
	}
	return min(d, length(p - vec2(0.10, 0.30)) - 0.05);
}

void vertex() {
	here = VERTEX;
	out_ = NORMAL;
	kind = COLOR.r;
}

void fragment() {
	vec3 n = normalize(out_);
	vec3 col;
	vec2 at;
	float gloss = 0.0;
	vec3 morning = mix(vec3(0.20, 0.30, 0.55), vec3(1.10, 1.02, 0.78), day);
	if (kind > 0.70) {  // The green outside, very bright.
		float leaf = soft(here.xy * 5.0 + vec2(TIME * 0.05, 0.0)) * 0.6 + soft(here.xy * 13.0) * 0.4;
		col = mix(vec3(0.18, 0.42, 0.16), vec3(0.95, 1.00, 0.62), smoothstep(0.3, 0.75, leaf)) * mix(0.16, 1.15, day);
	} else {
		if (kind < 0.12) {
			float a = atan(here.x, -here.z);
			vec2 p = vec2(a * 4.2 / 0.42, here.y / 0.42);
			vec2 t = tile(p, at);
			float grout = smoothstep(0.012, 0.035, t.x);
			vec3 cream = mix(vec3(0.70, 0.72, 0.62), vec3(0.80, 0.80, 0.70), t.y);
			vec3 blue = mix(vec3(0.055, 0.16, 0.40), vec3(0.09, 0.24, 0.50), t.y);
			vec3 c = cream;
			float low = floor(p.y);
			if (low < 3.0) {  // A band of quarter circles below, no two the same way round.
				vec2 q = at * vec2(step(0.5, fract(t.y * 7.0)) * 2.0 - 1.0, step(0.5, fract(t.y * 13.0)) * 2.0 - 1.0);
				float r = min(length(q - 0.5), length(q + 0.5));
				c = mix(c, blue, smoothstep(0.17, 0.15, abs(r - 0.5)) * (1.0 - 0.8 * smoothstep(0.035, 0.02, abs(r - 0.5))));
			} else if (low == 3.0) {
				c = mix(blue, vec3(0.75, 0.42, 0.10), smoothstep(0.02, 0.0, abs(at.y) - 0.10));
			} else if (low == 12.0) {
				c = blue;
			} else if (t.y > 0.90) {
				c = mix(c, blue, smoothstep(0.02, 0.0, abs(length(at) - 0.24) - 0.05));
			}
			c *= 0.93 + 0.14 * soft(p * 1.7);
			// Gone in places, with the old wall behind.
			float lost = step(0.965, h(floor(p) + 7.0)) * step(4.0, low) + step(0.80, soft(floor(p) * 0.31 + 3.0)) * step(7.0, low);
			vec3 wall = mix(vec3(0.42, 0.33, 0.24), vec3(0.52, 0.43, 0.32), soft(here.xy * 6.0 + here.z));
			c = mix(c, wall, min(lost, 1.0));
			grout = max(grout, min(lost, 1.0));
			float moss = smoothstep(0.52, 0.80, soft(p * 0.45 + 9.0) + 0.05 * here.y - 0.12);
			c = mix(c, vec3(0.16, 0.30, 0.10), moss * 0.75);
			col = mix(vec3(0.34, 0.33, 0.27), c, grout);
			gloss = grout * (1.0 - min(lost, 1.0)) * (1.0 - moss);
		} else if (kind < 0.37) {
			vec2 t = tile(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * here.xz / 0.46, at);
			vec2 id = floor(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * here.xz / 0.46);
			float odd = mod(id.x + id.y, 2.0);
			vec3 c = mix(mix(vec3(0.44, 0.17, 0.09), vec3(0.55, 0.25, 0.13), t.y), mix(vec3(0.62, 0.55, 0.42), vec3(0.72, 0.66, 0.52), t.y), odd);
			float rim = length(here.xz - vec2(0.0, bath_at)) - bath_wide;
			if (rim < 0.34) {
				float round_ = atan(here.x, here.z - bath_at) * 9.0;
				at = vec2(fract(round_) - 0.5, rim / 0.34 - 0.5);
				t = vec2(0.5 - max(abs(at.x), abs(at.y)), h(vec2(floor(round_), 3.0)));
				c = mix(vec3(0.06, 0.18, 0.42), vec3(0.10, 0.27, 0.52), t.y);
				c = mix(c, vec3(0.82, 0.80, 0.68), smoothstep(0.03, 0.0, abs(at.y - 0.18 * sin(at.x * 6.283)) - 0.06));
			}
			col = mix(vec3(0.26, 0.21, 0.16), c * (0.92 + 0.16 * soft(here.xz * 3.0)), smoothstep(0.012, 0.04, t.x));
			gloss = 0.7;
		} else {
			float deep = max(water - here.y, 0.0);
			vec2 flat_ = here.xz - vec2(0.0, bath_at);
			flat_ += deep * 0.035 * vec2(sin(flat_.y * 7.0 + TIME * 1.1), sin(flat_.x * 8.0 - TIME * 0.9));
			vec2 p = n.y > 0.6 ? flat_ / 0.105 : vec2(atan(flat_.x, flat_.y) * 16.0, here.y / 0.105);
			vec2 t = tile(p, at);
			vec3 c = mix(vec3(0.10, 0.46, 0.46), vec3(0.20, 0.62, 0.55), t.y);
			if (n.y > 0.6 && here.y < -0.7) c = mix(c, vec3(0.90, 0.90, 0.76), smoothstep(0.02, -0.02, crab(floor(p) * 0.105 / 0.95)));
			col = mix(vec3(0.42, 0.52, 0.46), c, smoothstep(0.03, 0.09, t.x));
			// The light that dances on the bottom.
			vec2 w = flat_ * 5.0;
			float net = abs(sin(w.x + sin(w.y * 1.3 + TIME * 0.7)) + sin(w.y * 1.1 + sin(w.x * 1.2 - TIME * 0.6)));
			col *= 0.85 + 0.55 * exp(-net * 4.0) * step(0.001, deep) * mix(0.4, 1.0, day);
			col *= exp(-deep * vec3(0.95, 0.18, 0.24));
			gloss = 0.0;
		}
		float up = clamp(here.y / 9.0, 0.0, 1.0);
		vec3 light = mix(vec3(0.055, 0.085, 0.15), vec3(0.47, 0.50, 0.43), day) * (0.92 - 0.35 * up);
		// Under the hole in the roof.
		vec2 off = here.xz - vec2(0.55, 0.35) * (1.0 - here.y / 9.0);
		light += morning * 0.60 * exp(-dot(off, off) * 0.22) * (0.35 + 0.65 * max(n.y, 0.0));
		light += morning * 0.30 * smoothstep(5.0, 8.6, here.y);
		vec3 to = door - here;
		light += mix(vec3(0.02, 0.05, 0.08), vec3(0.45, 0.62, 0.30), day) * exp(-dot(to, to) * 0.55);
		for (int i = 0; i < 2; i++) {
			vec3 l = vec3(i == 0 ? -2.75 : 2.75, 3.15, -2.55) - here;
			light += vec3(1.25, 0.66, 0.26) * exp(-dot(l, l) * 0.16) * mix(0.95, 0.10, day) * (0.96 + 0.04 * sin(TIME * 7.0 + float(i) * 2.0 + sin(TIME * 11.0)));
		}
		light += vec3(0.10, 0.22, 0.20) * exp(-abs(here.y) * 0.8) * mix(0.35, 0.6, day);
		col *= light;
		// A shine on the glaze.
		vec3 v = normalize(VIEW);
		vec3 r = reflect(-v, normalize(NORMAL));
		r = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
		col += gloss * morning * 0.16 * pow(max(r.y, 0.0), 5.0);
	}
	col *= smoothstep(8.8, 3.2, here.z);
	col *= mix(1.0, smoothstep(0.02, 0.55, abs(dot(normalize(NORMAL), normalize(VIEW)))), soft_edge * smoothstep(5.0, 7.5, here.y));
	col += vec3(0.0020, 0.0065, 0.0060);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
