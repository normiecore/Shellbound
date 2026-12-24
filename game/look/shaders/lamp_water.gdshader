shader_type spatial;
// What the water in front of the landing stage shows of the ferry lamps: all three alight, each with the picture it had
// on the last night anybody lit it. It is worked out from where you look, so it stands on its head as it should.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform float g_night;
uniform sampler2D pictures : filter_linear_mipmap, hint_default_black;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform vec4 lamps[3];  // In the world: the middle of each shade, and how steady it is.
uniform vec2 half_size = vec2(0.29, 0.30);
uniform float shown = 1.0;
varying vec3 world_pos;
varying vec2 at;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = UV;
}

void fragment() {
	vec3 look = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 up = vec3(look.x, -look.y, look.z);
	vec2 ahead = normalize(look.xz);
	vec2 across = vec2(-ahead.y, ahead.x);
	vec4 a = texture(waves, world_pos.xz * 0.11 + vec2(TIME * 0.012, TIME * 0.017));
	vec4 b = texture(waves, world_pos.zx * 0.19 + vec2(-TIME * 0.015, TIME * 0.011));
	vec3 col = vec3(0.0);
	float over = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 to = lamps[i].xz - world_pos.xz;
		float t = dot(to, ahead) / max(dot(up.xz, ahead), 0.001);
		vec2 hit = world_pos.xz + up.xz * t;
		vec2 p = vec2(dot(hit - lamps[i].xz, across), world_pos.y + up.y * t - lamps[i].y);
		float loose = mix(1.0, 0.16, lamps[i].w);
		p.x += loose * (0.060 * sin(p.y * 11.0 + TIME * 1.7 + float(i) * 2.0) + 0.22 * (a.r - 0.5) + 0.16 * (b.g - 0.5));
		p.y += loose * 0.10 * (b.r - 0.5);
		vec2 q = p / half_size;
		float box_ = max(abs(q.x), abs(q.y));
		float in_ = smoothstep(1.06, 0.98, box_);
		vec2 uv = vec2((float(i) + 0.5 + clamp(q.x, -0.97, 0.97) * 0.5) / 4.0, 0.5 - clamp(q.y, -1.0, 1.0) * 0.5);
		float cut = smoothstep(0.34, 0.66, texture(pictures, uv).r);
		vec3 lamp = mix(vec3(0.50, 0.17, 0.045), vec3(1.0, 0.84, 0.48), cut);
		// Its frame and its post, dark, and the glow round it.
		float frame = max(smoothstep(1.24, 1.17, box_), smoothstep(0.10, 0.07, abs(p.x)) * step(p.y, -half_size.y) );
		float glow = exp(-dot(p, p) * 3.2) * 0.55 + 0.25 * exp(-abs(p.x) * 5.0) * exp(-abs(p.y) * 1.4);
		col = mix(col, vec3(0.90, 0.46, 0.14), glow * (1.0 - over));
		over = max(over, glow * mix(0.55, 0.8, g_night));
		col = mix(col, vec3(0.018, 0.045, 0.050), frame);
		over = max(over, frame * 0.85);
		col = mix(col, lamp, in_);
		over = max(over, in_ * 0.96);
	}
	float edge = smoothstep(0.0, 0.10, at.x) * smoothstep(1.0, 0.90, at.x) * smoothstep(0.0, 0.03, at.y) * smoothstep(1.0, 0.80, at.y);
	// The water still goes over the top of it, in strokes.
	over *= 1.0 - 0.55 * smoothstep(0.28, 0.42, a.b + b.b * 0.5);
	if (OUTPUT_IS_SRGB) col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
	ALBEDO = col;
	ALPHA = over * edge * shown;
}
