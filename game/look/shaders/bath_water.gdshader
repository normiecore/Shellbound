shader_type spatial;
// Warm water in the old bath house: nearly clear, with the hole in the roof lying in it, and rings where it is touched.
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform vec4 rings[6];  // Where each began (x, z), how wide it is by now, and how strong.
uniform float day = 1.0;
varying vec3 here;
varying vec3 eye;

void vertex() {
	here = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 p = here.xz;
	float rim = COLOR.r;
	vec2 slope = 0.022 * vec2(cos(p.x * 5.0 + TIME * 0.9 + sin(p.y * 3.0)), cos(p.y * 6.0 - TIME * 0.7 + sin(p.x * 4.0)));
	float crest = 0.0;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		vec2 off = p - rings[i].xy;
		float at = length(off) - rings[i].z;
		float w = exp(-at * at * 30.0) * rings[i].w;
		slope += normalize(off + 0.0001) * sin(at * 24.0) * w * 0.16;
		crest += exp(-at * at * 420.0) * rings[i].w + 0.5 * exp(-(at + 0.17) * (at + 0.17) * 420.0) * rings[i].w;
	}
	vec3 way = normalize(here - eye);
	vec3 up = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 r = reflect(way, up);
	vec2 roof = here.xz + r.xz * (8.6 / max(r.y, 0.05));
	float hole = smoothstep(1.35, 0.95, length(roof - vec2(0.0, -0.6)));
	float edge_on = pow(1.0 - max(dot(-way, up), 0.0), 3.0);
	vec3 sky = mix(vec3(0.16, 0.26, 0.48), vec3(1.0, 0.98, 0.82), day);
	vec3 col = mix(vec3(0.05, 0.12, 0.12), vec3(0.26, 0.42, 0.36), day);
	float a = 0.10 + 0.45 * edge_on;
	col = mix(col, sky, hole * 0.9);
	a = mix(a, 0.80, hole);
	float lip = smoothstep(0.955, 0.985, rim + 0.006 * sin(TIME + p.x * 9.0));
	col = mix(col, vec3(0.80, 0.95, 0.88) * mix(0.35, 1.0, day), max(lip * 0.7, min(crest, 1.0)));
	a = max(a, max(lip * 0.5, min(crest, 1.0) * 0.75));
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
