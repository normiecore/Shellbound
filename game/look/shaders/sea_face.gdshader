shader_type spatial;
// The front of the sea in the shell, which stands up by itself: a line of light round its edge, rings where it is touched,
// and at night sparks that wake round a finger.
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform vec4 rings[6];  // x, y, seconds since, strength.
uniform vec3 finger = vec3(0.0);  // x, y and how much of one there is.
uniform float day = 1.0;
uniform float sparks = 0.0;
varying vec3 here;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() { here = VERTEX; }

void fragment() {
	vec2 p = here.xy;
	float rim = COLOR.r;
	float wave = 0.5 + 0.5 * sin(p.y * 2.1 + TIME * 0.5 + 1.4 * sin(p.x * 1.6 - TIME * 0.33));
	vec3 col = vec3(0.45, 0.95, 0.92) * mix(0.35, 1.0, day);
	float a = 0.05 * smoothstep(0.0, 1.0, rim) + 0.55 * smoothstep(0.72, 0.93, rim + 0.05 * wave) * smoothstep(1.0, 0.97, rim);
	// One long, faint shine, as on a drop.
	float shine = smoothstep(0.10, 0.0, abs(p.x + 1.55 + 0.16 * sin(p.y * 0.8 + TIME * 0.2))) * smoothstep(2.6, 4.2, p.y) * smoothstep(7.0, 5.4, p.y);
	a += 0.13 * shine;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		float at = length(p - rings[i].xy) - rings[i].z * 1.5;
		float crest = exp(-at * at * 300.0) + 0.5 * exp(-(at + 0.16) * (at + 0.16) * 380.0);
		a += crest * 0.75 * rings[i].w * smoothstep(2.2, 0.4, rings[i].z);
	}
	if (sparks > 0.0) {
		for (int k = 0; k < 2; k++) {
			vec2 g = p * (3.6 + float(k) * 2.3) + vec2(0.13, -0.09) * TIME * (0.6 + 0.4 * float(k));
			vec2 cell = floor(g);
			vec2 off = vec2(rnd(cell), rnd(cell + 7.3)) * 0.7 + 0.15;
			float lit = 0.25 + 0.75 * sin(TIME * (0.6 + rnd(cell + 3.1)) + rnd(cell) * 6.3);
			float near = finger.z * smoothstep(1.5, 0.1, length(p - finger.xy));
			float dot_ = smoothstep(0.13, 0.02, length(g - cell - off));
			float s = dot_ * (max(lit, 0.0) * 0.45 + 1.4 * near) * sparks * mix(1.0, 0.30, day);
			a += s;
			col = mix(col, vec3(0.55, 1.10, 0.95), clamp(s, 0.0, 1.0));
		}
	}
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.95);
}
