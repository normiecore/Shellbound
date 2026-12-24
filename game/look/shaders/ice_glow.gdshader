shader_type spatial;
// The light the ice keeps for the night: a second, faint coat over it, brightest low down and at the thin edges, that comes
// and goes as slowly as breathing.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

uniform float strength = 0.0;
uniform float clock = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z += 0.00004 * POSITION.w;  // Just in front of the ice itself. Near is 1 here.
}

void fragment() {
	float thin = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.6);
	float low = exp(-abs(at.y - 0.25) * 1.15);
	float veins = 0.5 + 0.5 * sin(at.x * 1.9 + sin(at.z * 1.4 + at.y * 0.8) * 2.2 + clock * 0.21);
	float breath = 0.86 + 0.14 * sin(clock * 0.5);
	vec3 col = mix(vec3(0.05, 0.34, 0.42), vec3(0.18, 0.62, 0.58), veins) * (0.30 + 0.75 * low + 0.65 * thin) * breath * strength * 0.62;
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
