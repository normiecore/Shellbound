shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_top;
global uniform vec3 g_cloud;
global uniform vec3 g_deep;
global uniform vec3 g_sun;
global uniform float g_night;
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.
global uniform vec4 g_whale;
global uniform vec2 g_fog;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : repeat_disable, filter_linear;  // Sea floor height, from -4 m to +1 m.
uniform float world_half = 190.0;
uniform vec4 feet[6];  // x, z, seconds since it last touched, in the water.
uniform vec2 crab;
uniform vec3 glow_at;  // Where the river glows blue: x, z and strength.
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float whale(vec2 p) {
	vec2 q = p - g_whale.xy;
	float a = g_whale.z;
	q = vec2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y);
	float body = length(q / vec2(4.6, 15.0)) - 1.0;
	float fin = length(vec2(abs(q.x) - 7.5, q.y - 5.0 + abs(q.x) * 0.55) / vec2(6.0, 1.7)) - 1.0;
	float tail = length(vec2(abs(q.x) - 3.0, q.y + 17.0 + abs(q.x) * 0.35) / vec2(4.0, 1.5)) - 1.0;
	return smoothstep(0.35, -0.15, min(body, min(fin, tail))) * g_whale.w;
}

vec2 swell(vec2 p) {
	const vec4 D[3] = vec4[3](vec4(0.92, 0.39, 9.0, 0.15), vec4(0.54, 0.84, 5.5, 0.10), vec4(0.98, -0.20, 3.4, 0.055));
	vec2 o = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float k = 6.283 / D[i].z;
		o += D[i].w * k * cos(dot(p, D[i].xy) * k + TIME * sqrt(k * 9.8) * 0.35 + 1.6 * sin(p.x * 0.09 + p.y * 0.13 + float(i) * 2.0)) * D[i].xy;
	}
	return o;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 v = CAMERA_POSITION_WORLD - world_pos;
	float away = length(v);
	v /= away;
	vec2 map = p / (2.0 * world_half) + 0.5;
	float inside = step(abs(map.x - 0.5), 0.5) * step(abs(map.y - 0.5), 0.5);
	float h = mix(-4.0, texture(depth_map, map).r * 5.0 - 4.0, inside);
	vec4 a = texture(brush, p * 0.055 + vec2(TIME * 0.006, TIME * 0.004));
	vec4 b = texture(brush, p * 0.17 + vec2(-TIME * 0.011, TIME * 0.008));
	float near = exp(-away / 62.0);
	vec2 t = (a.rg - 0.502) * 0.30 + (b.rg - 0.502) * 0.12;
	vec2 g = swell(p) * 1.1 * near + t * (0.10 + 0.90 * near * near);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));

	float shade = g_whale.w > 0.0 ? whale(p) * 0.7 : 0.0;
	vec2 from_crab = p - crab;
	shade = max(shade, smoothstep(10.0, 5.5, length(from_crab + g_sun.xz / max(g_sun.y, 0.35) * 6.0)) * 0.7 * (1.0 - 0.5 * g_night));
	float rings = 0.0;
	if (dot(from_crab, from_crab) < 676.0) {
		for (int i = 0; i < 6; i++) {
			vec4 f = feet[i];
			float d = length(p - f.xy) + (b.b - 0.5) * 0.10;
			rings = max(rings, smoothstep(0.13, 0.06, abs(d - 1.0 - f.z * 1.9)) * clamp(1.0 - f.z * 0.45, 0.0, 1.0) * f.w);
			rings = max(rings, smoothstep(0.13, 0.08, abs(d - 0.95)) * f.w);
		}
	}
	float wander = sin(p.x * 0.110 + p.y * 0.050) + sin(p.y * 0.170 - p.x * 0.060 + 1.7) * 0.8 + sin(p.x * 0.230 + p.y * 0.290 + 4.0) * 0.35;
	float stripe = 0.5 + 0.5 * sin((p.x * 0.75 + p.y * 0.5) * 0.72 + wander * 2.0 + TIME * 0.06);
	vec3 col = mix(lin(g_deep), lin(g_sea), smoothstep(-3.6, -0.3, h + (a.b - 0.5) * 0.6));
	col = mix(col, lin(g_cloud), smoothstep(0.935, 0.985, stripe + (b.b - 0.5) * 0.03) * exp(-away / 150.0));
	vec3 sun = normalize(g_sun);
	col *= (0.62 + 0.55 * max(dot(n, sun), 0.0)) * mix(vec3(1.0), vec3(0.42, 0.42, 0.55), shade);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y) + 0.01;
	vec3 sky = mix(lin(g_horizon), lin(g_top), smoothstep(0.0, 0.7, r.y));
	vec3 k = vec3(crab.x, 6.0, crab.y) - world_pos;  // A soft dark stand-in for the crab's reflection.
	sky = mix(sky, lin(g_deep) * 0.7 + vec3(0.03, 0.008, 0.006), smoothstep(1.05, 0.72, length(k - r * max(dot(k, r), 0.0)) / 8.0) * 0.9);
	col = mix(col, sky, 0.045 + 0.95 * (0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0)));
	col += lin(g_light) * pow(max(dot(n, normalize(sun + v)), 0.0), 420.0) * mix(0.5, 3.0, smoothstep(0.25, 0.7, sun.y)) * (1.0 - shade);
	for (int i = 0; i < 4 && g_night > 0.0; i++) {
		if (lamps[i].w <= 0.0) break;
		vec3 to = lamps[i].xyz - world_pos;
		float d = dot(to, to);
		if (d > 250.0) continue;
		col += vec3(1.0, 0.45, 0.14) * lamps[i].w * g_night * exp(-d * 0.02) * (0.03 + 2.5 * pow(max(dot(n, normalize(normalize(to) + v)), 0.0), 90.0));
	}
	float d_glow = distance(p, glow_at.xy);
	col += vec3(0.02, 0.34, 0.52) * glow_at.z * g_night * exp(-d_glow * d_glow * 0.004) * (0.12 + smoothstep(0.52, 0.72, b.b));
	col = clamp(col * 1.05, 0.0, 1.0);
	col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	float lap = sin(TIME * 0.6 + a.b * 7.0);
	float foam = smoothstep(0.14, 0.05, abs(h + 0.20 + 0.10 * lap)) + smoothstep(-0.07, 0.0, h) + 0.6 * smoothstep(0.05, 0.02, abs(h + 0.75 + 0.14 * lap));
	col = mix(col, mix(vec3(0.95, 0.97, 0.94), g_light * 0.55, g_night), clamp(max(foam * smoothstep(190.0, 60.0, away), rings), 0.0, 1.0) * 0.92);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y * 1.3)) * 0.92);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
