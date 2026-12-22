shader_type canvas_item;
// Shows the drawn world with slightly darker corners, and paints the page over it between places.
uniform sampler2D world : filter_linear, repeat_disable;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform vec4 detail[2];  // Not used by this look. Middle and half size on the screen of what should stay crisp.
uniform float fade = 0.0;  // 1 covers the screen with paper, for moving between places.
uniform float veil = 0.0;  // 1 hides the picture evenly, for players who have asked for less movement.
global uniform vec3 g_deep;
uniform vec3 paper : source_color = vec3(0.96, 0.91, 0.82);

void fragment() {
	vec2 wide = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec3 col = texture(world, UV).rgb;
	if (fade > 0.0) {  // The page is painted over in strokes, then uncovered.
		float stroke = texture(brush, UV * wide * vec2(0.5, 1.1)).g * 0.45 + UV.y * 0.55;
		col = mix(col, paper * (0.95 + 0.08 * 0.5), smoothstep(stroke - 0.12, stroke + 0.02, fade * 1.26 - 0.12));
	}
	col = mix(col, g_deep * 0.8, veil);
	COLOR = vec4(col, 1.0);
}
