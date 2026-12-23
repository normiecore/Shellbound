shader_type spatial;
// The same white glazed clay as the clouds of the sky (cloud.gdshader), for clouds near enough to stand on. The four
// colours are those of the hour, handed over from the sky.
render_mode unshaded, shadows_disabled;
global uniform vec3 g_horizon;
global uniform vec3 g_sun;
uniform vec3 lit;
uniform vec3 shade;
uniform vec3 hollow;
uniform vec3 edge;
uniform float haze = 0.0;  // How much of the horizon's colour the farthest take on.
uniform vec4 under;  // Where something stands on them, in the world, and how wide it is. It leaves them darker there.
varying vec3 n_;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_ = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(n_);
	vec3 e = normalize(at - CAMERA_POSITION_WORLD);
	vec3 aside = normalize(vec3(-e.z, 0.0, e.x) + 0.0001);
	float way = dot(normalize(g_sun), aside) + 0.28;
	vec3 key = normalize(vec3(0.0, 0.80, 0.0) + aside * 0.75 * way / sqrt(way * way + 0.12) - e * vec3(0.30, 0.0, 0.30));
	float nl = dot(n, key);
	float light = 0.65 * smoothstep(0.10, 0.62, nl) + 0.35 * smoothstep(0.50, 0.98, nl);
	vec3 col = mix(shade, lit, light);
	col = mix(col, hollow, smoothstep(0.15, -0.65, nl) * 0.75);
	col = mix(col, g_horizon, 0.20 * max(-n.y, 0.0));
	float k = 1.0 - max(dot(n, -e), 0.0);
	col = mix(col, edge, k * k * k * 0.5 * smoothstep(-0.1, 0.6, n.y));
	float q = max(dot(n, normalize(key - e)), 0.0);
	col = mix(col, edge, smoothstep(0.970, 0.988, q) * 0.45);
	if (under.w > 0.0) col = mix(col, hollow, 0.55 * smoothstep(under.w, under.w * 0.45, length((at - under.xyz) * vec3(1.0, 0.6, 1.0))));
	col = mix(col, g_horizon, haze * smoothstep(20.0, 190.0, length(at - CAMERA_POSITION_WORLD)));
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
