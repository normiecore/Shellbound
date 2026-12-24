shader_type spatial;
// The warm spring beside the Green Pool: milky blue-green, darker towards the middle, with slow rings from under the pipe.
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;

uniform float warm = 0.25;
uniform float day = 1.0;
varying vec3 here;
varying float edge;

void vertex() {
	here = VERTEX;
	edge = COLOR.r;
}

void fragment() {
	vec2 from = here.xz - vec2(-0.12, -0.55);
	float far = length(from);
	float ring = smoothstep(0.80, 1.0, sin(far * 26.0 - TIME * 2.4)) * smoothstep(0.85, 0.15, far);
	float drift = 0.5 + 0.5 * sin(here.x * 9.0 + sin(here.z * 7.0 + TIME * 0.5) * 1.6 + TIME * 0.35);
	vec3 deep = mix(vec3(0.07, 0.34, 0.38), vec3(0.05, 0.42, 0.40), warm);
	vec3 pale = mix(vec3(0.36, 0.66, 0.68), vec3(0.62, 0.90, 0.78), warm);
	vec3 col = mix(deep, pale, 0.18 + 0.30 * edge * edge + 0.16 * drift);
	col = mix(col, vec3(0.93, 1.0, 0.95), 0.55 * ring + 0.75 * smoothstep(0.94, 0.985, edge + 0.012 * sin(TIME * 0.9 + here.x * 11.0)));
	col *= mix(vec3(0.34, 0.44, 0.62), vec3(1.0), day);
	if (!OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ALBEDO = col;
	ALPHA = 0.86;
}
