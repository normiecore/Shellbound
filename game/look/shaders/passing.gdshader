shader_type spatial;
// Small solid things that go by: drops, glints, paper lanterns, embers, fireflies. Painted in flat clear colours, darker
// by night except where they shine. Alpha of a colour is how much it shines. INSTANCE_CUSTOM: how long its reflection is,
// where in its sway it is, how brightly it shines now.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform float g_night;
global uniform vec2 g_fog;
uniform float faces = 0.0;  // 1 turns each one to the eye.
uniform float haze = 1.0;
varying vec4 paint_;
varying float away;

void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	paint_ = COLOR;
	if (own.z > 0.0) paint_.rgb *= mix(1.0, own.z, COLOR.a);
	if (UV2.y > 0.5) {  // A reflection: bars of light lying on the water towards whoever looks.
		VERTEX.z *= own.x;
		VERTEX.x += sin(TIME * 1.7 + own.y * 40.0 + VERTEX.z * 1.3) * 0.13 * UV2.x;
		VERTEX.x *= 0.85 + 0.25 * sin(TIME * 2.3 + own.y * 17.0 + UV2.x * 9.0);
	}
	if (faces > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
				INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz), MODEL_MATRIX[3]);
	}
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 col = paint_.rgb * mix(mix(vec3(1.0), g_light, 0.6) * mix(1.0, 0.62, g_night), vec3(1.0), paint_.a);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.9 * haze * (1.0 - 0.6 * paint_.a));
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
