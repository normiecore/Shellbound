shader_type canvas_item;
// Keeps the picture as it is, with whatever still lies over it of the one before.
uniform sampler2D world : filter_linear, repeat_disable;
uniform sampler2D old : filter_linear, repeat_disable;
uniform float held = 0.0;

void fragment() {
	vec3 col = texture(world, UV).rgb;
	if (held > 0.0) {
		col = mix(col, texture(old, UV).rgb, held);
	}
	COLOR = vec4(col, 1.0);
}
