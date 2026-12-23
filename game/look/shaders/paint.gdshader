shader_type spatial;
// Glazed pottery on solid things: soft stored light, sun with shadows, a clear shiny coat and clay specks.
// VARIANT HERE
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform vec3 g_top;
global uniform vec3 g_sun;
global uniform vec3 g_shade;
global uniform vec3 g_horizon;
global uniform vec3 g_sea;
global uniform vec3 g_deep;
global uniform float g_night;
global uniform vec4 g_whale;
global uniform vec2 g_fog;
global uniform vec4 g_tone;  // Shadow depth, colour strength in light, dark edges, colour strength in shade.
uniform vec4 lamps[8];  // x, y, z and brightness of the nearest lamps.

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;  // Slope in red and green, fine height in blue, broad patches in alpha.
uniform sampler2D speck : repeat_enable, filter_linear_mipmap;
#define KEY (lin(g_light) * mix(1.12, 0.30, g_night))
#define sky_lo lin(g_horizon)
#define sky_hi lin(g_top)
#define sea_ lin(g_deep)
varying vec3 soft;  // Light from all round, times how open the point is to the sky.
varying float open_;
varying vec2 lamp_;  // Lamplight at this point, and which way it mostly comes from.
varying vec3 lamp_way;
varying vec3 albedo_;
uniform float bend = 0.0;  // Whale body motion.
uniform float brush_scale = 0.16;
instance uniform float flash = 0.0;  // Brightens a thing for a moment when it is touched.
instance uniform float ghost = 0.0;  // 1 shows a thing you are about to place, -1 one that does not fit.

varying vec3 object_pos;
#ifdef JOINED
varying vec2 marks;
#endif
#ifdef PRINTED
uniform sampler2D picture : filter_linear, repeat_disable;  // Painted on in blue. See-through where there is nothing.
varying vec2 print_at;
#endif
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base;
varying vec2 extra;
varying float away;
#ifdef CLEAR
uniform vec3 eye;
uniform vec4 person;  // Where the player is, and 1 when they are ashore.
instance uniform float stay = 0.0;  // 1 keeps a thing where it is, as a cave roof that is being looked in under.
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
#ifdef PRINTED
	print_at = UV;
#endif
#ifdef CLEAR
	// A tree or house between the camera and the player sinks out of the way. It is always solid or gone, never see-through.
	vec3 foot = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	vec3 ray = person.xyz - eye;
	float along = dot(foot.xz - eye.xz, ray.xz) / max(dot(ray.xz, ray.xz), 0.01);
	vec3 over = eye + ray * along;
	float hides = person.w * smoothstep(3.6, 2.4, distance(foot.xz, over.xz)) * smoothstep(0.98, 0.90, along) * smoothstep(12.0, 9.0, over.y) * step(-0.3, along) * (1.0 - stay);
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
	open_ = COLOR.a;
	float up = world_normal.y * 0.5 + 0.5;
	float day = 1.0 - g_night;
	vec3 key_ = KEY;
	soft = (mix(sky_lo * vec3(0.44, 0.40, 0.38), sky_hi * 0.35 + vec3(0.18, 0.24, 0.34) * mix(0.35, 1.0, day), up) * open_ * open_ + key_ * 0.06) * mix(2.3, 1.0, day);
	albedo_ = lin(clamp(COLOR.rgb, 0.0, 1.0));
	albedo_ = max(mix(vec3(dot(albedo_, vec3(0.3, 0.59, 0.11))), albedo_, 1.22), vec3(0.0)) * 0.80 + max(COLOR.rgb - 1.0, 0.0) * 4.0;
	lamp_ = vec2(0.0);
	lamp_way = vec3(0.0, 1.0, 0.0);
	if (g_night > 0.0) {
		vec3 way = vec3(0.0, 0.001, 0.0);
		for (int i = 0; i < 6; i++) {
			if (lamps[i].w <= 0.0) break;
			vec3 to = lamps[i].xyz - world_pos;
			float d2 = dot(to, to);
			if (d2 > 60.0) continue;
			to *= inversesqrt(d2);
			float near = lamps[i].w * exp(-d2 * 0.10);
			lamp_.x += near * (0.35 + 0.65 * abs(dot(world_normal, to)) * step(-0.12, dot(world_normal, to)));
			lamp_.y += near;
			way += near * to;
		}
		lamp_way = way;
	}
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
	base = albedo_;
	if (ghost > 0.5) base = mix(base, vec3(0.80, 0.76, 0.56), 0.45);
	if (ghost < -0.5) base = mix(base, vec3(0.70, 0.05, 0.03), 0.6);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

vec3 around(vec3 r, float day, vec3 key_) {  // What the glaze reflects: sky above, sea below, one broad window of light.
	vec3 o = mix(sea_ * 0.6 + vec3(0.02, 0.01, 0.008) * day, mix(sky_lo, sky_hi, smoothstep(0.0, 0.7, r.y)), smoothstep(-0.14, 0.08, r.y));
	vec3 u = normalize(vec3(g_sun.z, 0.25, -g_sun.x));
	vec2 q = vec2(dot(r, u), r.y);
	return o + vec3(3.4, 3.3, 3.1) * key_ * smoothstep(0.36, 0.24, abs(q.x - 0.55)) * smoothstep(0.30, 0.18, abs(q.y - 0.58));
}

