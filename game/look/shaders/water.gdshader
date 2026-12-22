shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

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

void fragment() {
	vec2 p = world_pos.xz;
	float away = distance(CAMERA_POSITION_WORLD, world_pos);
	float beyond = max(away - g_fog.x, 0.0) + 10.0;
	vec2 map = p / (2.0 * world_half) + 0.5;
	float inside = step(abs(map.x - 0.5), 0.5) * step(abs(map.y - 0.5), 0.5);
	float h = mix(-4.0, texture(depth_map, map).r * 5.0 - 4.0, inside);
	vec3 a = texture(brush, p * 0.021 + vec2(TIME * 0.006, TIME * 0.003)).rgb;
	vec3 b = texture(brush, p * vec2(0.05, 0.052) - vec2(TIME * 0.008, -TIME * 0.005)).rgb;
	float far = clamp(beyond / 170.0, 0.0, 1.0);
	float shallow = smoothstep(-3.4, -0.1, h + (a.b - 0.5) * 0.9);

	float shade = g_whale.w > 0.0 ? whale(p) * 0.7 : 0.0;
	vec2 from_crab = p - crab;
	shade = max(shade, smoothstep(10.0, 5.5, length(from_crab + g_sun.xz / max(g_sun.y, 0.35) * 6.0)) * 0.5 * (1.0 - 0.5 * g_night));
	float rings = 0.0;
	if (length(from_crab) < 26.0) {
		for (int i = 0; i < 6; i++) {
			vec4 f = feet[i];
			float d = length(p - f.xy);
			float n = (b.r - 0.5) * 0.45;
			rings = max(rings, smoothstep(0.22, 0.06, abs(d + n - 1.0 - f.z * 1.9)) * clamp(1.0 - f.z * 0.45, 0.0, 1.0) * f.w);
			rings = max(rings, smoothstep(1.15, 0.8, d + n) * 0.8 * f.w);
		}
	}
	float lap = sin(TIME * 0.6 + a.b * 7.0);
	float foam = smoothstep(0.10, 0.03, abs(h + 0.16 + 0.10 * lap + (b.r - 0.5) * 0.12)) + smoothstep(-0.07, 0.0, h)
			+ 0.55 * smoothstep(0.07, 0.02, abs(h + 0.62 + 0.14 * lap + (b.r - 0.5) * 0.22));

	vec3 view = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 bounce = reflect(-view, vec3(0.0, 1.0, 0.0));
	float glint = max(dot(normalize(bounce * vec3(1.0, 0.55, 1.0)), normalize(g_sun * vec3(1.0, 0.55, 1.0))), 0.0);
	vec3 col = mix(g_deep, g_sea, clamp(shallow + 0.30 * smoothstep(0.35, 0.75, a.b), 0.0, 1.0));
	col = mix(col, g_top, 0.18 + 0.20 * (1.0 - view.y));
	col *= 0.95 + 0.10 * b.r;
	col = mix(col, g_sea, smoothstep(0.60, 0.70, b.b) * 0.28);
	col = mix(col, g_cloud, smoothstep(0.76, 0.82, texture(brush, p * vec2(0.020, 0.075) + TIME * 0.005).g) * 0.03 * (1.0 - far));
	col = mix(col, g_light * 1.05, step(0.74, texture(brush, p * vec2(0.10, 0.22) - TIME * 0.012).r * 0.62 + pow(glint, 26.0) * 0.38) * mix(0.13, 0.10, g_night));
	col = mix(col, g_horizon, pow(far, 0.9) * 0.70);
	col *= 1.0 - shade * 0.62;
	for (int i = 0; i < 8; i++) {
		if (lamps[i].w <= 0.0) break;
		float d = distance(p, lamps[i].xz);
		col += vec3(1.0, 0.62, 0.28) * lamps[i].w * g_night * exp(-d * d * 0.03) * (0.10 + 0.4 * smoothstep(0.5, 0.75, b.g));
	}
	float d_glow = distance(p, glow_at.xy);
	col += vec3(0.16, 0.62, 0.75) * glow_at.z * g_night * exp(-d_glow * d_glow * 0.004) * (0.12 + smoothstep(0.52, 0.72, b.g + 0.12 * lap));

	float alpha = mix(mix(0.66, 0.95, smoothstep(12.0, 36.0, length(from_crab))), 0.45, smoothstep(-2.0, 0.0, h));
	float white = clamp(max(foam * (1.0 - far), rings), 0.0, 1.0) * 0.92;
	col = mix(col, mix(vec3(1.0, 0.99, 0.95), g_light * 0.8 + 0.1, 0.35 + 0.5 * g_night), white);
	alpha = max(max(alpha, white), smoothstep(10.0, 40.0, beyond));
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x - 20.0, 0.0) * g_fog.y)) * 0.92);
	col = max(col, 0.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
	ALPHA = alpha;
}
