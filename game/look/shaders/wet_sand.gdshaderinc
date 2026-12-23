// Wet sand that has been drawn in, put into paint.gdshader by look/models/sand_models.gd so that it is lit like all else.
// `p` is metres across the drawing: x along the beach, y towards the sea. Heights in `relief` are in centimetres.
uniform sampler2D relief : repeat_disable, filter_linear;
uniform vec2 size = vec2(2.2, 2.64);
uniform float front = 2.86;  // Where the edge of the sea is just now.
uniform float reached = 2.72;  // How far up it has been, which stays darker for a while.
uniform float drawn = 1.0;  // 0 is smooth, whatever is in the picture.
uniform float quiet_sea = 0.0;  // 1 hides the drawing under still water, for players who want less movement.
varying float coat_s;
varying float sea_s;
varying float foam_s;
varying vec2 slope_s;
varying vec3 along_x;
varying vec3 along_z;

float relief_at(vec2 p) {
	return texture(relief, p / size).r * drawn;
}

float cells(vec2 p) {  // How far a point is from the seam between two bubbles.
	vec2 c = floor(p), f = p - c;
	float a = 8.0, b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 q = c + g;
		vec2 o = fract(sin(vec2(dot(q, vec2(12.7, 31.1)), dot(q, vec2(26.9, 18.3)))) * 43.55);
		vec2 d = g + 0.5 + 0.42 * sin(o * 6.283 + TIME * 0.35) - f;
		float l = dot(d, d);
		if (l < a) { b = a; a = l; } else { b = min(b, l); }
	}
	return sqrt(b) - sqrt(a);
}

float sea_edge(float x) {
	return front + 0.060 * sin(x * 2.3 + 0.7 + front * 0.5) + 0.034 * sin(x * 5.1 + 2.0 - front * 1.3) + 0.012 * sin(x * 13.0 + front * 4.0);
}

void sand(vec2 p, inout vec3 c, out float coat, out float water_, out float foam, out vec2 slope) {
	vec4 grain = texture(brush, p * 0.9);
	vec4 broad = texture(brush, p * 0.21 + 0.3);
	// The outline: a rounded patch with a wandering edge, all of it wet towards the sea.
	vec2 mid = size * 0.5;
	vec2 q = abs(p - mid) - mid + 0.16;
	if (p.y > mid.y) q.y = -0.3;
	float out_ = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.24;
	out_ += 0.030 * sin(p.x * 4.1 + p.y * 1.7) + 0.026 * sin(p.y * 5.3 - p.x * 2.2 + 1.0) + (grain.b - 0.5) * 0.05;
	float wet = smoothstep(0.045, -0.045, out_);
	float soaked = smoothstep(-0.03, 0.05, p.y - reached - 0.05 * sin(p.x * 3.1 + 1.0) - 0.03 * sin(p.x * 8.0) - (broad.b - 0.5) * 0.12);
	vec3 dry = c;
	c = mix(c, c * vec3(0.60, 0.53, 0.47), wet);
	c = mix(c, c * vec3(0.70, 0.69, 0.72), soaked);
	c *= 1.0 - 0.16 * smoothstep(0.05, 0.0, abs(out_ + 0.01));  // A darker line where wet meets dry.
	coat = mix(0.12, 0.70 + 0.30 * soaked, wet);

	vec2 t = size / vec2(textureSize(relief, 0));
	float s = p.y - sea_edge(p.x);
	float left_ = 1.0 - smoothstep(0.02, 0.42, s);  // Under water it goes soft and is gone.
	float h = relief_at(p) * left_;
	slope = vec2(relief_at(p + vec2(t.x, 0.0)) - relief_at(p - vec2(t.x, 0.0)), relief_at(p + vec2(0.0, t.y)) - relief_at(p - vec2(0.0, t.y))) / (2.0 * t) * 0.01 * left_;
	float low = smoothstep(-0.3, -2.0, h);
	float high = smoothstep(0.12, 0.8, h);
	c *= mix(vec3(1.0), vec3(0.40, 0.36, 0.37), low);
	c = mix(c, dry * vec3(0.95, 0.92, 0.88), high * 0.70);  // What is pushed up dries first.
	coat = mix(coat, 1.0, low);
	coat *= 1.0 - 0.75 * high;

	foam = 0.0;

	// The sea: a thick white lip, bubbles behind it, and then water.
	water_ = max(smoothstep(-0.004, 0.004, s), quiet_sea);
	c *= 1.0 - 0.35 * smoothstep(-0.05, 0.0, s) * (1.0 - water_);
	if (water_ > 0.0) {
		// Thin over the sand, so that it shows through, and deep where the sea always is.
		float open_sea = smoothstep(2.60, 3.10, p.y + 0.06 * sin(p.x * 3.1 + 0.4) + 0.04 * sin(p.x * 7.3));
		float deep = smoothstep(0.0, 1.6, s);
		vec2 way = p + 0.05 * vec2(sin(p.y * 7.0 + TIME * 0.3), sin(p.x * 6.0 - TIME * 0.24));
		float net = cells(way * vec2(6.0, 4.4));
		float fine = cells(way * vec2(13.0, 11.0) + 7.0);
		float lip = smoothstep(0.085 + 0.05 * (broad.b - 0.5), 0.060, s);
		float torn = 0.10 + 0.10 * sin(p.x * 4.3 + front * 3.0) * sin(p.y * 5.0 + 1.0) + (broad.b - 0.5) * 0.10;  // Here thick, there broken off.
		float lace = smoothstep(torn, torn - 0.07, net) * smoothstep(0.50, 0.12, s) + smoothstep(0.20, 0.08, fine) * smoothstep(0.34 + torn, 0.10, s);
		vec3 water = mix(c * vec3(0.70, 0.95, 0.95), vec3(0.100, 0.330, 0.390), 0.38 + 0.44 * deep);
		water = mix(water, lin(g_sea) * 0.95, open_sea);
		foam = clamp(max(lip, lace), 0.0, 1.0);
		water = mix(water, vec3(0.86, 0.89, 0.86), foam);
		water *= 1.0 - 0.22 * smoothstep(0.03, 0.0, abs(s - 0.092)) * (1.0 - lace);
		c = mix(c, water, water_);
		vec2 bump = (texture(brush, p * 0.35 + vec2(TIME * 0.012, TIME * 0.02)).rg - 0.502) * 0.12;
		bump += 0.05 * vec2(sin(p.x * 9.0 + p.y * 5.0 + TIME * 1.3), sin(p.y * 11.0 - p.x * 4.0 - TIME * 1.7));
		bump.y -= 0.9 * smoothstep(0.05, 0.0, s) - 0.35 * smoothstep(0.05, 0.075, s) * smoothstep(0.10, 0.08, s);  // The lip is round.
		slope = mix(slope, bump, water_);
		coat = mix(coat, mix(0.9, 0.35, foam), water_);
	}
}

