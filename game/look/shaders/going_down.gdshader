shader_type spatial;
// Water going round and down a hole in its middle. UV is where it is in metres, from the middle.
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float spin = 0.0;  // How far it has turned.
uniform float pull = 0.0;  // How strongly it goes down: 0 is still water.
uniform float wide = 2.0;
uniform float deep = 0.42;  // How far it hangs in at the hole, for its width.
uniform float dim = 0.0;
varying vec2 p;

void vertex() {
	p = UV;
	float r = length(p) / wide;
	VERTEX.y -= pull * wide * deep * exp(-r * r * 9.0);
}

void fragment() {
	float r = length(p) / wide;
	float a = atan(p.y, p.x);
	vec3 col = mix(vec3(0.07, 0.30, 0.38), vec3(0.24, 0.66, 0.66), smoothstep(0.05, 1.0, r));
	float arms = sin(a * 3.0 + (5.5 / (r + 0.22)) * pull + spin);
	float fine = sin(a * 5.0 + (8.0 / (r + 0.25)) * pull + spin * 1.35 + 1.0);
	float w = fwidth(arms) + 0.001;
	float w2 = fwidth(fine) + 0.001;
	col = mix(col, vec3(0.40, 0.82, 0.80), pull * smoothstep(0.30 - w, 0.30 + w, arms) * 0.75);
	col = mix(col, vec3(0.93, 1.0, 0.98), pull * smoothstep(0.90 - w2, 0.90 + w2, fine) * step(0.13, r));
	float still = sin(p.x * 7.0 / wide + 1.3 * sin(p.y * 6.0 / wide + spin * 0.4)) * sin(p.y * 8.0 / wide + spin * 0.3);
	col = mix(col, vec3(0.62, 0.92, 0.90), smoothstep(0.5, 0.0, pull) * step(0.90, still) * 0.7);
	col = mix(col, vec3(0.03, 0.12, 0.18), pull * (1.0 - smoothstep(0.05, 0.085, r)));
	col *= mix(1.0, 0.64, dim);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
