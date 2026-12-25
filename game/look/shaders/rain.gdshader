shader_type spatial;
// A soft shower, all in one drawing: strokes round the camera, rings where they land, drops they knock up, and drips
// from the edge of a roof. Every point knows its own four random numbers, so nothing is worked out on the processor.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_shade;
global uniform vec3 g_deep;
global uniform float g_night;
uniform float amount = 0.0;  // How much of it is falling, 0 to 1, and to 2 in a storm.
uniform float drip = 0.0;  // Roofs go on dripping for a while afterwards.
uniform vec3 about;  // The middle of the air that is in the picture.
uniform vec2 lean = vec2(0.1, 0.0);  // How far it is blown aside for each metre it falls.
uniform vec3 here;  // The player, in the space of the ground they stand on.
uniform mat4 space;  // From there to the world.
uniform sampler2D ground : repeat_disable, filter_nearest, hint_default_black;  // Red: what lies on each tile, in steps of 5 cm. 0 where nothing can land.
uniform vec2 corner;
uniform float low = -1.0;
uniform vec4 edge_a[6];  // The two ends of a dripping edge. w is the ground under it, or below -90 for none.
uniform vec4 edge_b[6];
const vec3 BOX = vec3(26.0, 17.0, 26.0);
const float REACH = 9.0;
varying vec3 paint;

// Hash without Sine by David Hoskins, MIT. Its notice is in licences/shaders.txt.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// A long drop: pointed above, rounder below, light on one side and dark on the other so that it shows against anything.
vec3 stroke(vec3 at, vec3 way, vec2 shape, float wide, float len, vec3 eye, float dot_) {
	vec3 to = eye - at;
	return at + way * shape.y * len + normalize(cross(way, to)) * shape.x * max(wide, dot_ * length(to));
}

// How wide a ring's line is through its life: never less than a dot of the screen, and at the end nothing.
float thin(float wide, float t, float dot_) {
	return t > 0.9 ? 0.0 : max(wide * (1.0 - t) * smoothstep(0.0, 0.08, t), dot_ * 1.25);
}

// A ring lying flat is seen from the side, so its near and far parts look thin. This makes them as wide as the rest.
float seen(vec2 way, vec3 to) {
	vec2 flat_ = to.xz / max(length(to.xz), 0.001);
	float c = dot(way, flat_);
	float low_ = to.y / length(to);
	return 1.0 / sqrt(max(1.0 - c * c * (1.0 - low_ * low_), 0.03));
}

