shader_type spatial;
// Banks of mist: clouds that have come down to lie on the water and between the hills. Solid, with a crisp upper edge.
// They come up out of the water one after another and go back into it, and are never thin.
render_mode unshaded, shadows_disabled, world_vertex_coords;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_horizon;
global uniform vec3 g_shade;
global uniform vec3 g_cloud;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform float g_night;
uniform float amount = 0.0;
varying vec3 facing;
varying vec3 to_eye;
varying float up_;  // How far up the bank, 0 to 1.

void vertex() {
	vec4 own = CUSTOM0;  // Its middle, across and along; the height it lies at; and when it comes.
	float k = smoothstep(own.w, own.w + 0.45, amount);
	float t = TIME * 0.05 + own.w * 30.0;
	vec2 slide = normalize(vec2(own.y, -own.x)) * sin(t) * 5.0;  // To and fro along the coast, over minutes.
	vec3 p = VERTEX;
	up_ = UV.x;
	p.xz = own.xy + (p.xz - own.xy) * mix(0.55, 1.0, k) + slide;
	p.y = own.z + (p.y - own.z) * k * (1.0 + 0.04 * sin(t * 3.0 + p.x * 0.05)) - 1.5 * (1.0 - k);
	if (k <= 0.0) p = vec3(0.0, -60.0, 0.0);
	VERTEX = p;
	facing = NORMAL;
	to_eye = CAMERA_POSITION_WORLD - p;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 v = normalize(to_eye);
	vec3 sun = normalize(vec3(g_sun.x, max(g_sun.y, 0.35), g_sun.z));
	float d = dot(n, sun);
	vec3 lit = mix(g_cloud, vec3(1.0, 0.985, 0.95) * max(g_light.r, max(g_light.g, g_light.b)), mix(0.45, 0.15, g_night));
	vec3 body = mix(mix(g_cloud, g_shade, 0.30), g_horizon, 0.15);
	vec3 dark = mix(mix(g_cloud, g_shade, 0.62), mix(g_deep, g_cloud, 0.45), g_night);
	vec3 col = mix(dark, body, smoothstep(0.05, 0.50, d));
	col = mix(col, lit, smoothstep(0.66, 0.84, d));
	float rim = 1.0 - max(dot(n, v), 0.0);
	col = mix(col, lit, smoothstep(0.55, 0.80, rim) * smoothstep(0.35, 0.6, up_));  // Light comes over the top edge.
	col = mix(mix(dark, g_deep, 0.25), col, smoothstep(0.0, 0.22, up_) * 0.75 + 0.25);
	if (!OUTPUT_IS_SRGB) col = lin(clamp(col, 0.0, 1.0));
	ALBEDO = col;
}
