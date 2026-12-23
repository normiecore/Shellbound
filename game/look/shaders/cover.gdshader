shader_type canvas_item;
// Moves the picture shown while the game starts: the sea swells, clouds pass, the crab breathes, its eyes and feelers sway and it
// blinks. It is painted in layers that sit exactly on the still picture when `move` is 0. All sizes are in that picture's pixels.
uniform sampler2D sea : filter_linear, repeat_disable;
uniform sampler2D clouds : filter_linear, repeat_disable;  // This and the rest have their colours multiplied by their alpha.
uniform sampler2D name : filter_linear, repeat_disable;
uniform sampler2D crab : filter_linear, repeat_disable;
uniform sampler2D head : filter_linear, repeat_disable;
uniform sampler2D half_shut : filter_linear, repeat_disable;
uniform sampler2D shut : filter_linear, repeat_disable;
uniform vec4 clouds_at;  // Left, top, width and height in the picture.
uniform vec4 name_at;
uniform vec4 crab_at;
uniform vec4 head_at;
uniform vec4 eyes_at;
uniform float t = 0.0;
uniform float sway = 0.0;  // Seconds the clouds have been moving.
uniform float move = 0.0;
uniform float lids = 0.0;  // 0 is open, 1 half, 2 shut.

const vec2 SIZE = vec2(1080.0, 2340.0);
const float MIDDLE = 470.0;  // Between the eyes.

vec2 within(vec2 p, vec4 at) {
	return (p - at.xy) / at.zw;
}

vec4 over(vec4 top, vec4 under) {
	return top + (1.0 - top.a) * under;
}

vec4 cut(sampler2D from, vec2 p, vec4 at) {
	vec2 u = within(p, at);
	vec2 inside = step(vec2(0.0), u) * step(u, vec2(1.0));
	return texture(from, u) * inside.x * inside.y;
}

void fragment() {
	vec2 p = UV * SIZE;
	// Longer and slower nearer to us. Nothing moves at the horizon or at the picture's own edges.
	float near = smoothstep(860.0, 2340.0, p.y);
	float edge = smoothstep(0.0, 60.0, min(min(p.x, SIZE.x - p.x), SIZE.y - p.y));
	vec2 swell = vec2(sin(p.y * 0.0085 - t * 0.9) + 0.5 * sin(p.x * 0.006 + p.y * 0.004 + t * 0.7),
			sin(p.x * 0.0070 + p.y * 0.0060 - t * 1.25) + 0.4 * sin(p.x * 0.013 - p.y * 0.004 + t * 0.8));
	vec4 col = vec4(texture(sea, (p - swell * vec2(22.0, 15.0) * near * edge * move) / SIZE).rgb, 1.0);
	if (p.y < clouds_at.y + clouds_at.w) {
		// They slow down before they run out: there are 90 more of them on each side.
		col = over(cut(clouds, p + vec2(88.0 * (1.0 - exp(-0.16 * sway)), 0.0), clouds_at), col);
	}
	if (p.y > crab_at.y - 40.0) {
		// Its feet and claws stay where they stand, and the rest rises and sinks between them.
		float breath = sin(t * 1.35);
		float body = smoothstep(2060.0, 1560.0, p.y) * smoothstep(620.0, 260.0, abs(p.x - MIDDLE)) * move;
		vec2 at = p + vec2(0.0, 12.0 * breath * body);
		vec2 cloth = smoothstep(vec2(580.0, 1212.0), vec2(596.0, 1262.0), at) * smoothstep(vec2(664.0, 1290.0), vec2(648.0, 1262.0), at);
		at.x += 5.0 * sin(t * 2.1 + at.x * 0.03) * cloth.x * cloth.y * move;
		col = over(cut(crab, at, crab_at), col);

		at = p + vec2(0.0, 12.0 * breath * body + 3.0 * sin(t * 1.35 - 0.7) * move);
		float side = sign(p.x - MIDDLE);
		float up = clamp((1700.0 - p.y) / 380.0, 0.0, 1.0);  // How far up its stalk.
		float eye = up * up * smoothstep(260.0, 200.0, abs(p.x - MIDDLE)) * move;
		at += vec2(13.0 * sin(t * 0.95 + side * 0.5), 7.0 * sin(t * 1.15 + side * 0.9)) * eye;
		float out_ = max(0.0, abs(p.x - MIDDLE) - 170.0) / 400.0;  // How far out along its feeler.
		at.y += 46.0 * out_ * out_ * sin(t * 1.7 - out_ * 1.6 + side * 0.8) * smoothstep(1880.0, 1780.0, p.y) * move;
		vec2 e = within(at, eyes_at);
		bool on_eyes = lids > 0.5 && all(greaterThan(e, vec2(0.0))) && all(lessThan(e, vec2(1.0)));
		vec4 face = cut(head, at, head_at);
		if (on_eyes) {
			face = lids > 1.5 ? texture(shut, e) : texture(half_shut, e);
		}
		col = over(face, col);
	}
	col = over(cut(name, p, name_at), col);
	COLOR = vec4(col.rgb, COLOR.a);
}
