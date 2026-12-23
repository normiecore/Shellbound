shader_type spatial;
// Flames over a fire that somebody sits by. They flicker, stand taller after a twig, and burn blue and green when there
// is sea salt in the wood. UV: height up the flame and where in its flicker it is. UV2.y is 1 for those that only show when it is tall.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform float tall = 0.0;
uniform float salt = 0.0;
uniform float lively = 1.0;
varying float up;
varying float kind;

void vertex() {
	up = UV.x;
	kind = UV.y;
	float p = UV.y * 40.0;
	float beat = 0.5 + 0.5 * sin(TIME * (3.1 + kind * 2.0) + p) * (0.6 + 0.4 * sin(TIME * 1.3 + p * 1.7));
	float high = mix(0.80, 1.18, beat * lively + 0.5 * (1.0 - lively)) * (1.0 + 0.22 * tall);
	high *= mix(1.0, tall, UV2.y);
	float wide = mix(1.0 + 0.12 * tall, smoothstep(0.0, 0.35, tall), UV2.y);
	vec3 foot = vec3(CUSTOM0.x, 0.05, CUSTOM0.y);
	VERTEX = foot + (VERTEX - foot) * vec3(wide, high, wide);
	float lean = up * up * lively;
	VERTEX.x += lean * 0.055 * sin(TIME * 2.7 + p);
	VERTEX.z += lean * 0.055 * cos(TIME * 2.2 + p * 1.3);
}

void fragment() {
	vec3 warm = mix(vec3(1.0, 0.95, 0.66), vec3(1.0, 0.72, 0.24), smoothstep(0.10, 0.45, up));
	warm = mix(warm, vec3(0.94, 0.40, 0.14), smoothstep(0.45, 0.85, up));
	vec3 sea = mix(vec3(0.84, 1.0, 0.86), vec3(0.24, 0.84, 0.66), smoothstep(0.08, 0.42, up));
	sea = mix(sea, mix(vec3(0.16, 0.46, 0.95), vec3(0.42, 0.36, 0.92), step(0.5, fract(kind * 7.0))), smoothstep(0.42, 0.80, up));
	// The colour climbs from the coals up, flame by flame.
	vec3 col = mix(warm, sea, smoothstep(0.0, 0.35, salt * 1.6 - kind * 0.6 - up * 0.25));
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
