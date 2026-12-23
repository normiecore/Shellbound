shader_type spatial;
// The water in the teacup. Clear enough to look down into, with drawn rings, small glints and a line where it meets the
// wall. What it mirrors is chosen by the scene in it: the sky, the moon, sparks that wake where it is stirred, or waves.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_horizon;
global uniform vec3 g_top;
global uniform vec3 g_cloud;
global uniform float g_night;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float wide = 0.19;  // How far the wall is from the middle.
uniform vec4 rings[6];  // x, z, seconds since it was touched there, strength.
uniform vec4 stirs[12];  // x, z, seconds, strength: where the finger has been.
uniform vec3 tint = vec3(0.16, 0.50, 0.55);
uniform float cover = 0.20;  // How much of what is below it hides.
uniform float sky = 0.0;
uniform float moon = 0.0;
uniform float broken = 0.0;  // How far the mirrored picture has come apart.
uniform float sparks = 0.0;
uniform float storm = 0.0;
uniform vec3 lamp = vec3(0.0);  // x, z and strength of a small light on it.
uniform vec3 shadow = vec3(0.0);  // x, z and size of what stands in it.
varying vec3 here;
varying vec3 world_pos;
varying mat3 turn;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float swell(vec2 p) {  // The same sum is in play/pastimes/cup_scenes.gd, so that a ship can ride on it.
	return (sin(p.x * 34.0 + now * 3.1) * 0.55 + sin(p.y * 27.0 - now * 2.3 + p.x * 12.0) * 0.45 + sin((p.x + p.y) * 58.0 + now * 4.4) * 0.18) * smoothstep(wide, wide * 0.72, length(p));
}

void vertex() {
	here = VERTEX;
	VERTEX.y += swell(VERTEX.xz) * storm * 0.019;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	turn = mat3(MODEL_MATRIX);
}

