shader_type spatial;
// Banks of mist: clouds that have come down to lie on the water and in the hollows of the hills. Each is a heap of
// solid white lumps with crisp edges, like the clouds above. A lump is one round flat shape turned to the camera and
// lit as a ball, so that it is perfectly round for very little. They swell up out of the water and sink back into it.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_shade;
global uniform vec3 g_cloud;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform float g_night;
uniform float amount = 0.0;
varying vec2 disc;
varying vec3 across;
varying vec3 above;
varying vec3 ahead;
varying float high;  // Metres above the foot of its bank.

void vertex() {
	vec4 own = CUSTOM0;  // The middle of the lump, and when it comes.
	float k = smoothstep(own.w, own.w + 0.45, amount);
	float t = TIME * 0.05 + UV2.x * 30.0;
	vec3 middle = own.xyz;
	middle.xz += normalize(vec2(own.z, -own.x)) * sin(t) * 4.0;  // The bank goes to and fro along the coast, over minutes.
	middle.y = UV2.y + (middle.y - UV2.y) * k;
	vec2 size = UV * k * (1.0 + 0.05 * sin(t * 4.0 + own.x));
	ahead = normalize(CAMERA_POSITION_WORLD - middle);
	across = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	above = cross(ahead, across);
	size.y = length(vec2(size.y * (1.0 - ahead.y * ahead.y), size.x * ahead.y));  // A flat lump looks rounder from above.
	disc = VERTEX.xy;
	vec3 p = middle + across * disc.x * size.x + above * disc.y * size.y + ahead * VERTEX.z * size.y * 0.6;
	high = p.y - UV2.y;
	VERTEX = k > 0.0 ? p : vec3(0.0, -60.0, 0.0);
}

void fragment() {
	vec3 n = across * disc.x + above * disc.y + ahead * sqrt(max(1.0 - dot(disc, disc), 0.0));
	vec2 from = g_sun.xz / max(length(g_sun.xz), 0.001);
	vec3 key = normalize(vec3(from.x * 0.55, 1.0, from.y * 0.55) + ahead * 0.25);
	float d = dot(n, key);
	float peak = max(g_light.r, max(g_light.g, g_light.b));
	vec3 lit = mix(mix(g_cloud, g_light, 0.35), vec3(peak), mix(0.55, 0.06, g_night));
	vec3 body = mix(mix(g_cloud, g_shade, 0.34), g_horizon, 0.12);
	vec3 dark = mix(mix(g_cloud, g_shade, 0.62), g_deep, 0.18);
	vec3 col = mix(dark, body, smoothstep(-0.30, 0.45, d));
	col = mix(col, lit, 0.55 * smoothstep(0.35, 0.80, d) + 0.45 * smoothstep(0.70, 0.98, d));
	col = mix(mix(dark, g_deep, 0.18), col, 0.45 + 0.55 * smoothstep(0.0, 1.3, high));  // Darker where it lies on the water.
	if (!OUTPUT_IS_SRGB) col = lin(clamp(col, 0.0, 1.0));
	ALBEDO = col;
}
