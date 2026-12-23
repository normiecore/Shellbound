shader_type spatial;
// A big glassy bubble: a flat disc that always faces the eye, painted as a ball. A thick glazed rim that runs through
// rose, gold and sea green, the sky and the sea bent round inside it, one large highlight and a small one opposite.
// INSTANCE_CUSTOM: where in its wobble it is, how much it wobbles, how far the rim's colours have turned.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_top;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
varying vec2 disc;
varying float turn;

void vertex() {
	disc = UV;
	turn = INSTANCE_CUSTOM.z;
	float a = atan(UV.y, UV.x);
	float w = INSTANCE_CUSTOM.y, p = INSTANCE_CUSTOM.x * 6.283;
	float r = 1.0 + w * (0.055 * sin(a * 2.0 + p + TIME * 2.1) + 0.030 * sin(a * 3.0 - p - TIME * 2.9));
	VERTEX.xy *= r;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(disc);
	vec2 q = disc;
	// Inside, the world is seen bent: the horizon curves through it.
	float level = q.y + 0.16 + 0.22 * q.x * q.x;
	vec3 sky = mix(mix(g_horizon, g_light, 0.35), g_top, smoothstep(0.0, 0.95, level));
	vec3 sea = mix(g_sea, g_deep, smoothstep(0.0, 0.8, -level));
	vec3 col = mix(sea, sky, smoothstep(-0.015, 0.015, level));
	float side = atan(q.y, q.x) + turn;
	vec3 sheen = 0.62 + 0.30 * cos(side * 1.0 + vec3(0.0, 2.1, 4.2)) ;
	sheen = mix(sheen, sheen * g_light, 0.4);
	float band = smoothstep(0.66, 0.80, r);
	col = mix(col, sheen, 0.80 * band);
	float edge = smoothstep(0.915, 0.945, r);
	vec3 dark = mix(g_deep, vec3(0.10, 0.16, 0.34), 0.5);
	col = mix(col, dark, edge * 0.88);
	// Two highlights, hard at the edge like those on a glazed pot.
	vec2 h = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * (q - vec2(-0.40, 0.46));
	float big = smoothstep(1.06, 0.94, length(h / vec2(0.235, 0.115)));
	float small = smoothstep(1.10, 0.90, length((q - vec2(0.46, -0.50)) / vec2(0.085, 0.065)));
	float shine = max(big, small);
	col = mix(col, mix(vec3(1.0, 0.995, 0.97), g_light, 0.35 * g_night), shine);
	float body = mix(0.42, 0.94, band);
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
	ALPHA = max(max(body, edge), shine);
}
