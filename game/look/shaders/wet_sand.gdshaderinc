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

void sand(vec2 p, inout vec3 c, out float coat, out float water_, out vec2 slope) {
	vec4 grain = texture(brush, p * 0.9);
	vec4 broad = texture(brush, p * 0.21 + 0.3);
	// The outline: a rounded patch with a wandering edge, all of it wet towards the sea.
	vec2 mid = size * 0.5;
	vec2 q = abs(p - mid) - mid + 0.16;
	if (p.y > mid.y) q.y = -0.3;
	float out_ = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.24;
	out_ += 0.030 * sin(p.x * 4.1 + p.y * 1.7) + 0.026 * sin(p.y * 5.3 - p.x * 2.2 + 1.0) + (grain.b - 0.5) * 0.05;
	float wet = smoothstep(0.045, -0.045, out_);
	float soaked = smoothstep(-0.02, 0.03, p.y - reached - 0.05 * sin(p.x * 3.1 + 1.0));
	vec3 dry = c;
	c = mix(c, c * vec3(0.66, 0.60, 0.55), wet);
	c = mix(c, c * vec3(0.80, 0.79, 0.80), soaked);
	c *= 1.0 - 0.16 * smoothstep(0.05, 0.0, abs(out_ + 0.01));  // A darker line where wet meets dry.
	coat = mix(0.12, 0.62 + 0.25 * soaked, wet);

	vec2 t = size / vec2(textureSize(relief, 0));
	float h = relief_at(p);
	slope = vec2(relief_at(p + vec2(t.x, 0.0)) - relief_at(p - vec2(t.x, 0.0)), relief_at(p + vec2(0.0, t.y)) - relief_at(p - vec2(0.0, t.y))) / (2.0 * t) * 0.01;
	float low = smoothstep(-0.3, -2.0, h);
	float high = smoothstep(0.12, 0.8, h);
	c *= mix(vec3(1.0), vec3(0.58, 0.54, 0.54), low);
	c = mix(c, dry * vec3(0.93, 0.90, 0.86), high * 0.62);  // What is pushed up dries first.
	coat = mix(coat, 1.0, low);
	coat *= 1.0 - 0.75 * high;

	// The sea: a thick white lip, bubbles behind it, and then water.
	float s = p.y - sea_edge(p.x);
	water_ = max(smoothstep(-0.004, 0.004, s), quiet_sea);
	c *= 1.0 - 0.35 * smoothstep(-0.05, 0.0, s) * (1.0 - water_);
	if (water_ > 0.0) {
		float deep = smoothstep(0.0, 0.75, s);
		vec2 way = p + (broad.rg - 0.5) * 0.35;
		float net = cells(way * vec2(6.5, 5.0));
		float fine = cells(way * vec2(13.0, 11.0) + 7.0);
		float lip = smoothstep(0.085 + 0.05 * (broad.b - 0.5), 0.060, s);
		float lace = smoothstep(0.16, 0.07, net) * smoothstep(1.3, 0.15, s) + smoothstep(0.20, 0.08, fine) * smoothstep(0.42, 0.10, s);
		vec3 water = mix(c * vec3(0.62, 0.80, 0.86), lin(g_sea) * 0.95, 0.30 + 0.62 * deep);
		water = mix(water, vec3(0.86, 0.89, 0.86), clamp(max(lip, lace), 0.0, 1.0));
		water *= 1.0 - 0.22 * smoothstep(0.03, 0.0, abs(s - 0.092)) * (1.0 - lace);
		c = mix(c, water, water_);
		vec2 bump = (texture(brush, p * 0.35 + vec2(TIME * 0.012, TIME * 0.02)).rg - 0.502) * 0.5;
		bump.y -= 0.9 * smoothstep(0.05, 0.0, s) - 0.35 * smoothstep(0.05, 0.075, s) * smoothstep(0.10, 0.08, s);  // The lip is round.
		slope = mix(slope, bump, water_);
		coat = mix(coat, mix(0.9, 0.35, clamp(max(lip, lace), 0.0, 1.0)), water_);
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