vec3 sand_normal() {
	return normalize(normalize(world_normal) - along_x * slope_s.x - along_z * slope_s.y);
}

// Whether something between here and the sun stands in its light: the rim, and the wall of the groove.
float sand_shade(vec3 sun) {
	vec2 p = object_pos.xz;
	if (sea_s > 0.5 || drawn <= 0.0) return 1.0;
	vec2 to = vec2(dot(sun, along_x), dot(sun, along_z));
	float up = max(sun.y, 0.2) * 100.0;  // In centimetres.
	float h = relief_at(p);
	float over_ = 0.0;
	for (int i = 1; i <= 5; i++) {
		float d = float(i) * 0.0085;
		over_ = max(over_, relief_at(p + to * d) - h - up * d * 0.80);
	}
	return 1.0 - 0.85 * smoothstep(0.05, 0.40, over_);
}

// Further out it is the sea itself, worked out as in water.gdshader, so that no edge shows where the two meet.
vec3 sand_sea(vec3 col, vec3 v) {
	float s = object_pos.z - sea_edge(object_pos.x);
	float k = sea_s * smoothstep(0.10, 0.50, s) * smoothstep(2.60, 3.10, object_pos.z + 0.06 * sin(object_pos.x * 3.1 + 0.4) + 0.04 * sin(object_pos.x * 7.3)) * (1.0 - foam_s) * (1.0 - quiet_sea);
	if (k <= 0.0) return col;
	vec4 a = texture(brush, world_pos.xz * 0.055 + vec2(TIME * 0.006, TIME * 0.004));
	vec4 b = texture(brush, world_pos.xz * 0.17 + vec2(-TIME * 0.011, TIME * 0.008));
	vec2 g = (a.rg - 0.502) * 0.30 + (b.rg - 0.502) * 0.12;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 sea = lin(g_sea) * (0.62 + 0.55 * max(dot(n, normalize(g_sun)), 0.0));
	sea = mix(sea, lin(g_top), 0.066);
	for (int i = 0; i < 4 && g_night > 0.0; i++) {
		if (lamps[i].w <= 0.0) break;
		vec3 to = lamps[i].xyz - world_pos;
		float d = dot(to, to);
		if (d > 250.0) continue;
		sea += vec3(1.0, 0.45, 0.14) * lamps[i].w * g_night * exp(-d * 0.02) * (0.03 + 2.5 * pow(max(dot(n, normalize(normalize(to) + v)), 0.0), 90.0));
	}
	sea = clamp(sea * 1.05, 0.0, 1.0);
	sea = mix(12.92 * sea, 1.055 * pow(max(sea, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, sea));
	return mix(col, sea, k);
}
