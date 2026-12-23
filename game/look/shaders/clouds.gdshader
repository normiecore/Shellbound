shader_type spatial;
// Porcelain clouds made of balls. Every corner of a ball is moved out to where all balls of its cloud melt together, so
// there are no seams however they drift. `balls` are places seen from the eye, with the radius in w.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "res://look/shaders/far_sky.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_shade;
global uniform vec3 g_cloud;
const int EACH = 22;
uniform vec4 balls[132];
uniform float melt = 3.0;  // How softly they run together, in metres.
varying vec3 n_;
varying vec3 dir_;
varying float tucked;  // How deep it lies between its balls.

void vertex() {
	int first = INSTANCE_ID / EACH * EACH;
	vec4 own = balls[INSTANCE_ID];
	vec3 p = own.xyz + VERTEX * own.w;
	vec3 grad = VERTEX;
	if (own.w > 0.01) {
		for (int step_ = 0; step_ < 4; step_++) {
			float sum = 0.0;
			vec3 g = vec3(0.0);
			for (int i = first; i < first + EACH; i++) {
				if (balls[i].w <= 0.01) continue;
				vec3 to = p - balls[i].xyz;
				float far_ = length(to);
				float e = exp(-(far_ - balls[i].w) / melt);
				sum += e;
				g += to / max(far_, 0.001) * e;
			}
			grad = normalize(g);
			p += grad * melt * log(max(sum, 0.0001)) * 0.9;
		}
	}
	n_ = grad;
	tucked = 0.0;
	for (int i = first; i < first + EACH; i++) {
		if (balls[i].w > 0.01) tucked += exp(-max(length(p - balls[i].xyz) - balls[i].w, 0.0) / (balls[i].w * 0.35));
	}
	tucked = smoothstep(1.4, 4.2, tucked);
	dir_ = normalize(p);
	VERTEX = mat3(VIEW_MATRIX) * p;
}

void fragment() {
	vec3 n = normalize(n_);
	vec3 v = -normalize(dir_);
	vec3 sun = normalize(g_sun + vec3(0.0, 0.55, 0.0));
	// Light comes down on it from above and from the side of the sun, and a little back up from the sea.
	float lit = smoothstep(-0.62, 0.72, n.y * 0.62 + dot(n, sun) * 0.34 + dot(n, v) * 0.26);
	lit *= 1.0 - 0.42 * tucked * (1.0 - lit * 0.6);
	vec3 pale = mix(g_cloud, g_light, 0.55) * 1.04;
	vec3 shade = mix(mix(g_shade, g_top, 0.45), g_cloud, 0.32);
	vec3 col = mix(shade, pale, lit);
	float k = 1.0 - max(dot(n, v), 0.0);
	col = mix(col, g_shade * 0.9, 0.42 * smoothstep(0.62, 0.98, k));  // The dark edge everything here has.
	float shine = max(dot(n, normalize(sun + v)), 0.0);
	col += g_light * (smoothstep(0.985, 0.994, shine) * 0.22);
	ALBEDO = shown(clamp(col, 0.0, 1.0), OUTPUT_IS_SRGB);
}
