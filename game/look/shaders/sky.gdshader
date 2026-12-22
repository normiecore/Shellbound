shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_deep;
global uniform vec3 g_horizon;
global uniform vec3 g_cloud;
global uniform vec3 g_sun;
global uniform float g_night;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 e = normalize(dir);
	if (e.y < -0.09) {  // Seen through the water: the sea floor, a flat colour.
		vec3 floor_col = mix(g_deep, g_light * vec3(0.75, 0.7, 0.55), 0.12);
		if (!OUTPUT_IS_SRGB) floor_col = mix(pow((floor_col + 0.055) / 1.055, vec3(2.4)), floor_col / 12.92, lessThan(floor_col, vec3(0.04045)));
		ALBEDO = floor_col;
	} else {
	vec2 az = vec2(atan(e.x, e.z), e.y);
	// The brush repeats a whole number of times round the sky, and its slope ignores the jump behind the crab, so there is no seam.
	vec2 dx = dFdx(az);
	vec2 dy = dFdy(az);
	dx.x -= TAU * round(dx.x / TAU);
	dy.x -= TAU * round(dy.x / TAU);
	vec2 wide = vec2(3.0 / TAU, 1.1);
	vec2 fine = vec2(8.0 / TAU, 3.2);
	vec3 a = textureGrad(brush, az * wide + vec2(TIME * 0.0015, 0.0), dx * wide, dy * wide).rgb;
	vec3 b = textureGrad(brush, az * fine - vec2(TIME * 0.001, 0.0), dx * fine, dy * fine).rgb;
	vec3 col = mix(g_horizon, g_top, smoothstep(0.0, 0.62, e.y + (a.r - 0.5) * 0.10));
	float cloud = smoothstep(0.58, 0.72, a.b * 0.72 + b.b * 0.28 + (b.r - 0.5) * 0.12 - abs(e.y - 0.2) * 0.30);
	float under = smoothstep(0.5, 0.8, textureGrad(brush, az * wide + vec2(TIME * 0.0015, 0.035), dx * wide, dy * wide).b);
	col = mix(col, mix(g_cloud, mix(g_horizon, g_top, 0.45), under * 0.55), cloud * 0.85);
	float angle = acos(clamp(dot(e, normalize(g_sun)), -1.0, 1.0));
	col += g_light * exp(-angle * angle * 9.0) * 0.20;
	col = mix(col, mix(g_light, vec3(1.0), 0.55), smoothstep(0.075, 0.062, angle + (a.r - 0.5) * 0.008));
	vec2 s = vec2(az.x * 26.0, e.y * 30.0);
	vec2 id = floor(s);
	float r = hash(id);
	vec2 o = fract(s) - 0.5 - (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.7;
	float star = smoothstep(0.10 * r, 0.02 * r, length(o)) * step(0.72, r) * (0.6 + 0.4 * sin(TIME * 1.5 + r * 90.0));
	col = mix(col, vec3(1.0, 0.97, 0.86), star * smoothstep(0.45, 0.95, g_night) * smoothstep(0.03, 0.2, e.y));
	col = max(col, 0.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
	}
}
