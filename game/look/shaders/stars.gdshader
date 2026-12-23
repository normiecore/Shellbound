shader_type spatial;
// The stars one can join. Small solid stars, always at the back of the sky. Not lit by anything.
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://look/shaders/far_sky.gdshaderinc"
uniform float awake = 0.0;  // 1 while somebody lies looking up, 0 when it is only the sky over the home.
varying vec3 col_;

void vertex() {
	// Each stands at the origin of its own transform and is turned to face the eye. Custom: lit, joined, own number, size.
	vec3 dir = normalize(MODEL_MATRIX[3].xyz);
	float lit = INSTANCE_CUSTOM.x;
	float own = INSTANCE_CUSTOM.z;
	float breath = 1.0 + 0.07 * sin(TIME * (0.5 + 0.4 * own) + own * 40.0) * awake;
	float size = mix(INSTANCE_CUSTOM.y * (0.0022 + 0.16 * INSTANCE_CUSTOM.w), INSTANCE_CUSTOM.w * (breath + 0.10 * INSTANCE_CUSTOM.y + 0.75 * lit), awake);
	size *= night_() * off_moon(dir);
	float a = own * 6.28;
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), dir));
	vec3 at = dir + right * p.x + cross(dir, right) * p.y;
	VERTEX = mat3(VIEW_MATRIX) * at * 840.0;
	// Paler in the middle, like glaze run off the points.
	vec3 c = mix(COLOR.rgb, vec3(1.0, 0.99, 0.94), max(1.0 - UV.x, lit * 0.8));
	col_ = mix(sky_at(dir), c, mix(0.62, mix(0.86, 1.0, max(INSTANCE_CUSTOM.y, lit)), awake));
}

void fragment() {
	ALBEDO = shown(col_, OUTPUT_IS_SRGB);
}
