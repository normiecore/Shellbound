shader_type spatial;
// A still pool with the moon in it, for the listening shell. The moon breaks into bands where rings go through it.
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float t = 0.0;
uniform float since = 9.0;  // Since something touched it.
uniform float lit = 0.0;  // How far the stars are out.
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float r = length(p - vec2(0.0, 0.7));
	float ring = sin(r * 9.0 - since * 9.0) * exp(-since * 0.9) * smoothstep(since * 2.0 + 0.6, since * 2.0, r);
	vec2 q = p - vec2(0.0, 0.7);
	q.x += 0.10 * ring + 0.05 * sin(p.y * 11.0 + t * 1.7) * smoothstep(-0.6, 0.8, q.y);
	vec3 col = mix(vec3(0.10, 0.27, 0.42), vec3(0.06, 0.15, 0.30), lit);
	col = mix(col, vec3(0.30, 0.55, 0.66), step(0.62, ring) * 0.8);
	float gap = step(0.30 + 0.5 * smoothstep(0.0, 1.0, q.y), 0.5 + 0.5 * sin(p.y * 13.0 + t * 0.8));
	float moon = step(length(q * vec2(1.0, 0.80)), 0.85) * mix(1.0, gap, step(0.05, q.y));
	col = mix(col, vec3(1.0, 0.92, 0.70), moon);
	col = mix(col, vec3(0.93, 0.84, 0.72), smoothstep(3.22, 3.26, length(p)));  // Its rim.
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
