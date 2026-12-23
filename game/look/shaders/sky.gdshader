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
	vec3 col = mix(g_horizon, g_top, smoothstep(0.0, 0.7, e.y));
	float angle = acos(clamp(dot(e, normalize(g_sun)), -1.0, 1.0));
	col += g_light * exp(-angle * angle * 9.0) * 0.20;
	col = mix(col, mix(g_light, vec3(1.0), 0.55), smoothstep(0.075, 0.062, angle));
	vec2 s = vec2(az.x * floor(26.0 * cos(floor(asin(e.y) * 30.0) / 30.0)), asin(e.y) * 30.0);  // Fewer to a row higher up, or they would be drawn out overhead.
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
