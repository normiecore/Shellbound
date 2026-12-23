shader_type spatial;
// Clouds as white glazed clay: solid, with a lit side, a shaded side and a shine. One mesh holds them all, each no more
// than its outline: which way its surface faces comes from a picture of the sculpted cloud (tools/make_clouds.py).
// Each goes slowly round the middle of the sky, and those that wait for cloudy weather grow from nothing.
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform vec3 g_horizon;
global uniform vec3 g_sun;
global uniform float g_cover;
uniform vec3 lit;
uniform vec3 shade;
uniform vec3 hollow;
uniform vec3 edge;  // The shine and the lit rim.
uniform vec3 grey;  // What they all lean towards when it is overcast.
uniform float drift;  // How far the lowest have gone round, in radians.
uniform float opened;  // 1 when somebody lies looking up: those overhead make room.
uniform vec4 disc;  // Where the sun stands, and 1 morning and evening, when long thin clouds lie across it.
uniform sampler2D relief : filter_linear_mipmap;  // Slope in red and green, openness in blue.
varying vec3 dir;
varying vec3 right;
varying vec3 above;
varying vec3 ahead;

void vertex() {
	vec3 middle = CUSTOM1.xyz;
	float size = CUSTOM0.y > 0.0 ? smoothstep(CUSTOM0.y, CUSTOM0.y + 0.3, g_cover) : 1.0 + 0.15 * g_cover;
	mat3 turn;
	if (CUSTOM1.w > 0.5) {
		size = smoothstep(0.0, 0.8, disc.w);
		vec3 side = normalize(vec3(-disc.z, 0.0, disc.x));
		turn = mat3(side, cross(side, disc.xyz), disc.xyz);
	} else {
		float a = drift * CUSTOM0.x;
		turn = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	}
	size *= 1.0 - smoothstep(0.0, 1.0, opened) * smoothstep(0.08, 0.16, normalize(middle).y);
	VERTEX = turn * (middle + (VERTEX - middle) * size);
	dir = VERTEX;
	// The way the relief lies in the world.
	ahead = normalize(turn * middle);
	vec3 x = normalize(vec3(-ahead.z, 0.0, ahead.x));
	vec3 y = cross(x, ahead);
	float lean = CUSTOM0.w;
	right = (x * cos(lean) + y * sin(lean)) * CUSTOM0.z;
	above = y * cos(lean) - x * sin(lean);
}

void fragment() {
	vec3 e = normalize(dir);
	vec4 r = texture(relief, UV);
	vec2 s = (r.rg - 0.502) * 2.0;
	float face = sqrt(max(1.0 - dot(s, s), 0.0));
	vec3 n = normalize(right * s.x + above * s.y - ahead * face);
	vec3 sun = normalize(g_sun);
	// Lit from above and from the sun's side. Always a little from one side, so that each has a light and a dark half.
	vec3 aside = normalize(vec3(-e.z, 0.0, e.x) + 0.0001);
	float way = dot(sun, aside) + 0.28;
	vec3 key = normalize(vec3(0.0, 0.72 - 0.45 * e.y, 0.0) + aside * 0.85 * way / sqrt(way * way + 0.12) - e * (0.42 + 0.35 * e.y));
	float nl = dot(n, key);
	float light = (0.65 * smoothstep(0.22, 0.66, nl) + 0.35 * smoothstep(0.50, 0.98, nl)) * mix(0.30, 1.0, smoothstep(0.35, 0.80, r.b));
	float behind = smoothstep(0.80, 1.0, dot(e, sun));
	light *= 1.0 - 0.45 * behind;  // In front of the sun it is mostly its shaded side that shows.
	float pooled = smoothstep(0.85, 0.30, r.b);  // Glaze gathers darker in the hollows.
	vec3 col = mix(mix(shade, grey, g_cover * 0.65), mix(lit, grey, g_cover * 0.22), light);
	col = mix(col, mix(hollow, grey * 0.86, g_cover * 0.65), max(pooled * 0.8, smoothstep(0.1, -0.7, nl) * 0.7));
	col = mix(col, g_horizon, 0.14 * smoothstep(0.20, 0.0, e.y) + 0.28 * max(-n.y, 0.0));  // The horizon shines up from below.
	col = mix(col, g_horizon, 0.7 * smoothstep(0.035, 0.0, e.y));  // The farthest stand in the haze with their feet.
	float k = 1.0 - face;
	col = mix(col, edge, clamp(k * k * k * (0.35 + 0.9 * behind) * smoothstep(-0.4, 0.5, n.y + behind * 0.6), 0.0, 0.9));
	float q = max(dot(n, normalize(key - e)), 0.0);
	col = mix(col, edge, smoothstep(0.970, 0.988, q) * 0.45 * r.b);  // One crisp patch of shine on each lump.
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
