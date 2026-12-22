shader_type canvas_item;
// Turns the finished frame into flat dabs of paint on paper. This does most of the gouache look, and most of the GPU work.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float dab = 1.0;  // Brush size in screen pixels.
uniform float fade = 0.0;  // 1 covers the screen with paper, for moving between places.
uniform vec3 paper : source_color = vec3(0.96, 0.91, 0.82);

void fragment() {
	vec2 t = dab * SCREEN_PIXEL_SIZE;
	vec2 g = SCREEN_UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	// Kuwahara filter: of four neighbouring patches, keep mostly the calmest one. Each patch is four reads placed
	// between pixels, which cover nine pixels.
	vec2 wander = (texture(brush, g * 1.7).rg - 0.5) * 2.4 * t;
	vec3 col = vec3(0.0);
	float total = 0.0;
	for (int q = 0; q < 4; q++) {
		vec2 s = vec2(q % 2 == 0 ? -t.x : t.x, q < 2 ? -t.y : t.y);
		vec2 at = SCREEN_UV + wander;
		vec3 a = textureLod(screen, at + s * vec2(0.4, 0.4), 0.0).rgb;
		vec3 b = textureLod(screen, at + s * vec2(1.7, 0.4), 0.0).rgb;
		vec3 c = textureLod(screen, at + s * vec2(0.4, 1.7), 0.0).rgb;
		vec3 d = textureLod(screen, at + s * vec2(1.7, 1.7), 0.0).rgb;
		vec3 mean = (a + b + c + d) * 0.25;
		vec3 off = abs(a - mean) + abs(b - mean) + abs(c - mean) + abs(d - mean);
		float busy = off.r + off.g + off.b;
		float weight = 1.0 / (0.0004 + busy * busy * busy);
		col += mean * weight;
		total += weight;
	}
	col /= total;
	float grain = texture(brush, g * 3.1).g * 0.5 + texture(brush, g * 5.0).r * 0.5;
	col *= 0.965 + 0.07 * grain;
	col *= 1.0 - 0.14 * smoothstep(0.45, 0.95, length((SCREEN_UV - 0.5) * vec2(0.9, 1.0)));
	// The page is painted over in strokes, then uncovered.
	float stroke = texture(brush, g * vec2(0.5, 1.1)).g * 0.45 + SCREEN_UV.y * 0.55;
	col = mix(col, paper * (0.95 + 0.08 * grain), smoothstep(stroke - 0.12, stroke + 0.02, fade * 1.26 - 0.12));
	COLOR = vec4(col, 1.0);
}
