shader_type canvas_item;
// Shows the drawn world: two texture reads a pixel. A brush pattern nudges edges a little, less where detail matters.
uniform sampler2D world : filter_linear, repeat_disable;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform vec4 detail[2];  // Middle and half size on the screen of what should stay crisp.
uniform float fade = 0.0;  // 1 covers the screen with paper, for moving between places.
uniform vec3 paper : source_color = vec3(0.96, 0.91, 0.82);

void fragment() {
	vec2 wide = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float keep = 0.0;
	for (int i = 0; i < 2; i++) {
		if (detail[i].z > 0.0) keep = max(keep, 1.0 - smoothstep(0.90, 1.10, length((UV - detail[i].xy) * wide / detail[i].zw)));
	}
	vec3 n = texture(brush, UV * wide * 2.6).rgb;
	vec3 col = texture(world, UV + (n.rg - 0.5) / wide * 0.0027 * (1.0 - 0.8 * keep)).rgb;
	col *= (0.9825 + 0.035 * n.g) * (1.0 - 0.13 * smoothstep(0.45, 0.95, length((UV - 0.5) * vec2(0.9, 1.0))));
	if (fade > 0.0) {  // The page is painted over in strokes, then uncovered.
		float stroke = texture(brush, UV * wide * vec2(0.5, 1.1)).g * 0.45 + UV.y * 0.55;
		col = mix(col, paper * (0.95 + 0.08 * n.g), smoothstep(stroke - 0.12, stroke + 0.02, fade * 1.26 - 0.12));
	}
	COLOR = vec4(col, 1.0);
}
