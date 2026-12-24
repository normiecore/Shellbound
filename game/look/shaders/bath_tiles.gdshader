shader_type spatial;
// The picture wall in the old bath house. Every tile has something on both sides and can turn over, one after another.
// When the water is hot they steam up, and a finger wipes them clear.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
uniform sampler2D shown : filter_linear_mipmap;
uniform sampler2D coming : filter_linear_mipmap;
uniform sampler2D wiped : filter_linear, hint_default_black;  // White where a finger has been.
uniform float shown_plain = 1.0;  // 1 while that side of them has nothing on it.
uniform float coming_plain = 0.0;
uniform float turned = 0.0;
uniform float steam = 0.0;
uniform float day = 1.0;
const vec2 MANY = vec2(8.0, 6.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

vec3 plain(vec2 at, vec2 id) {  // The side with nothing on it but a flourish at the corners.
	vec3 c = vec3(0.80, 0.79, 0.69);
	vec2 q = 0.5 - abs(at);
	float r = length(q);
	c = mix(c, vec3(0.10, 0.22, 0.48), smoothstep(0.02, 0.0, abs(r - 0.20) - 0.022));
	c = mix(c, vec3(0.10, 0.22, 0.48), smoothstep(0.02, 0.0, r - 0.075));
	c = mix(c, vec3(0.62, 0.36, 0.10), smoothstep(0.02, 0.0, length(at) - 0.05));
	return c * (0.80 + 0.30 * soft((id + at) * 1.3 + 4.0));
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * MANY;
	vec2 id = floor(p);
	vec2 at = fract(p) - 0.5;
	float late = (id.x + (MANY.y - id.y) * 0.45 + h(id) * 0.8) / 11.5 * 0.68;
	float k = clamp((turned - late) / 0.30, 0.0, 1.0);
	float lean = cos(k * 3.14159);
	float thin = max(abs(lean), 0.001);
	vec2 on = vec2(at.x / thin, at.y);
	vec3 col = vec3(0.030, 0.026, 0.022);  // Behind them, while they turn.
	if (abs(on.x) < 0.5) {
		bool other = k > 0.5;
		vec2 from = (id + 0.5 + on) / MANY;
		vec3 c = other ? textureGrad(coming, from, dFdx(uv), dFdy(uv)).rgb : textureGrad(shown, from, dFdx(uv), dFdy(uv)).rgb;
		if (OUTPUT_IS_SRGB) c = lin(c);
		else c = lin(c);
		if ((other ? coming_plain : shown_plain) > 0.5) c = plain(on, id);
		float in_ = 0.5 - max(abs(on.x), abs(on.y));
		c *= 0.93 + 0.12 * h(id + 3.0);
		c = mix(vec3(0.24, 0.23, 0.20), c, smoothstep(0.006, 0.026, in_));
		c += vec3(0.10) * smoothstep(0.05, 0.02, in_) * smoothstep(0.02, 0.035, in_) * step(at.y, at.x);
		c *= mix(1.0, 0.45, 1.0 - thin);
		c += vec3(0.22, 0.22, 0.18) * exp(-pow((k - 0.72) * 9.0, 2.0)) * step(0.001, k) * step(k, 0.999);  // It catches the light.
		col = c;
	}
	vec3 light = mix(vec3(0.24, 0.23, 0.27), vec3(0.66, 0.67, 0.60), day);
	vec2 lamp = vec2(abs(uv.x - 0.5) - 0.62, uv.y - 0.5);
	light += vec3(0.85, 0.48, 0.20) * exp(-dot(lamp, lamp) * 5.0) * mix(1.0, 0.12, day);
	light += vec3(0.42, 0.24, 0.10) * (1.0 - day);
	// Steam.
	float clear = texture(wiped, uv).r;
	float fog = steam * (1.0 - smoothstep(0.25, 0.75, clear + 0.10 * (soft(uv * vec2(90.0, 60.0)) - 0.5)));
	float cloud = soft(uv * vec2(5.0, 4.0) + vec2(0.0, TIME * 0.05)) * 0.6 + soft(uv * vec2(13.0, 11.0)) * 0.4;
	float grow = smoothstep(cloud * 0.6, cloud * 0.6 + 0.4, fog);
	float edge = smoothstep(0.15, 0.45, clear) * smoothstep(0.75, 0.45, clear) * steam;
	vec2 bead = uv * vec2(46.0, 30.0);
	vec2 b = fract(bead) - 0.5 - 0.5 * (vec2(h(floor(bead)), h(floor(bead) + 5.0)) - 0.5);
	float drop = smoothstep(0.16, 0.08, length(b)) * step(0.72, h(floor(bead) + 9.0));
	vec3 mist = vec3(0.50, 0.60, 0.58) * (0.72 + 0.42 * cloud);
	col = mix(col, mist, grow * 0.965);
	col = mix(col, vec3(0.95, 0.98, 0.94), edge * 0.35 + drop * grow * 0.30);
	col *= light;
	col = clamp(col, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) col = pow(col, vec3(1.0 / 2.2));
	ALBEDO = col;
}
