shader_type spatial;
// Threads between stars that have been joined. Each hangs between the two directions in the first columns of its own
// transform. Custom: how far it is plucked aside, how much of it is wiped away, from where along it, how warm it shines.
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://look/shaders/far_sky.gdshaderinc"
uniform float awake = 0.0;
varying float side_;
varying vec3 behind;
varying float warm;
varying float clear_;

void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	float t = VERTEX.x;
	vec3 dir = normalize(mix(a, b, t));
	vec3 out_ = normalize(cross(b - a, dir) + vec3(0.0, 0.00001, 0.0));
	float wiped = INSTANCE_CUSTOM.y;
	float width = mix(0.00085, 0.0021 + 0.0011 * INSTANCE_CUSTOM.w, awake) * night_();
	width *= mix(1.0, 0.72, sin(t * 3.14159));  // Drawn out thinner in the middle, as a thread of glaze is.
	if (wiped > 0.0) width *= smoothstep(wiped * 1.35 - 0.25, wiped * 1.35, abs(t - INSTANCE_CUSTOM.z));
	clear_ = off_moon(dir);
	width *= clear_;
	dir += out_ * (VERTEX.y * width + INSTANCE_CUSTOM.x * sin(t * 3.14159));
	VERTEX = mat3(VIEW_MATRIX) * dir * 850.0;
	side_ = sign(UV.y - 0.5);
	warm = INSTANCE_CUSTOM.w;
	behind = sky_at(dir);
}

void fragment() {
	vec3 c = mix(vec3(0.80, 0.78, 0.86), vec3(1.0, 0.86, 0.58), warm);
	c = mix(c, c * vec3(0.74, 0.70, 0.80), smoothstep(0.35, 0.75, abs(side_)));  // A darker rim.
	ALBEDO = shown(mix(behind, c, mix(0.50, 0.92, awake)), OUTPUT_IS_SRGB);
}
