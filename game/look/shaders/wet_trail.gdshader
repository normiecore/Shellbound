shader_type spatial;
// A thin sheet over the sand of Long Sand: dark where it is wet, with the footprints that only show there, and clear
// water with a frill of foam where the sea has only just run up. Dry sand is left as it is.
render_mode unshaded, blend_premul_alpha, shadows_disabled, depth_draw_never, skip_vertex_transform;

#include "res://look/shaders/glaze.gdshaderinc"
uniform sampler2D wet : repeat_disable, filter_linear;  // Red: when the water was last there. Green: how wet it stays.
uniform sampler2D prints : repeat_disable, filter_linear_mipmap;  // How deep each print is.
uniform vec4 rect = vec4(-4.5, -4.0, 9.0, 11.2);  // Corner and size of the sheet, in metres.
uniform vec4 pools[5];  // x, z, how wide, how full.
uniform vec2 front = vec2(0.0);  // The head of the water that is running now.
uniform float runs = 0.0;
uniform float now = 100.0;
uniform float light = 1.0;
uniform float still_ = 0.0;
varying vec2 at;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX.xz;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX *= 1.0 - 0.05 / max(length(VERTEX), 0.5);  // A little nearer the eye, so that no ripple of the ground pokes through.
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float t = TIME * (1.0 - still_);
	float ragged = soft(at * 3.1) * 0.65 + soft(at * 9.0) * 0.35 - 0.5;
	vec2 uv = (at - rect.xy) / rect.zw;
	vec2 w = texture(wet, uv + ragged * 0.022).rg;
	float age = max(now - w.r, 0.0);
	float damp = max(smoothstep(27.0, 15.0, age + ragged * 6.0), smoothstep(0.25, 0.62, w.g + ragged * 0.35));
	// The prints, and the little ridge the foot pushed up round them.
	vec2 step_ = vec2(0.020) / rect.zw;
	float deep = texture(prints, uv).r;
	float lit_side = texture(prints, uv + step_ * vec2(-1.0, -1.0)).r - texture(prints, uv + step_).r;
	float a = damp * 0.52;
	vec3 c = vec3(0.115, 0.066, 0.036) * damp * 0.52;
	float dent = damp * deep;
	c = mix(c, vec3(0.075, 0.036, 0.015), dent * 0.85);
	a = mix(a, 0.86, dent * 0.90);
	c += vec3(0.42, 0.31, 0.18) * max(lit_side, 0.0) * damp * 0.80;
	// A little of the sea stays in each, so that they are lighter than the wet sand and nobody takes them for a shadow.
	float holds = damp * smoothstep(0.62, 0.90, deep);
	c = mix(c, vec3(0.50, 0.74, 0.74), holds * 0.78);
	a = mix(a, 1.0, holds * 0.78);
	// Water that has only just come.
	float film = smoothstep(2.6, 0.2, age + ragged * 1.4) * step(0.001, w.r);
	float edge = smoothstep(0.02, 0.20, film) * smoothstep(0.75, 0.25, film);
	float bubbles = smoothstep(0.42, 0.62, soft(at * 17.0 + vec2(t * 0.9, -t * 0.7)) * 0.6 + soft(at * 31.0 - t) * 0.4);
	float shine = pow(soft(at * vec2(5.0, 8.0) + vec2(t * 0.7, t * 0.4)), 5.0);
	vec3 sea = mix(vec3(0.16, 0.46, 0.42), vec3(0.62, 0.86, 0.80), shine);
	c = mix(c, sea * 0.72, film * 0.62);
	a = mix(a, 0.72, film * 0.62);
	float foam = edge * (0.45 + 0.55 * bubbles);
	float d = length(at - front) + ragged * 0.30;
	foam = max(foam, runs * smoothstep(0.62, 0.50, d) * smoothstep(0.30, 0.46, d) * (0.6 + 0.4 * bubbles));
	// The hollows that have been filled stay full.
	for (int i = 0; i < 5; i++) {
		vec4 p = pools[i];
		if (p.w <= 0.0) continue;
		float r = length((at - p.xy) * vec2(1.0, 1.25)) / (p.z * p.w) + ragged * 0.22;
		float in_ = smoothstep(1.0, 0.90, r);
		float ring = 0.5 + 0.5 * sin(r * 16.0 - t * 2.2);
		vec3 q = mix(vec3(0.13, 0.42, 0.44), vec3(0.42, 0.72, 0.72), smoothstep(0.2, 1.0, r));
		q += 0.10 * pow(ring, 6.0) + 0.75 * pow(shine, 1.4);
		c = mix(c, q, in_ * 0.86);
		a = mix(a, 1.0, in_ * 0.86);
		foam = max(foam * (1.0 - in_), 0.55 * smoothstep(1.06, 0.98, r) * smoothstep(0.86, 0.96, r));
	}
	c = mix(c, vec3(0.97, 0.96, 0.90), foam * 0.92);
	a = mix(a, 1.0, foam * 0.92);
	vec2 rim = min(uv, 1.0 - uv);
	float fade = smoothstep(0.0, 0.03, min(rim.x, rim.y));
	c = c * light * fade;
	if (!OUTPUT_IS_SRGB) c = lin(c);
	ALBEDO = c;
	ALPHA = clamp(a * fade, 0.0, 1.0);
	PREMUL_ALPHA_FACTOR = 1.0;
}
