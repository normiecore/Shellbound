shader_type spatial;
// The glow worms of the quiet chamber. Where each one hangs is kept in a picture: the first row is any old how, and every
// row after it is something they can draw. They walk from one row to another. Drawn a second time upside down, in the pool.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform sampler2D places : filter_nearest;  // Where, and how bright.
uniform int from_row = 0;
uniform int to_row = 0;
uniform float walked = 1.0;  // 0 to 1.
uniform float glow = 1.0;
uniform vec4 rings[6];
uniform float mirrored = 0.0;
uniform float level = -0.12;  // Of the water.
varying float bright;
varying vec3 tint;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec4 a = texelFetch(places, ivec2(INSTANCE_ID, from_row), 0);
	vec4 b = texelFetch(places, ivec2(INSTANCE_ID, to_row), 0);
	float t = smoothstep(0.0, 1.0, clamp(walked * 1.55 - own.x * 0.55, 0.0, 1.0));
	vec3 p = mix(a.xyz, b.xyz, t);
	p += vec3(sin(own.y * 40.0), cos(own.x * 50.0), 0.6) * 0.38 * sin(t * 3.14159);
	p.xy += 0.012 * vec2(sin(TIME * 0.8 + own.x * 30.0), cos(TIME * 0.7 + own.y * 30.0));
	bright = mix(a.w, b.w, t) * (0.74 + 0.26 * sin(TIME * mix(0.5, 1.3, own.y) + own.x * 40.0)) * glow;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		float at = length(p.xz - rings[i].xy) + max(p.y, 0.0) * 0.55 - rings[i].z;
		float hit = rings[i].w * exp(-at * at * (at > 0.0 ? 7.0 : 0.8));
		bright += 1.3 * hit;
		if (mirrored > 0.5) p.x += 0.16 * hit * sin(p.y * 7.0 - TIME * 5.0);
	}
	if (mirrored > 0.5) {
		p.y = 2.0 * level - p.y;
		p.x += 0.035 * sin(p.y * 3.0 + TIME * 0.9);
		bright *= 0.75;
	}
	tint = mix(vec3(0.10, 0.62, 0.70), vec3(0.42, 0.92, 0.66), own.z * own.z);
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0);
	v.xy += VERTEX.xy * mix(0.17, 0.27, own.w) * (0.75 + 0.25 * min(bright, 1.6));
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.30, 0.10, d);
	float halo = pow(max(1.0 - d, 0.0), 2.6);
	vec3 col = (tint * halo * 0.62 + mix(tint, vec3(1.0), 0.62) * core) * min(bright, 2.2);
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 1.7));
	ALBEDO = col;
}
