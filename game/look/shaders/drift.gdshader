shader_type spatial;
// The one kind of small thing that is in the air at a place: seeds, petals, leaves, bubbles, dust or blown foam. They
// cross a box of air fixed to the place, turning as they go, and are only ever solid or gone.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_horizon;
global uniform vec3 g_sun;
global uniform float g_night;
uniform float amount = 0.0;  // 0 none, 1 all of them.
uniform vec3 box = vec3(24.0, 4.0, 24.0);
uniform vec3 from_ = vec3(-12.0, 0.0, -12.0);  // The box's low corner.
uniform vec3 way = vec3(1.0, 0.0, 0.0);  // Metres a second.
uniform float wobble = 0.4;
uniform float tumble = 1.0;
uniform float face = 0.0;  // 1 for things that are drawn turned to the camera.
uniform float twinkle = 0.0;
uniform float hop = 0.0;  // Skips along the ground.
uniform float shine = 0.6;
uniform sampler2D ground : repeat_disable, filter_linear, hint_default_black;  // Green: height of the ground in steps of 5 cm.
uniform vec2 corner;
uniform float low = -1.0;
varying vec3 tint;
varying vec3 facing;
varying vec3 look_;

mat3 turned(vec3 axis, float a) {
	float s = sin(a), c = cos(a), k = 1.0 - c;
	return mat3(vec3(axis.x * axis.x * k + c, axis.x * axis.y * k + axis.z * s, axis.x * axis.z * k - axis.y * s),
			vec3(axis.x * axis.y * k - axis.z * s, axis.y * axis.y * k + c, axis.y * axis.z * k + axis.x * s),
			vec3(axis.x * axis.z * k + axis.y * s, axis.y * axis.z * k - axis.x * s, axis.z * axis.z * k + c));
}

void vertex() {
	vec4 own = CUSTOM0;
	vec3 p = fract(own.xyz + way * TIME / box);
	vec3 off = abs(p - 0.5) * 2.0;
	float size = smoothstep(1.0, 0.90, off.x) * smoothstep(1.0, 0.90, off.z) * smoothstep(1.0, 0.93, way.y > 0.0 ? off.y : 0.0) * smoothstep(UV.y, UV.y + 0.08, amount);
	float t = TIME * mix(0.7, 1.2, own.w) + own.w * 40.0;
	p = from_ + p * box;
	p += vec3(sin(t * 0.9), 0.55 * sin(t * 0.7 + own.x * 9.0), cos(t * 0.8 + own.z * 7.0)) * wobble;
	p.y += abs(sin(t * 2.6)) * hop;
	p.y += textureLod(ground, (p.xz - corner) / vec2(textureSize(ground, 0)), 0.0).g * 255.0 * 0.05 + low;
	if (twinkle > 0.0) size *= mix(1.0, 0.45 + 0.55 * pow(abs(sin(t * 1.3 + own.y * 20.0)), 6.0), twinkle);
	vec3 shape = VERTEX * size * mix(0.75, 1.25, own.w);
	if (face > 0.5) {
		mat3 back = transpose(mat3(MODEL_MATRIX));
		vec3 right = back * INV_VIEW_MATRIX[0].xyz;
		vec3 up = back * INV_VIEW_MATRIX[1].xyz;
		vec3 out_ = back * INV_VIEW_MATRIX[2].xyz;
		shape *= vec3(1.0 + 0.06 * sin(t * 3.0), 1.0 - 0.06 * sin(t * 3.0), 1.0);
		shape = right * shape.x + up * shape.y + out_ * shape.z;
		NORMAL = right * NORMAL.x + up * NORMAL.y + out_ * NORMAL.z;
	} else {
		mat3 r = turned(normalize(vec3(own.x - 0.5, 0.35, own.z - 0.5)), t * tumble) * turned(vec3(0.0, 1.0, 0.0), own.y * 6.283);
		shape = r * shape;
		NORMAL = r * NORMAL;
	}
	VERTEX = shape + p;
	tint = COLOR.rgb;
	facing = mat3(MODEL_MATRIX) * NORMAL;
	look_ = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 v = normalize(look_);
	if (dot(n, v) < 0.0) n = -n;
	vec3 sun = normalize(vec3(g_sun.x, max(g_sun.y, 0.45), g_sun.z));
	vec3 key = lin(g_light) * mix(1.25, 0.42, g_night);
	vec3 al = lin(tint);
	float d = dot(n, sun);
	vec3 col = al * (mix(lin(g_horizon) * 0.4, lin(g_top) * 0.55, n.y * 0.5 + 0.5) * mix(1.0, 1.9, g_night) + key * (max(d, 0.0) + 0.35 * max(-d, 0.0)));
	col += key * pow(max(dot(n, normalize(sun + v)), 0.0), 60.0) * shine;
	if (face > 0.5) col = al * mix(vec3(1.0), key * 1.7, g_night);  // Bubbles are all shine.
	if (twinkle > 0.0) col = max(col, al * (0.55 + 0.6 * abs(n.y)));  // Dust glitters in the dark, too.
	col = tone(col);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
