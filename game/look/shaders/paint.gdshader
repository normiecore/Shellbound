shader_type spatial;
// Gouache on solid things: three soft steps of light, broken up by brush marks.
// CLEAR HERE
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

global uniform vec3 g_light;
global uniform vec3 g_shade;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform vec4 g_whale;
global uniform vec2 g_fog;
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float bend = 0.0;  // Whale body motion.
uniform float brush_scale = 0.16;
instance uniform float flash = 0.0;  // Brightens a thing for a moment when it is touched.
instance uniform float ghost = 0.0;  // 1 shows a thing you are about to place, -1 one that does not fit.

varying vec3 object_pos;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base;
varying vec3 marks;
varying vec2 extra;
varying float away;
#ifdef CLEAR
uniform vec3 eye;
uniform vec4 person;  // Where the player is, and 1 when they are ashore.
#endif

void vertex() {
	object_pos = VERTEX;
	extra = UV2;
	if (bend > 0.0) {
		float k = VERTEX.z * 0.07;
		VERTEX.y += sin(TIME * 0.7 + k) * bend * (0.3 + k * k * 1.4) + UV2.x * sin(TIME * 0.7 - 0.9) * 3.0;
	} else {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += UV2.x * vec3(sin(TIME * 1.3 + object_pos.x * 0.9 + object_pos.z * 1.1 + w.x) + 0.5 * sin(TIME * 2.9 + object_pos.x * 2.3 + w.z),
				0.25 * sin(TIME * 2.1 + object_pos.z * 2.0), cos(TIME * 1.1 + object_pos.z * 0.8 + object_pos.x + w.x));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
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
#ifdef CLEAR
	// Thin out whatever stands between the camera and the player, in a fine weave of holes.
	vec3 ray = person.xyz - eye;
	float along = dot(world_pos - eye, ray) / dot(ray, ray);
	float gap = distance(world_pos, eye + ray * along);
	float thin = person.w * smoothstep(3.6, 1.8, gap) * smoothstep(0.97, 0.90, along) * 0.93;
	float weave = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (!IN_SHADOW_PASS && weave < thin) discard;
#endif
	vec2 uv = object_pos.xz * brush_scale + object_pos.y * brush_scale * vec2(0.55, 0.83);
	marks = texture(brush, uv).rgb;
	marks.b = texture(brush, uv * 0.27).b;
	base = COLOR.rgb;
	if (ghost > 0.5) base = mix(base, vec3(1.0, 0.97, 0.85), 0.45);
	if (ghost < -0.5) base = mix(base, vec3(0.85, 0.35, 0.3), 0.6);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float over = bend > 0.0 ? 1.0 : 1.0 - whale(world_pos.xz) * 0.85;
	float up = world_normal.y * 0.5 + 0.5;
	vec3 paint = base * (0.88 + 0.24 * marks.r);
	paint = mix(paint, paint * vec3(1.08, 1.0, 0.88), marks.b);
	float t = min(facing, mix(0.32, 1.0, ATTENUATION)) + (marks.r - 0.5) * 0.16;
	float lit = smoothstep(0.44, 0.54, t) * 0.62 + smoothstep(0.72, 0.84, t) * 0.38;
	vec3 col = paint * mix(g_shade * (0.72 + 0.42 * up), g_light, lit * over);
	float glow = 0.0;
	for (int i = 0; i < 8; i++) {
		if (lamps[i].w <= 0.0) continue;
		vec3 to = lamps[i].xyz - world_pos;
		float d2 = dot(to, to);
		glow += lamps[i].w * exp(-d2 * 0.11) * (0.45 + 0.55 * max(dot(world_normal, normalize(to)), 0.0));
	}
	glow = min(glow, 1.4) * (0.75 + 0.5 * marks.r) * g_night;
	col += (paint * 0.75 + 0.10) * vec3(1.0, 0.66, 0.30) * glow;
	if (extra.y > 0.0) col = mix(col, vec3(1.0, 0.80, 0.42), extra.y * smoothstep(0.1, 0.7, g_night));
	if (extra.y < 0.0) col = mix(col, vec3(0.42, 0.86, 0.96), -extra.y * smoothstep(0.1, 0.7, g_night));
	col = pow(max(col, 0.0), vec3(1.42)) * 1.10;
	col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 1.12);
	col = mix(col, vec3(1.0, 0.97, 0.88), flash * 0.6);
	float under = clamp(-world_pos.y * 0.6, 0.0, 1.0);
	col = mix(col, mix(g_sea, g_deep, clamp(-world_pos.y * 0.3, 0.0, 1.0)), under * 0.85);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	col = max(col, 0.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	DIFFUSE_LIGHT = col;
}
