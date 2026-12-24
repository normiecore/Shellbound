shader_type spatial;
// Light that runs out over the pool from a shell that rings, and from further in when the cave says it again.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

uniform vec4 rings[4];  // Where each began, x and z, how far it has got, and how strong it is.
varying vec2 here;

void vertex() {
	here = VERTEX.xz;
}

void fragment() {
	float a = 0.0;
	for (int i = 0; i < 4; i++) {
		if (rings[i].w <= 0.0) continue;
		float d = distance(here, rings[i].xy);
		float r = rings[i].z;
		float off = d - r;
		a += rings[i].w * (exp(-off * off * 90.0) + 0.45 * exp(-(off + 0.32) * (off + 0.32) * 120.0) * step(0.32, r) + 0.22 * exp(-d * d * 5.0) * smoothstep(1.6, 0.0, r));
	}
	ALBEDO = vec3(1.0, 0.80, 0.46) * min(a, 1.2) * 1.15;
}
