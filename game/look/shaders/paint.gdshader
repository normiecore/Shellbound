shader_type spatial;
// Gouache on solid things: three soft steps of light, broken up by brush marks.
// VARIANT HERE
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

global uniform vec3 g_light;
global uniform vec3 g_shade;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform vec4 g_whale;
global uniform vec2 g_fog;
global uniform vec4 g_tone;  // Shadow depth, colour strength in light, dark edges, colour strength in shade.
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float bend = 0.0;  // Whale body motion.
uniform float brush_scale = 0.16;
instance uniform float flash = 0.0;  // Brightens a thing for a moment when it is touched.
instance uniform float ghost = 0.0;  // 1 shows a thing you are about to place, -1 one that does not fit.

varying vec3 object_pos;
#ifdef JOINED
varying vec2 marks;
#endif
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base;
varying vec2 extra;
varying float away;
#ifdef CLEAR
uniform vec3 eye;
uniform vec4 person;  // Where the player is, and 1 when they are ashore.
#endif
#ifdef LAND
uniform sampler2D tree_shade : filter_linear_mipmap;  // Red is under the leaves, green is around the trunk.
uniform vec2 slant;  // How far along the ground a shadow falls for each metre of height.
uniform float shade_half;
#endif

void vertex() {
	object_pos = VERTEX;
	extra = UV2;
#ifdef JOINED
	marks = UV;
#endif
#ifdef CLEAR
	// A tree or house between the camera and the player sinks out of the way. It is always solid or gone, never see-through.
	vec3 foot = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	vec3 ray = person.xyz - eye;
	float along = dot(foot.xz - eye.xz, ray.xz) / max(dot(ray.xz, ray.xz), 0.01);
	vec3 over = eye + ray * along;
	float hides = person.w * smoothstep(3.6, 2.4, distance(foot.xz, over.xz)) * smoothstep(0.98, 0.90, along) * smoothstep(12.0, 9.0, over.y) * step(-0.3, along);
	VERTEX = mix(VERTEX, vec3(UV.x, 0.0, UV.y), hides);
#endif
	if (bend > 0.0) {
		float k = VERTEX.z * 0.07;
		VERTEX.y += sin(TIME * 0.7 + k) * bend * (0.3 + k * k * 1.4) + UV2.x * sin(TIME * 0.7 - 0.9) * 3.0;
	} else {
		// Worked out in the world, so a thing sways the same whether it is drawn alone or joined to others.
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wind = vec3(sin(TIME * 1.3 + w.x * 0.9 + w.z * 1.1) + 0.5 * sin(TIME * 2.9 + w.x * 2.3 + w.z),
				0.25 * sin(TIME * 2.1 + w.z * 2.0), cos(TIME * 1.1 + w.z * 0.8 + w.x));
		VERTEX += UV2.x * wind * mat3(MODEL_MATRIX);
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
	base = COLOR.rgb;
	if (ghost > 0.5) base = mix(base, vec3(1.0, 0.97, 0.85), 0.45);
	if (ghost < -0.5) base = mix(base, vec3(0.85, 0.35, 0.3), 0.6);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

void light() {
#ifdef JOINED
	vec2 uv = marks * brush_scale;
#else
	vec2 uv = (object_pos.xz + object_pos.y * vec2(0.55, 0.83)) * brush_scale;
#endif
	float mark = texture(brush, uv).r;
	float over = bend > 0.0 || g_whale.w <= 0.0 ? 1.0 : 1.0 - whale(world_pos.xz) * 0.85;
	float up = world_normal.y * 0.5 + 0.5;
	float fill = max(-extra.y - 2.0, 0.0);  // Keeps faces readable in shade.
	vec3 paint = base * (0.90 + 0.20 * mark);
	float green = smoothstep(0.02, 0.16, paint.g - max(paint.r, paint.b) + 0.02);
	paint = mix(paint, paint * vec3(0.88, 0.95, 0.90), green);
	float open = ATTENUATION;
#ifdef LAND
	vec2 there = world_pos.xz + slant * 6.0;
	vec2 leaves = texture(tree_shade, (there + (mark - 0.5) * 1.6) / shade_half * 0.5 + 0.5).rg;
	float trunk = texture(tree_shade, world_pos.xz / shade_half * 0.5 + 0.5).g;
	open = 1.0 - max(smoothstep(0.25, 0.6, leaves.r) * 0.75, trunk * 0.8);
#endif
	float t = min(dot(NORMAL, LIGHT) * 0.55 + 0.5, mix(0.30, 1.0, open)) + (mark - 0.5) * 0.10;
	float lit = max(smoothstep(0.34, 0.62, t) * 0.70 + smoothstep(0.70, 0.90, t) * 0.30, fill);
	vec3 shade = g_shade * (0.62 + 0.55 * up) + vec3(0.10, 0.13, 0.03) * (1.0 - up);
	vec3 col = paint * mix(shade, g_light * 1.05, lit * over);
	float away_from_eye = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float rim = away_from_eye * away_from_eye;
	col += rim * rim * g_horizon * 0.16 * up * ATTENUATION;
	if (lamps[0].w > 0.0 && g_night > 0.0) {
		float glow = 0.0;
		for (int i = 0; i < 6; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d2 = dot(to, to);
			glow += lamps[i].w * exp(-d2 * 0.10) * (0.5 + 0.5 * max(dot(world_normal, to) * inversesqrt(d2), 0.0));
		}
		col += (paint * 0.85 + 0.03) * vec3(1.0, 0.66, 0.32) * min(glow, 1.4) * 1.25 * g_night;
	}
	float dark = smoothstep(0.1, 0.7, g_night);
	if (extra.y > 0.0) col = mix(col, vec3(1.0, 0.80, 0.42), extra.y * dark);
	if (extra.y < 0.0 && extra.y > -1.5) col = mix(col, vec3(0.42, 0.86, 0.96), -extra.y * dark);
	col *= 1.0 - g_tone.z * smoothstep(0.55, 0.95, away_from_eye) * (1.0 - 0.6 * fill);
	col = pow(max(col, 0.0), vec3(g_tone.x)) * 1.06;
	col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, mix(g_tone.w, g_tone.y, lit));
	col = mix(col, vec3(1.0, 0.97, 0.88), flash * 0.6);
	if (world_pos.y < 0.0) col = mix(col, mix(g_sea, g_deep, clamp(-world_pos.y * 0.3, 0.0, 1.0)), clamp(-world_pos.y * 0.6, 0.0, 1.0) * 0.85);
	col *= 1.0 - 0.45 * g_night * smoothstep(g_fog.x - 14.0, g_fog.x + 16.0, away);  // The far shore stays quiet at night.
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	// Lit colours are turned back to linear, because the renderer encodes them for the screen itself. The sea and
	// sky are unlit and are not encoded. Leaving this out makes land and crab look washed out.
	col = clamp(col, 0.0, 1.0);
	DIFFUSE_LIGHT = mix(col / 12.92, pow((col + 0.055) / 1.055, vec3(2.4)), step(0.04045, col));
}
