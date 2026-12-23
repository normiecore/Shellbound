shader_type spatial;
// The rock of the quiet chamber under the Sounding Caves. No sun ever comes in, so it keeps its own light: the pool from
// below, the worms from above, a little daylight down the steps, and every ring that runs out over the water.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform vec4 rings[6];  // Where each began (x, z), how wide it is by now, and how strong.
uniform vec3 door = vec3(-3.0, 1.2, 1.9);
uniform float glow = 1.0;  // How bright the worms are.
uniform float soft_edge = 0.0;  // 1 where the wall ends in the air and has to go off into the dark.
uniform float mirrored = 0.0;  // 1 for the copy seen in the water.
varying vec3 here;
varying vec3 out_;

void vertex() {
	here = VERTEX;
	out_ = NORMAL;
}

void fragment() {
	vec3 n = normalize(out_);
	vec3 c = lin(clamp(COLOR.rgb, 0.0, 1.0));
	vec2 from = here.xz - vec2(0.0, -1.0);
	float off = length(from);
	float wave = sin(here.x * 2.3 + TIME * 0.5 + 1.7 * sin(here.y * 1.9 - TIME * 0.31)) * sin(here.z * 2.1 - TIME * 0.4 + here.y * 1.3);
	vec3 light = vec3(0.030, 0.070, 0.105);
	light += vec3(0.02, 0.42, 0.44) * (0.75 + 0.45 * wave) * exp(-max(here.y, 0.0) * 0.42) * exp(-max(off - 2.6, 0.0) * 0.55) * (0.65 - 0.35 * n.y);
	light += vec3(0.05, 0.19, 0.24) * glow * smoothstep(1.5, 6.5, here.y);
	light += vec3(0.05, 0.13, 0.16) * glow * max(n.y, 0.0) * smoothstep(6.5, 2.0, off);
	vec3 to = door - here;
	float d2 = dot(to, to);
	light += vec3(1.25, 0.80, 0.46) * exp(-d2 * 0.42) * (0.45 + 0.55 * max(dot(n, to * inversesqrt(d2 + 0.01)), 0.0));
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		float at = length(here.xz - rings[i].xy) + max(here.y, 0.0) * 0.55 - rings[i].z;
		light += vec3(0.16, 0.95, 0.90) * rings[i].w * exp(-at * at * (at > 0.0 ? 7.0 : 1.3));
	}
	vec3 col = c * light;
	col *= smoothstep(8.6, 2.2, here.z);  // The near side goes off into the dark.
	col *= mix(1.0, 0.62, mirrored);
	col += vec3(0.0015, 0.0045, 0.0075);
	col *= mix(1.0, smoothstep(0.02, 0.62, abs(dot(normalize(NORMAL), normalize(VIEW)))), soft_edge * smoothstep(3.0, 6.0, here.y));
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
}
