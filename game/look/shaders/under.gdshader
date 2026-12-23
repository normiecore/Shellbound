shader_type spatial;
// An animal in the water, seen through its surface. The water itself is solid colour, so this draws the animal over it, but at
// the depth where the line of sight meets the surface: whatever stands in front of that water still hides it.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform vec3 g_horizon;
global uniform float g_night;
global uniform vec2 g_fog;
uniform float level = 0.0;  // Height of the water in the world.
uniform float murk = 0.9;  // How fast it is lost to sight, for each metre down.
uniform vec3 water : source_color = vec3(0.0);  // The pool's own colour. Black takes the sea's.
varying float down;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 paint;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	down = level - w.y;
	float under = clamp(down * 4.0, 0.0, 1.0);
	w.xz += vec2(sin(TIME * 1.9 + w.z * 4.0 + w.x), cos(TIME * 1.6 + w.x * 4.5)) * 0.014 * under;  // Ripples bend the light.
	world_pos = w;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	paint = lin(clamp(COLOR.rgb, 0.0, 1.0)) * mix(0.55, 1.0, COLOR.a);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
	if (down > 0.0) {
		float top = level + 0.05 * exp(-down * 1.5);  // Higher parts stay in front of lower ones.
		float k = clamp((CAMERA_POSITION_WORLD.y - top) / max(CAMERA_POSITION_WORLD.y - w.y, 0.001), 0.0, 1.0);
		vec4 at = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(mix(CAMERA_POSITION_WORLD, w, k), 1.0));
		clip.z = at.z / at.w * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec3 v = CAMERA_POSITION_WORLD - world_pos;
	float away = length(v);
	vec3 n = normalize(world_normal);
	if (dot(n, v) < 0.0) n = -n;
	vec3 lit = lin(g_light) * mix(1.0, 0.30, g_night);
	vec3 col = paint * lit * (0.50 + 0.55 * max(dot(n, normalize(g_sun)), 0.0) + 0.12 * n.y);
	float under = smoothstep(-0.02, 0.05, down);
	// Threads of light wander over its back.
	vec2 p = world_pos.xz * 3.1;
	float net = sin(p.x + 1.3 * sin(p.y * 0.9 + TIME * 0.8)) * sin(p.y * 1.1 + 1.2 * sin(p.x * 0.8 - TIME * 0.7));
	col += paint * lit * under * smoothstep(0.55, 0.95, abs(net)) * 0.35 * max(n.y, 0.0) * (1.0 - g_night);
	vec3 sea = water.r + water.g + water.b > 0.0 ? water : mix(lin(g_sea), lin(g_deep), 0.35) * 0.8;
	sea *= mix(1.0, 0.8, g_night);
	col = mix(col, sea, under * (1.0 - exp(-(down + 0.18) * murk)));
	col += lit * pow(max(dot(n, normalize(normalize(g_sun) + normalize(v))), 0.0), 90.0) * 0.5 * (1.0 - under);
	col = clamp(col, 0.0, 1.0);
	col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.92);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
