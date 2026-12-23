shader_type spatial;
// Banks of mist: clouds that have come down to lie on the water. Each is a few long flat lumps of solid white lying over
// one another, with crisp edges. They swell up out of the water and sink back into it, and are never thin.
render_mode unshaded, shadows_disabled, world_vertex_coords;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_shade;
global uniform vec3 g_cloud;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform float g_night;
uniform float amount = 0.0;
varying vec3 ball;  // Where on a round ball this would be, turned as it lies. Lit as one, a flat lump keeps a light and a dark side.
varying vec3 to_eye;

void vertex() {
	vec4 own = CUSTOM0;  // The middle of the lump, and when it comes.
	float k = smoothstep(own.w, own.w + 0.45, amount);
	float t = TIME * 0.05 + UV2.x * 30.0;
	vec3 along = normalize(vec3(own.z, 0.0, -own.x));
	vec3 out_ = vec3(-along.z, 0.0, along.x);
	vec3 middle = own.xyz + along * sin(t) * 4.0;  // The bank goes to and fro along the coast, over minutes.
	middle.y = UV2.y + (middle.y - UV2.y) * k;
	ball = along * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + out_ * VERTEX.z;
	vec3 size = vec3(UV.x, UV.y, UV.x * COLOR.r) * mix(0.5, 1.0, k) * (1.0 + 0.04 * sin(t * 4.0 + own.x));
	vec3 p = middle + along * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y * k, 0.0) + out_ * VERTEX.z * size.z;
	VERTEX = k > 0.0 ? p : vec3(0.0, -60.0, 0.0);
	to_eye = CAMERA_POSITION_WORLD - VERTEX;
}

void fragment() {
	vec3 n = normalize(ball);
	vec3 v = normalize(to_eye);
	vec2 from = g_sun.xz / max(length(g_sun.xz), 0.001);
	vec3 key = normalize(vec3(from.x * 0.75, 0.80, from.y * 0.75) + v * 0.2);
	float d = dot(n, key);
	float peak = max(g_light.r, max(g_light.g, g_light.b));
	vec3 lit = mix(mix(g_cloud, g_light, 0.35), vec3(peak), mix(0.55, 0.06, g_night));
	vec3 body = mix(mix(g_cloud, g_shade, 0.30), g_horizon, 0.15);
	vec3 dark = mix(mix(g_cloud, g_shade, 0.58), g_deep, 0.15);
	vec3 col = mix(dark, body, smoothstep(0.05, 0.75, d));
	col = mix(col, lit, 0.45 * smoothstep(0.55, 0.85, d) + 0.55 * smoothstep(0.84, 0.95, d));
	col = mix(dark, col, 0.35 + 0.65 * smoothstep(0.02, 0.40, n.y));  // Darker where it lies on the water.
	if (!OUTPUT_IS_SRGB) col = lin(clamp(col, 0.0, 1.0));
	ALBEDO = col;
}
