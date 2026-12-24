shader_type spatial;
// Everything in the hollow of the big crab's shell, in the water and out of it. It keeps its own light: the sky comes down
// through the barnacle's mouth high up, and the water lights the dry side. Positions are measured from the room.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform mat4 room = mat4(1.0);  // From the world into the room.
uniform float day = 1.0;  // 1 by day, 0 at night.
uniform float dry = 0.0;  // 1 for what is on this side of the water.
uniform float bare = 0.0;  // 1 for the wall at the back, which is mostly water by then.
uniform float face = -0.6;
uniform float octopus = 0.0;  // 1 for its skin: spots are drawn by where on it a point is.
varying vec3 here;
varying vec3 out_;
varying float glow;
varying vec3 eye;
varying vec3 own;

float web(vec2 p, float t) {  // The net of light that moves over the bottom of the sea.
	vec2 q = p + vec2(sin(p.y * 1.3 + t * 0.7), cos(p.x * 1.1 - t * 0.6)) * 0.55;
	float a = sin(q.x * 3.1 + t * 0.8) + sin(q.y * 2.7 - t * 0.9) + sin((q.x + q.y) * 2.2 + t * 0.5);
	return pow(1.0 - abs(a) / 3.0, 7.0);
}

void vertex() {
	vec3 at = VERTEX;
	own = VERTEX;
	at.x += sin(TIME * 0.9 + VERTEX.y * 1.7 + VERTEX.z) * 0.13 * UV2.x * (1.0 - dry);
	glow = max(UV2.y, 0.0);
	mat4 to = room * MODEL_MATRIX;
	here = (to * vec4(at, 1.0)).xyz;
	out_ = mat3(to) * NORMAL;
	eye = (room * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - here;
	VERTEX = at;
}

void fragment() {
	vec3 n = normalize(out_);
	if (dot(n, eye) < 0.0) n = -n;  // An open sheet is seen from either side.
	vec3 c = lin(clamp(COLOR.rgb, 0.0, 1.0)) * mix(0.60, 1.0, COLOR.a);
	if (octopus > 0.5) {
		float dots = smoothstep(0.62, 0.72, sin(own.x * 17.0) * sin(own.y * 15.0 + 1.0) * sin(own.z * 16.0 + 0.5) * 2.4);
		c = mix(lin(vec3(0.86, 0.27, 0.18)), lin(vec3(0.98, 0.76, 0.52)), dots * 0.85);
	}
	vec3 sun = mix(vec3(0.20, 0.34, 0.62), vec3(1.05, 1.12, 0.98), day);
	float high = clamp(here.y / 8.0, 0.0, 1.0);
	vec3 sea = mix(mix(vec3(0.002, 0.020, 0.070), vec3(0.006, 0.075, 0.170), high), mix(vec3(0.002, 0.066, 0.120), vec3(0.018, 0.370, 0.400), high * high), day);
	vec3 col;
	if (dry > 0.5) {
		// The water is a tall window: the nearer to it and the more a side is turned that way, the brighter.
		float to = here.z - face;
		float facing = 0.55 + 0.45 * dot(n, normalize(vec3(-here.x * 0.25, 0.35, -1.0)));
		vec3 light = mix(vec3(0.030, 0.095, 0.200), vec3(0.10, 0.62, 0.66), day) * facing * (0.22 + 1.05 * exp(-to * 0.42));
		light += mix(vec3(0.010, 0.022, 0.050), vec3(0.052, 0.085, 0.100), day);
		light += sun * 0.55 * web(here.xy * 0.8 + here.z * 0.5, TIME) * exp(-to * 0.55) * facing;
		vec3 v = vec3(-1.42, 0.0, 0.62) - here;  // Down the rope comes a little daylight.
		light += sun * vec3(1.0, 0.86, 0.62) * 0.75 * exp(-dot(v.xz, v.xz) * 2.6) * (0.35 + 0.65 * max(n.y, 0.0));
		col = c * light;
		vec3 pearl = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + here.y * 1.1 + here.x * 0.9 + here.z * 1.7);
		col += pearl * light * 0.10 * smoothstep(0.35, 0.9, facing);
	} else {
		float in_ = max(face - here.z, 0.0);
		float up = 0.5 + 0.5 * n.y;
		vec3 light = sun * (0.26 + 0.86 * up) * mix(0.62, 1.05, high);
		light += vec3(0.10, 0.30, 0.34) * mix(0.45, 1.0, day) * (0.4 + 0.6 * max(n.z, 0.0));  // From this side, so faces can be read.
		light += sun * 1.1 * web(here.xz * 1.15 + here.y * 0.25, TIME) * max(n.y, 0.0);
		col = c * light;
		float lost = 1.0 - exp(-in_ * mix(0.24, 0.17, day));
		lost = max(lost, bare * 0.80);
		// Shafts from the mouth of the barnacle, high on the right.
		float a = (here.x - 1.6) / max(10.5 - here.y, 0.5);
		float shaft = pow(0.5 + 0.5 * sin(a * 21.0 + 0.5 * sin(TIME * 0.21)), 3.0) * pow(0.5 + 0.5 * sin(a * 9.0 - TIME * 0.13), 1.5);
		sea += sun * shaft * smoothstep(0.7, 0.1, abs(a + 0.12)) * (0.03 + 0.17 * high) * mix(0.35, 1.0, day);
		col = mix(col, sea, lost);
		col += c * glow * 1.25 * exp(-in_ * 0.08);
	}
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
}