void fragment() {
	vec2 p = here.xz;
	float r = length(p);
	vec3 lit = lin(g_light) * mix(1.0, 0.42, g_night) + lin(g_horizon) * 0.25;
	vec2 g = vec2(sin(p.y * 42.0 + now * 0.9 + sin(p.x * 23.0)) , sin(p.x * 37.0 - now * 0.7 + sin(p.y * 29.0 + 1.0))) * 0.035;
	float line = 0.0;
	float shade = 0.0;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w <= 0.0) continue;
		vec2 to = p - rings[i].xy;
		float d = length(to);
		float reach = 0.012 + rings[i].z * 0.115;
		float fade = rings[i].w * exp(-rings[i].z * 1.5) * smoothstep(0.0, 0.08, rings[i].z);
		for (int k = 0; k < 2; k++) {
			float off = d - reach + float(k) * 0.022;
			line = max(line, smoothstep(0.0042, 0.0022, abs(off)) * step(0.004, reach - float(k) * 0.022) * fade * (1.0 - 0.45 * float(k)));
			shade = max(shade, smoothstep(0.0075, 0.004, abs(off - 0.0065)) * fade * 0.5);
			g += to / max(d, 0.004) * exp(-off * off * 9000.0) * fade * 0.5;
		}
	}
	if (storm > 0.0) {
		float e = 0.003;
		g += vec2(swell(p + vec2(e, 0.0)) - swell(p - vec2(e, 0.0)), swell(p + vec2(0.0, e)) - swell(p - vec2(0.0, e))) / (2.0 * e) * 0.019 * storm;
	}
	vec3 n = normalize(turn * vec3(-g.x, 1.0, -g.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
	float k = 1.0 - max(dot(n, v), 0.0);
	vec3 col = lin(tint) * lit;
	float a = cover;
	vec3 above = mix(lin(g_horizon), lin(g_top), 0.55) * mix(1.0, 0.75, g_night);
	if (sky > 0.0) {  // It is only sea, with the whole sky lying in it.
		vec2 q = p + g * 0.05 * (1.0 + broken * 3.0);
		vec3 s = mix(lin(g_horizon), lin(g_top) * 0.9, smoothstep(-0.16, 0.15, -q.y));
		s = mix(s, s * vec3(0.55, 0.78, 1.05), 0.45 * (1.0 - g_night));
		vec4 c = texture(brush, q * 1.7 + vec2(now * 0.006, 0.31));
		vec4 c2 = texture(brush, q * 5.0 + vec2(now * 0.009, 0.0));
		float puff = c.a + (c2.b - 0.5) * 0.34;
		s = mix(s, lin(g_cloud) * 0.86, smoothstep(0.50, 0.53, puff));
		s = mix(s, lin(g_cloud) * 1.10, smoothstep(0.58, 0.61, puff));
		col = mix(col, s * mix(1.0, 0.8, g_night), sky);
		a = mix(a, 0.93, sky);
	}
	if (moon > 0.0) {
		vec2 q = p + g * 0.10 * broken;
		q.x += broken * 0.055 * sin(p.y * 95.0 + now * 5.0) * smoothstep(0.0, 0.03, abs(p.y + 0.02));
		vec3 s = mix(vec3(0.010, 0.022, 0.075), vec3(0.035, 0.070, 0.185), smoothstep(0.2, -0.2, p.y));
		vec2 cell = floor(q * 44.0);
		vec2 in_ = fract(q * 44.0) - 0.5 - (vec2(rnd(cell), rnd(cell + 9.0)) - 0.5) * 0.6;
		float size = 0.10 + 0.12 * rnd(cell + 4.0);
		s = mix(s, vec3(0.80, 0.86, 1.0) * (0.5 + 0.5 * sin(now * (0.6 + rnd(cell)) + 9.0 * rnd(cell + 2.0))), smoothstep(size, size * 0.6, length(in_)) * step(0.80, rnd(cell + 7.0)) * (1.0 - 0.7 * broken));
		vec2 m = q - vec2(-0.012, -0.018);
		float d = length(m);
		float gap = broken * smoothstep(0.15, 0.55, sin(p.y * 170.0 + now * 7.0 + sin(p.x * 40.0) * 1.5));
		float disc = smoothstep(0.0735, 0.0715, d) * (1.0 - gap);
		s = mix(s, vec3(0.10, 0.15, 0.33), smoothstep(0.094, 0.090, d) * (1.0 - 0.8 * broken));
		vec3 face = vec3(1.0, 0.93, 0.70);
		for (int i = 0; i < 4; i++) {
			vec4 spot = vec4[4](vec4(-0.022, -0.016, 0.0165, 0.0), vec4(0.020, 0.020, 0.0125, 0.0), vec4(0.028, -0.026, 0.0085, 0.0), vec4(-0.014, 0.031, 0.0095, 0.0))[i];
			face = mix(face, vec3(0.80, 0.68, 0.45), smoothstep(spot.z, spot.z * 0.88, length(m - spot.xy)) * 0.75);
		}
		s = mix(s, face, disc);
		col = mix(col, s, moon);
		a = mix(a, 0.96, moon);
	}
	float glint = smoothstep(0.80, 0.86, texture(brush, p * 3.1 + g * 0.6 + vec2(now * 0.02, now * -0.013)).b + g.x * 1.6);
	float mirror = 0.10 + 0.85 * pow(k, 3.0);
	col = mix(col, above, mirror * (1.0 - moon));
	a = max(a, mirror * 0.7);
	if (storm > 0.0) {
		float h = swell(p);
		vec3 s = mix(vec3(0.012, 0.055, 0.095), vec3(0.055, 0.21, 0.25), smoothstep(-0.7, 0.8, h)) * (lit * 0.9 + 0.12);
		float crest = smoothstep(0.52, 0.60, h * 0.75 + texture(brush, p * 4.0 + vec2(now * 0.05, 0.0)).b * 0.42);
		s = mix(s, vec3(0.80, 0.90, 0.90) * (lit * 0.8 + 0.12), crest * smoothstep(0.25, 0.75, storm));
		float calm = 1.0 - smoothstep(0.0, 0.5, storm);
		col = mix(s, mix(vec3(0.03, 0.22, 0.27) * (lit + 0.1), above, 0.25), calm);
		a = 0.96;
	}
	if (sparks > 0.0) {
		float wake = 0.0;
		for (int i = 0; i < 12; i++) {
			if (stirs[i].w <= 0.0) continue;
			vec2 to = p - stirs[i].xy;
			wake = max(wake, exp(-dot(to, to) * mix(900.0, 330.0, min(stirs[i].z * 0.5, 1.0))) * exp(-stirs[i].z * 0.55) * stirs[i].w);
		}
		vec3 s = mix(vec3(0.004, 0.016, 0.045), vec3(0.0, 0.17, 0.30), wake * 0.85);
		for (int i = 0; i < 3; i++) {
			float fine = 52.0 + 27.0 * float(i);
			vec2 q = p + g * 0.04 + vec2(sin(now * 0.21 + float(i) * 2.0 + p.y * 11.0), cos(now * 0.17 + float(i) + p.x * 13.0)) * 0.006;
			vec2 cell = floor(q * fine);
			float one = rnd(cell + float(i) * 17.0);
			vec2 in_ = fract(q * fine) - 0.5 - (vec2(rnd(cell + 1.0), rnd(cell + 5.0)) - 0.5) * 0.55;
			float on = clamp(wake * 1.5 + step(0.90, one) * (0.35 + 0.35 * sin(now * (0.5 + one) + one * 90.0)), 0.0, 1.0) * step(0.38, one);
			float size = (0.07 + 0.20 * one * one) * (0.45 + 0.55 * on);
			s = mix(s, mix(vec3(0.02, 0.40, 0.62), vec3(0.45, 1.0, 0.95), on), smoothstep(size, size * 0.65, length(in_)) * smoothstep(0.05, 0.25, on));
		}
		col = mix(col, s, sparks);
		a = mix(a, 0.97, sparks);
	}
	if (shadow.z > 0.0) {
		float d = length((p - shadow.xy) * vec2(1.0, 1.35));
		col *= 1.0 - 0.45 * smoothstep(shadow.z, shadow.z * 0.75, d);
		a = max(a, 0.35 * smoothstep(shadow.z, shadow.z * 0.75, d));
	}
	if (lamp.z > 0.0) {  // Its light lies on the water in a few bright pieces.
		vec2 to = p - lamp.xy;
		float d = length(to * vec2(1.0, 0.75));
		float pieces = smoothstep(0.10, 0.34, sin(to.y * 210.0 + now * 2.0 + sin(to.x * 90.0 + now) * 1.2) - abs(to.x) * 20.0 - max(-to.y, 0.0) * 60.0) * smoothstep(0.13, 0.03, abs(to.y));
		vec3 warm = vec3(1.0, 0.42, 0.10) * lamp.z;
		col += warm * exp(-d * d * 260.0) * 0.45;
		col = mix(col, vec3(1.0, 0.72, 0.30), pieces * lamp.z * 0.9);
		a = max(a, max(exp(-d * d * 260.0) * 0.5, pieces) * lamp.z);
	}
	vec3 pale = mix(vec3(0.86, 0.96, 0.93), vec3(0.30, 0.48, 0.72), g_night) * (lit * 0.5 + 0.45);
	if (sparks > 0.0) pale = mix(pale, vec3(0.12, 0.75, 0.88), 0.7 * sparks);
	col = mix(col, col * 0.5, shade * 0.8);
	a = max(a, shade * 0.35);
	float edge = smoothstep(wide - 0.0075, wide - 0.0050, r + g.x * 0.03);
	float white = max(max(line, glint * 0.75 * (1.0 - moon) * (1.0 - sky * 0.6) * (1.0 - 0.6 * g_night) * (1.0 - storm)), edge * 0.62);
	col = mix(col, pale, white);
	a = max(a, white * 0.92);
	col = clamp(col, 0.0, 1.0);
	col = mix(12.92 * col, 1.055 * pow(max(col, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, col));
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
