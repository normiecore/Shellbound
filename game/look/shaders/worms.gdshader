shader_type spatial;
// Glow worms on a cave roof: small steady blue lights that come and go a little, day and night.
render_mode unshaded, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	VERTEX *= 0.55 + 0.45 * sin(TIME * mix(0.4, 0.9, own.y) + own.x * 40.0) * own.z + 0.35 * own.w;
}

void fragment() {
	vec3 col = vec3(0.46, 0.95, 0.98);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
