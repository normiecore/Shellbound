shader_type spatial;
// The shadow of what hangs before the candle in the buried hut: the thing itself, every point of it sent on from the flame
// to the sheet behind.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform mat4 hung;  // Where it hangs, in the room.
uniform vec3 flame = vec3(0.0, 0.56, 0.42);
uniform float wall = -1.91;
uniform float shown = 1.0;
varying vec2 on;

void vertex() {
	vec3 p = (hung * vec4(VERTEX, 1.0)).xyz;
	float k = (wall - flame.z) / min(p.z - flame.z, -0.05);
	VERTEX = vec3(flame.xy + (p.xy - flame.xy) * k, wall);
	on = VERTEX.xy;
}

void fragment() {
	if (shown < 0.5) discard;
	float weave = 0.93 + 0.07 * sin(on.x * 420.0) * sin(on.y * 420.0);
	vec3 col = vec3(0.060, 0.031, 0.020) * weave * (0.8 + 0.5 * exp(-dot(on - vec2(0.0, 1.7), on - vec2(0.0, 1.7)) * 0.8));
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
