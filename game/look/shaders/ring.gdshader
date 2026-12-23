shader_type spatial;
// The ring on the ground round something a friend has pointed out. A pale line with a soft dark one under it, so that it
// can be seen on sand, on grass and after dark alike. Plain see-through paint, like contact.gdshader.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

uniform vec2 reach = vec2(0.6, 0.6);  // Metres from the middle to the line, each way.
uniform float shown = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float corner = min(min(reach.x, reach.y), 0.7);
	float off = abs(length(max(abs(at) - reach + corner, vec2(0.0))) - corner);
	float line = 1.0 - smoothstep(0.035, 0.065, off);
	float under = 1.0 - smoothstep(0.045, 0.17, off);
	vec3 c = mix(vec3(0.010, 0.045, 0.060), vec3(1.0, 0.87, 0.58), line);
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
	ALPHA = max(line * 0.95, under * 0.55) * shown;
}
