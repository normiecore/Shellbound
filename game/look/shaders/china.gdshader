shader_type canvas_item;
// A picture painted on glazed white china: washes of cobalt in the shade, thin lines where one thing ends and the next
// begins, and bare glaze where nothing was drawn. The picture is see-through where there is nothing.
uniform sampler2D seen : filter_linear, repeat_disable;  // Given here as well as on the node, because a built-in picture can't be handed to a function.
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform float ink = 1.0;  // 0 is a clean cup. The painting comes up as this rises.
uniform float round_ = 1.0;  // 1 fades the picture out towards the edges, 0 paints right up to them.

float dark(vec2 at) {  // How much paint the picture asks for.
	vec4 c = texture(seen, at);
	return c.a * (1.0 - dot(c.rgb, vec3(0.30, 0.59, 0.11)) * 0.92);
}

void fragment() {
	vec2 wide = vec2(TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x, 1.0);
	vec4 rough = texture(brush, UV * wide * 1.7);
	vec2 at = UV + (rough.rg - 0.5) * 0.004;
	vec2 px = vec2(0.0012) / wide;
	float a = dark(at + px), b = dark(at - px), c = dark(at + vec2(px.x, -px.y)), d = dark(at + vec2(-px.x, px.y));
	float l = (a + b + c + d) * 0.25;
	float line = smoothstep(0.06, 0.26, abs(a - b) + abs(c - d));
	float wash = smoothstep(0.24, 0.44, l) * 0.30 + smoothstep(0.50, 0.66, l) * 0.34 + smoothstep(0.72, 0.88, l) * 0.36;
	float paint = clamp(wash * (0.78 + 0.50 * rough.b) + line * 0.55, 0.0, 1.0);
	vec2 off = (UV - vec2(0.5, 0.48)) * vec2(1.0, 0.96);
	paint *= mix(1.0, smoothstep(0.55, 0.40, length(off) + (rough.a - 0.5) * 0.10), round_);
	float come = texture(brush, UV * wide * 0.6).a * 0.6 + UV.y * 0.4;  // It is painted on from the top, patch by patch.
	paint *= smoothstep(come - 0.10, come + 0.10, ink * 1.2 - 0.1);
	vec3 white = vec3(0.965, 0.955, 0.925) - 0.030 * rough.a;
	COLOR = vec4(mix(white, mix(vec3(0.50, 0.64, 0.87), vec3(0.07, 0.15, 0.42), paint), smoothstep(0.0, 0.50, paint)), 1.0);
}
