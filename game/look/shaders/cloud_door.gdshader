shader_type spatial;
// Going through a cloud: round puffs close over the whole picture and open again. `shut` is 0 for nothing there and 1
// for nothing but cloud. Drawn straight onto the picture, in front of everything but the buttons.
render_mode unshaded, shadows_disabled, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
#include "res://look/shaders/far_sky.gdshaderinc"
uniform vec3 lit;  // The colours of the clouds at this hour, from the sky.
uniform vec3 shade;
uniform vec3 edge;
uniform float shut = 0.0;
uniform float rise = 0.0;  // How far they have gone by, in heights of the picture.

vec2 luck(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 p = vec2(SCREEN_UV.x * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -SCREEN_UV.y + rise) * 6.2;
	float best = -1.0;
	vec3 n = vec3(0.0, 0.0, 1.0);
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 cell = floor(p) + vec2(float(x), float(y));
			vec2 l = luck(cell);
			float r = (0.75 + 0.75 * l.x) * smoothstep(l.y * 0.35, 0.65 + l.y * 0.35, shut) * 1.02;
			vec2 off = p - cell - 0.2 - 0.6 * l.yx;
			float d = length(off);
			if (d < r) {
				float high = sqrt(r * r - d * d) + l.x * 0.6;
				if (high > best) {
					best = high;
					n = vec3(off / r, sqrt(1.0 - d * d / (r * r)));
				}
			}
		}
	}
	if (best < 0.0) discard;
	float light = smoothstep(-0.55, 0.75, n.y * 0.75 + n.x * 0.25 + 0.15);
	vec3 col = mix(shade, lit, mix(light, 0.8, smoothstep(0.75, 1.0, shut) * 0.75));
	col = mix(col, edge, smoothstep(0.970, 0.988, dot(n, normalize(vec3(0.35, 0.65, 0.7)))) * 0.4);
	ALBEDO = shown(clamp(col, 0.0, 1.0), OUTPUT_IS_SRGB);
}