void light() {
#ifdef JOINED
	vec2 uv = marks;
#else
	vec2 uv = object_pos.xz + object_pos.y * vec2(0.55, 0.83);
#endif
	mat3 turn = mat3(INV_VIEW_MATRIX);
	vec3 v = turn * VIEW;
	vec3 sun = turn * LIGHT;
	vec3 n = normalize(world_normal);
	if (dot(n, v) < -0.12) n = -n;
	float leaf = step(0.0001, extra.x) * (1.0 - step(0.5, bend));
	float day = 1.0 - g_night;
	vec3 key_ = KEY;
	float fill = clamp(-extra.y - 2.0, 0.0, 1.0);  // Keeps faces readable in shade.
	float over = bend > 0.0 || g_whale.w <= 0.0 ? 1.0 : 1.0 - whale(world_pos.xz) * 0.85;
	vec3 al = base;
#ifdef PRINTED
	if (print_at.x > 0.0 && print_at.x < 1.0 && print_at.y > 0.0 && print_at.y < 1.0) {
		vec2 px = vec2(0.006, 0.0);
		vec4 here = texture(picture, print_at);
		float line = abs(texture(picture, print_at + px.xy).a - texture(picture, print_at - px.xy).a) + abs(texture(picture, print_at + px.yx).a - texture(picture, print_at - px.yx).a);
		float wash = here.a * (0.22 + 0.78 * smoothstep(0.85, 0.15, dot(here.rgb, vec3(0.30, 0.59, 0.11))));
		al = mix(al, vec3(0.035, 0.085, 0.33), clamp(wash + line * 0.5, 0.0, 0.92));
	}
#endif
	float coat = 1.0 - 0.5 * leaf - fill * 0.8;
	if (extra.y < -1.5 && extra.y > -2.0) coat = 0.12;  // Lawns and sand are left matt.
	float shadow = ATTENUATION;
#ifdef LAND
	uv *= 0.25;
	coat = 0.22;
#endif
	if (fill < 0.5) {
		vec4 h = texture(brush, uv * brush_scale * 1.9);
		al *= mix(vec3(1.0), vec3(0.34, 0.24, 0.24), 0.28 * smoothstep(0.42, 0.72, h.a)) * (0.90 + 0.20 * h.b);
		vec2 g = (h.rg - 0.502) * 0.06;
		n = normalize(n - vec3(g.x, g.x * 0.55 + g.y * 0.83, g.y));
		vec2 f = texture(speck, uv * 0.22).rg;
		al = mix(al, vec3(0.06, 0.03, 0.02), smoothstep(0.74, 0.82, f.r) * step(0.72, f.g) * 0.8 * (1.0 - leaf));
#ifdef LAND
		vec2 leaves = texture(tree_shade, (world_pos.xz + slant * 6.0 + (h.b - 0.5) * 1.6) / shade_half * 0.5 + 0.5).rg;
		float trunk = texture(tree_shade, world_pos.xz / shade_half * 0.5 + 0.5).g;
		shadow = 1.0 - max(smoothstep(0.25, 0.6, leaves.r) * 0.75, trunk * 0.8);
#endif
	}
	shadow *= over;
	float nl = dot(n, sun), nv = max(dot(n, v), 0.0);
	float dif = mix(max(nl, 0.0), clamp(nl * 0.65 + 0.35, 0.0, 1.0), max(leaf, fill));
	vec3 col = al * (soft + key_ * dif * max(shadow, fill * 0.7));
	col += al * al * vec3(1.7, 1.6, 0.5) * key_ * max(-nl, 0.0) * shadow * 0.8 * leaf;
	float k = 1.0 - nv;
	col = mix(col, around(reflect(-v, n), day, key_), (0.05 + 0.75 * k * k * k * k * k) * coat * mix(0.35, 1.0, open_));
	float q = max(dot(n, normalize(sun + v)), 0.0);
	col += key_ * (pow(q, 900.0) * 9.0 + pow(q, 90.0) * 0.35) * coat * shadow;
	if (lamp_.y > 0.002) {
		float shine = pow(max(dot(n, normalize(normalize(lamp_way) + v)), 0.0), 120.0);
		col += (al * lamp_.x + coat * 0.8 * lamp_.y * shine) * vec3(1.0, 0.50, 0.18) * 1.7 * g_night;
	}
	float dark = smoothstep(0.1, 0.7, g_night);
	if (extra.y > 0.0) col = mix(col, vec3(1.6, 0.85, 0.24), extra.y * dark);
	if (extra.y < 0.0 && extra.y > -1.5) col = mix(col, vec3(0.16, 0.75, 1.0), -extra.y * dark);
	if (world_pos.y < 0.0) col = mix(col, sea_, clamp(-world_pos.y * 0.55, 0.0, 0.85));
	col = tone(col);
	col = mix(col, vec3(1.0, 0.97, 0.88), flash * 0.6);
	col = mix(col, g_horizon, (1.0 - exp(-max(away - g_fog.x, 0.0) * g_fog.y)) * 0.92);
	DIFFUSE_LIGHT = lin(clamp(col, 0.0, 1.0));  // The renderer encodes lit colours for the screen itself.
}
