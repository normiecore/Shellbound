shader_type spatial;
// Dripstone and crystals inside a cave. No sun gets here: there is dim indigo from above, green light thrown up by the
// pool and moving with it, and whatever comes in at the mouth. Crystals (UV2.y above 0) have a light of their own.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
global uniform vec2 g_fog;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float opened = 0.0;  // 1 when the stone has gone from the second mouth.
uniform float round_at = 0.0;  // Light that goes once round the walls when the cave sings, 0 to 1.
uniform float round_strong = 0.0;
varying vec3 here;
varying vec3 facing;
varying vec3 world;
varying vec3 paint_;
varying float open_;
varying float glass;

void vertex() {
	here = VERTEX;
	facing = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint_ = lin(COLOR.rgb);
	open_ = COLOR.a;
	glass = UV2.y;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 eye = transpose(mat3(MODEL_MATRIX)) * normalize(CAMERA_POSITION_WORLD - world);
	if (dot(n, eye) < 0.0) n = -n;
	float day = 1.0 - 0.80 * g_night;
	vec3 sky = lin(g_light) * day;
	vec3 col;
	if (glass > 0.5) {
		// Light gathers in the edges and the tips, and each side of a point catches a different amount.
		float side = 0.5 + 0.5 * dot(n, normalize(vec3(0.6, 0.5, 0.4)));
		float edge = pow(1.0 - max(dot(n, eye), 0.0), 2.5);
		float breath = 0.92 + 0.08 * sin(TIME * 0.7 + here.x * 2.0);
		col = paint_ * (0.22 + 1.25 * side * side) * breath + mix(paint_, vec3(1.0), 0.25) * edge * 0.40;
		col += vec3(0.9, 1.0, 1.0) * pow(max(dot(n, normalize(vec3(0.25, 0.75, 0.6) + eye)), 0.0), 60.0) * 0.8;
	} else {
		vec4 h = texture(brush, vec2(here.x + here.z, here.y) * 0.30);
		vec3 base = paint_ * (0.86 + 0.28 * h.b);
		float up = n.y * 0.5 + 0.5;
		vec3 lit = mix(vec3(0.07, 0.06, 0.17), vec3(0.12, 0.11, 0.33), up);
		// The pool is about 5 m by 4, with its middle here.
		vec2 off = (here.xz - vec2(0.2, -3.9)) / vec2(3.4, 2.6);
		float near = exp(-dot(off, off) * 0.42) * exp(-max(here.y - 0.4, 0.0) * 0.90) * 1.25;
		float a = texture(brush, vec2(here.x + here.z * 0.6, here.y * 0.6) * 0.22 + vec2(TIME * 0.012, TIME * 0.017)).a;
		float b = texture(brush, vec2(here.x - here.z * 0.4, here.y * 0.5) * 0.41 - vec2(TIME * 0.015, TIME * -0.010)).b;
		float web = smoothstep(0.44, 0.60, a * 0.5 + b * 0.5);
		lit += vec3(0.05, 0.62, 0.62) * near * (0.55 + 1.5 * web) * mix(1.0, 0.70, g_night);
		float in_ = smoothstep(-8.5, 1.5, here.z) * smoothstep(-0.5, 0.5, n.z * 0.7 + 0.3);
		lit += sky * (0.03 + 0.26 * in_);
		float beam = opened * exp(-pow((here.x + 2.2) / 2.6, 2.0)) * smoothstep(4.6, 2.4, here.y);
		lit += sky * vec3(1.0, 0.86, 0.68) * beam * (0.35 + 0.65 * max(n.z, 0.0)) * 0.95;
		if (round_strong > 0.0) {
			float way = atan(here.x, -here.z - 3.0) / 3.1416 - mix(-1.2, 1.2, round_at);
			lit += vec3(1.0, 0.72, 0.36) * round_strong * exp(-way * way * 14.0) * (0.35 + 0.9 * web) * smoothstep(0.4, 1.2, here.y) * smoothstep(5.0, 2.0, here.y);
		}
		col = base * lit * mix(0.35, 1.0, open_ * open_) * 1.25;
		// Wet stone.
		float q = max(dot(n, normalize(vec3(0.2, 0.5, 0.8) + eye)), 0.0);
		col += (vec3(0.10, 0.30, 0.34) + sky * 0.25) * pow(q, 46.0) * 0.55;
	}
	col = tone(col);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
