// For what hangs at the back of the night sky: the colour of the sky there, and where the moon stands.
global uniform vec3 g_top;
global uniform vec3 g_horizon;
global uniform vec3 g_sun;
global uniform float g_night;

float night_() {
	return smoothstep(0.62, 0.95, g_night);
}

float off_moon(vec3 dir) {  // Things close to the moon give way to it.
	return smoothstep(0.10, 0.15, acos(clamp(dot(dir, normalize(g_sun)), -1.0, 1.0)));
}

vec3 sky_at(vec3 dir) {  // The same as in sky.gdshader.
	return mix(g_horizon, g_top, smoothstep(0.0, 0.7, dir.y));
}

vec3 shown(vec3 col, bool srgb) {
	col = max(col, 0.0);
	return srgb ? col : mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
}
