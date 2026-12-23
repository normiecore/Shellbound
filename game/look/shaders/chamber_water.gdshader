shader_type spatial;
// The still pool in the quiet chamber. The chamber stands on its head under it, so what is drawn here is only the dark of
// the water, the rings, and whoever goes by underneath.
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;

#include "res://look/shaders/glaze.gdshaderinc"
uniform vec4 rings[6];
uniform vec4 ray = vec4(0.0);  // Somebody wide, going by: x, z, which way, and how plain to see.
uniform float flap = 0.0;
uniform float edge = 2.7;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

float blob(vec2 p, vec2 r) { return length(p / r) - 1.0; }

void fragment() {
	vec2 p = here.xz;
	float rim = COLOR.r;
	float lap = 0.5 + 0.5 * sin(p.x * 3.1 + TIME * 0.6 + sin(p.y * 2.3 - TIME * 0.35) * 1.6);
	vec3 col = mix(vec3(0.002, 0.020, 0.034), vec3(0.012, 0.165, 0.170), smoothstep(0.35, 1.0, rim + 0.10 * lap));
	float a = mix(0.42, 0.80, smoothstep(0.45, 1.0, rim));
	// A thread of light where the water touches the rock.
	float lip = smoothstep(0.930, 0.955, rim + 0.012 * lap) * smoothstep(1.0, 0.985, rim);
	col += vec3(0.10, 0.46, 0.44) * lip;
	if (ray.w > 0.0) {
		vec2 q = p - ray.xy;
		float s = sin(ray.z), c = cos(ray.z);
		q = vec2(c * q.x - s * q.y, s * q.x + c * q.y);  // It swims towards +y here.
		float wide = abs(q.x);
		float beat = 0.90 + 0.10 * sin(flap);
		float body = blob(q, vec2(0.34, 0.62));
		float sweep = q.y - 0.16 + 0.42 * wide * wide;
		float wing = max(wide - 1.12 * beat, abs(sweep) - 0.36 * (1.0 - wide / (1.18 * beat))) * 2.2;
		float tail = max(abs(q.x - 0.05 * sin(q.y * 4.0 + flap)) - 0.022, max(q.y + 0.4, -1.75 - q.y)) * 6.0;
		float horn = blob(vec2(wide - 0.17, q.y - 0.66), vec2(0.05, 0.17));
		float d = min(min(body, wing), min(tail, horn));
		float inside = smoothstep(0.10, -0.05, d);
		float line = exp(-abs(d) * 9.0);
		float spots = smoothstep(0.86, 0.98, sin(q.x * 17.0) * sin(q.y * 15.0 + 1.0)) * inside;
		col = mix(col, vec3(0.004, 0.060, 0.080), inside * ray.w * 0.8);
		col += (vec3(0.09, 0.80, 0.78) * line + vec3(0.45, 0.95, 0.80) * spots) * ray.w;
		a = max(a, max(inside * 0.85, line * 0.9) * ray.w);
	}
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		float at = length(p - rings[i].xy) - rings[i].z;
		float crest = exp(-at * at * 260.0) + 0.55 * exp(-(at + 0.20) * (at + 0.20) * 320.0) + 0.28 * exp(-(at + 0.40) * (at + 0.40) * 320.0);
		float wash = exp(-at * at * (at > 0.0 ? 40.0 : 3.0));
		col += (vec3(0.42, 1.00, 0.92) * crest + vec3(0.02, 0.26, 0.28) * wash) * rings[i].w;
		a = max(a, (crest * 0.95 + wash * 0.40) * min(rings[i].w * 1.6, 1.0));
	}
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