void vertex() {
	vec4 own = CUSTOM0;
	float kind = UV.x;
	vec3 shape = VERTEX;
	vec3 white = mix(g_light, g_top, 0.25);
	paint = white;
	vec3 gone = vec3(0.0, -50.0, 0.0);
	vec3 at = gone;
	float dot_ = 2.3 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);  // Never thinner than a good two dots of the screen.
	if (kind < 0.5) {
		float fall = own.y * BOX.y - TIME * mix(7.2, 8.6, own.w);
		float turn_ = floor((fall - about.y) / BOX.y + 0.5);
		float y = fall - turn_ * BOX.y;
		vec2 side = vec2(own.x + hash(vec2(turn_, own.z * 91.0)), own.z + hash(vec2(own.x * 77.0, turn_))) * BOX.xz - lean * y;
		vec2 xz = side - floor((side - about.xz) / BOX.xz + 0.5) * BOX.xz;
		vec3 p = vec3(xz.x, y, xz.y);
		vec3 off = abs(p - about) / BOX * 2.0;
		float size = smoothstep(1.0, 0.86, max(off.x, off.z)) * smoothstep(1.0, 0.94, off.y) * step(UV.y, amount) * smoothstep(3.5, 6.0, distance(p, CAMERA_POSITION_WORLD));
		vec3 way = normalize(vec3(-lean.x, 1.0, -lean.y));
		at = size > 0.0 ? stroke(p, way, shape.xy * vec2(size, size), 0.011, mix(0.34, 0.72, own.w), CAMERA_POSITION_WORLD, dot_) : gone;
		paint = shape.z > 0.5 ? white : mix(g_shade, g_deep, 0.35) * mix(1.0, 1.25, g_night);
	} else if (kind < 2.5) {
		// Rings on the ground and the drops that jump up from them.
		float t = TIME * mix(1.15, 1.7, own.y) + own.w * 7.0;
		float turn_ = floor(t);
		t -= turn_;
		vec2 cell = floor(vec2(hash(vec2(turn_, own.x * 83.0)), hash(vec2(own.z * 71.0, turn_ + 9.0))) * REACH * 2.0);
		vec2 mid = floor(here.xz - corner);
		cell -= floor((cell - mid) / (REACH * 2.0) + 0.5) * REACH * 2.0;
		vec2 size = vec2(textureSize(ground, 0));
		vec2 uv = (cell + 0.5) / size;
		float tall = textureLod(ground, uv, 0.0).r * 255.0;
		bool open = tall > 0.5 && uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0 && UV.y < amount;
		if (open) {
			vec2 spot = cell + 0.5 + (vec2(hash(vec2(own.x * 31.0, turn_)), hash(vec2(turn_, own.w * 57.0))) - 0.5) * 0.52;
			vec3 p = vec3(spot.x + corner.x, tall * 0.05 + low, spot.y + corner.y);
			if (kind < 1.5) {
				float r = mix(0.05, 0.23, 1.0 - (1.0 - t) * (1.0 - t));
				vec3 to = CAMERA_POSITION_WORLD - (space * vec4(p, 1.0)).xyz;
				float band = thin(0.040, t, length(to) * dot_ * seen(normalize((space * vec4(shape.x, 0.0, shape.z, 0.0)).xz), to));
				p += vec3(shape.x, 0.0, shape.z) * (r + (shape.y - 0.5) * band) + vec3(0.0, 0.03, 0.0);
				at = (space * vec4(p, 1.0)).xyz;
			} else {
				float up = t / 0.42;
				float s = step(up, 1.0) * (1.0 - up * 0.6);
				float a = own.x * 40.0 + floor(shape.z) * 2.1;
				p += vec3(cos(a), 0.0, sin(a)) * up * 0.13 + vec3(0.0, 0.03 + 0.62 * up * (1.0 - up), 0.0);
				at = s > 0.0 ? stroke((space * vec4(p, 1.0)).xyz, vec3(0.0, 1.0, 0.0), shape.xy * s, 0.020, 0.075, CAMERA_POSITION_WORLD, dot_) : gone;
			}
		}
	} else if (kind < 3.5) {
		// Rings on the open sea. Further off they are fewer and larger.
		float t = TIME * mix(0.55, 0.9, own.y) + own.w * 7.0;
		float turn_ = floor(t);
		t -= turn_;
		vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
		float way = atan(ahead.x, ahead.z) + (hash(vec2(turn_, own.x * 83.0)) - 0.5) * 1.1;
		float far = mix(10.0, 85.0, pow(hash(vec2(own.z * 71.0, turn_)), 1.4));
		vec3 p = CAMERA_POSITION_WORLD + vec3(sin(way), 0.0, cos(way)) * far;
		if (length(p.xz) > 152.0 && UV.y < amount) {
			float r = mix(0.10, 0.55, 1.0 - (1.0 - t) * (1.0 - t)) * (1.0 + far * 0.012);
			float band = thin(0.09 * (1.0 + far * 0.012), t, far * dot_ * seen(shape.xz, CAMERA_POSITION_WORLD - p));
			at = vec3(p.x, 0.05, p.z) + vec3(shape.x, 0.0, shape.z) * (r + (shape.y - 0.5) * band);
		}
	} else {
		int i = int(own.x * 5.999);
		vec4 a = edge_a[i];
		vec4 b = edge_b[i];
		if (a.w > -90.0 && UV.y < drip) {
			float t = TIME * mix(0.45, 0.75, own.y) + own.w * 7.0;
			float turn_ = floor(t);
			t -= turn_;
			vec3 p = mix(a.xyz, b.xyz, fract(own.z + turn_ * 0.618));
			float gather = smoothstep(0.0, 0.5, t);
			float down = max(t - 0.55, 0.0) / mix(0.45, 0.75, own.y);
			p.y -= 4.9 * down * down * 1.6 + 0.05 * gather;
			at = p.y > a.w ? stroke((space * vec4(p, 1.0)).xyz, vec3(0.0, 1.0, 0.0), shape.xy * gather, 0.024, mix(0.09, 0.26, smoothstep(0.0, 0.3, down)), CAMERA_POSITION_WORLD, dot_) : gone;
			paint = shape.z > 0.5 ? white : mix(g_shade, g_deep, 0.2);
		}
	}
	VERTEX = at;
}

void fragment() {
	vec3 col = clamp(paint, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
