shader_type spatial;
// The cupboard under Nell's stairs and what is in it: painted boards and paper boxes by the light of one lantern.
// Vertex colour is what a thing is painted. With `pictured`, UV finds a picture to lay over that.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform sampler2D pictures : filter_linear_mipmap, hint_default_white;
uniform float pictured = 0.0;
uniform float day = 1.0;
uniform vec3 lantern = vec3(-1.05, 2.5, 0.35);  // In the cupboard's own space, which is `room` metres over the world's.
uniform mat4 to_room;
uniform vec4 shine = vec4(0.0);  // A light of its own that comes on in the last box: where, and how bright.
varying vec3 here;
varying vec3 way;

void vertex() {
	here = (to_room * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(mat3(to_room) * mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (pictured > 0.5) c *= texture(pictures, UV).rgb;
	c = lin(c);
	vec3 n = normalize(way);
	vec3 to = lantern - here;
	float d = length(to);
	to /= d;
	float flicker = 0.97 + 0.03 * sin(TIME * 5.7 + 1.7 * sin(TIME * 8.3));
	float facing = 0.32 + 0.68 * max(0.0, dot(n, to) * 0.7 + 0.3);
	vec3 light = vec3(0.10, 0.10, 0.13) + vec3(0.05, 0.05, 0.04) * day;
	light += vec3(1.75, 1.18, 0.66) * flicker * facing * exp(-d * d * 0.085);
	// By the door, on the right.
	vec3 door = vec3(1.9, 1.0, 0.6) - here;
	light += mix(vec3(0.04, 0.08, 0.16), vec3(0.80, 0.78, 0.62), day) * exp(-dot(door, door) * 0.62) * (0.5 + 0.5 * max(0.0, dot(n, normalize(door))));
	vec3 own = shine.xyz - here;
	light += vec3(1.5, 1.15, 0.70) * shine.w * exp(-dot(own, own) * 2.6);
	vec3 seen = normalize((to_room * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - here);
	float gloss = pow(max(0.0, dot(n, normalize(seen + to))), 42.0);
	vec3 col = c * light + vec3(0.30, 0.22, 0.13) * gloss * exp(-d * d * 0.10);
	col *= smoothstep(3.0, 1.4, here.z);
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
