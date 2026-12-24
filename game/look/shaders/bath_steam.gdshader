shader_type spatial;
// Steam, and the slant of light it hangs in. Vertex colour: red 1 for the light, green how thick, blue its luck.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;

uniform float amount = 0.3;
uniform float day = 1.0;
uniform float beam = 1.0;
varying vec3 how;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	how = COLOR.rgb;
}

void fragment() {
	vec3 tint = mix(vec3(0.12, 0.17, 0.30), vec3(0.95, 0.95, 0.70), day);
	float a;
	if (how.r > 0.5) {
		float side = abs(dot(normalize(NORMAL), normalize(VIEW)));
		a = 0.12 * beam * smoothstep(0.05, 0.85, side) * smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.85, UV.y);
		a *= 0.75 + 0.5 * soft(vec2(UV.x * 26.0 + TIME * 0.05, UV.y * 1.5));
	} else {
		vec2 p = UV * vec2(2.6, 3.4) + vec2(how.b * 17.0 + 0.3 * sin(TIME * 0.21 + how.b * 9.0), TIME * 0.16);
		float n = soft(p) * 0.6 + soft(p * 2.3 + 4.0) * 0.4;
		float round_ = smoothstep(1.0, 0.25, length((UV - 0.5) * 2.0));
		a = smoothstep(0.40, 0.85, n) * round_ * how.g * amount;
		tint = mix(vec3(0.34, 0.30, 0.30), vec3(0.80, 0.86, 0.78), day);
	}
	ALBEDO = tint;
	ALPHA = a;
}
