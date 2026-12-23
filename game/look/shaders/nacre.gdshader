shader_type spatial;
// The inside of a shell, lit from within itself: glazed stripes that run along it, crossed by ribs, with a sheen of
// mother of pearl. Only its inner side is drawn, so one can look into any part of it from anywhere.
render_mode unshaded, shadows_disabled, cull_back;
uniform float ribs = 0.0;  // How many to one of UV.y.
uniform float stripes = 12.0;  // How many round it.
uniform float twist = 0.0;  // How far the stripes wind as they go along.
uniform vec4 glow;  // Where light comes from, in the world, and how far it reaches.
uniform vec3 glow_color = vec3(1.0, 0.80, 0.52);
uniform float dim = 0.0;  // 1 when it is night outside: easier on the eyes.
uniform float stars = 0.0;  // Points of light on the walls, for one of the rooms.
varying vec3 at;
varying vec3 n_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_ = mat3(MODEL_MATRIX) * NORMAL;
}

float edge(float x, float where) {
	float w = max(fwidth(x), 0.0001);
	return smoothstep(where - w, where + w, x);
}

void fragment() {
	vec3 n = normalize(n_);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	vec3 col = COLOR.rgb;
	float s = (UV.x + UV.y * twist) * stripes;
	float far = smoothstep(0.35, 0.9, fwidth(s));
	float k = abs(fract(s) - 0.5) * 2.0;
	col = mix(col, mix(col, vec3(1.0, 0.96, 0.90), 0.34), mix(edge(k, 0.52), 0.5, far));
	if (ribs > 0.0) {
		float r = UV.y * ribs;
		float w = fwidth(r);
		float f = fract(r);
		float seen = 1.0 - smoothstep(0.25, 0.8, w);
		col *= 1.0 - 0.30 * seen * (1.0 - smoothstep(0.10 - w, 0.10 + w, f));  // The groove before a rib.
		col = mix(col, vec3(1.0, 0.95, 0.86), 0.45 * seen * smoothstep(0.10 - w, 0.10 + w, f) * (1.0 - smoothstep(0.20 - w, 0.20 + w, f)));  // Its lit edge.
	}
	float facing = max(dot(n, v), 0.0);
	vec3 pearl = 0.5 + 0.5 * cos(6.2832 * (facing * 1.1 + 0.25 * sin(UV.x * 6.2832) + vec3(0.05, 0.38, 0.62)));
	col *= mix(0.70, 1.04, smoothstep(-0.8, 0.7, n.y));
	col += (pearl - 0.42) * 0.10 * (0.4 + 0.6 * k);
	float d = length(at - glow.xyz) / max(glow.w, 0.01);
	float near = exp(-d * d) * (0.45 + 0.55 * max(dot(n, normalize(glow.xyz - at)), 0.0));
	col = col * mix(1.0, 0.62, dim) + glow_color * (0.25 + 0.75 * COLOR.rgb) * near * 0.55;
	if (stars > 0.0) {
		vec2 g = vec2(UV.x * 64.0, UV.y * 30.0);
		vec2 c = floor(g);
		float l = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
		vec2 o = fract(g) - 0.5 - 0.3 * (vec2(fract(l * 57.0), fract(l * 91.0)) - 0.5);
		float big = 0.08 + 0.13 * fract(l * 13.0);
		col = mix(col * mix(vec3(1.0), vec3(0.26, 0.30, 0.52), stars), vec3(1.0, 0.95, 0.78), step(0.72, l) * step(length(o), big * stars) * step(UV.y, 0.56) * step(0.10, UV.y));
	}
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
