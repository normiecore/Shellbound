shader_type spatial;
// Inside the old shell: walls that go round and up, glazed in stripes with a sheen of mother of pearl, and a floor worn
// smooth. Two things light it: the lamp by the door, and whatever evening it is outside when the door stands open.
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec4 lamp = vec4(-1.2, 1.5, -1.8, 0.0);  // Where it hangs in the room, and how bright it is.
uniform vec4 door = vec4(0.3, 1.08, -2.2, 0.98);  // Its middle and its half width.
uniform float open = 0.0;
uniform vec3 evening = vec3(1.0, 0.72, 0.45);
uniform float seam = 0.0;  // Light round the edge of the shut door, while somebody waits behind it.
varying vec3 at;
varying vec3 n_;

void vertex() {
	at = VERTEX;
	n_ = NORMAL;
}

void fragment() {
	vec3 n = normalize(n_);
	vec3 v = normalize((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - at);
	float is_floor = COLOR.a;
	vec3 col = COLOR.rgb;
	float s = UV.x;  // Counted in stripes, and `r` in ribs.
	float w = fwidth(s);
	float k = abs(fract(s) - 0.5) * 2.0;
	col = mix(col, col * 0.80, (1.0 - is_floor) * smoothstep(0.42 - w, 0.42 + w, k) * (1.0 - smoothstep(0.3, 0.9, w)));
	float r = UV.y;
	float wr = fwidth(r);
	float f = fract(r);
	float seen = (1.0 - is_floor) * (1.0 - smoothstep(0.25, 0.8, wr));
	col *= 1.0 - 0.34 * seen * (1.0 - smoothstep(0.05, 0.16, f));
	col = mix(col, vec3(1.0, 0.95, 0.88), 0.34 * seen * smoothstep(0.78, 0.92, f) * (1.0 - smoothstep(0.95, 1.0, f)));
	float facing = abs(dot(n, v));
	vec3 pearl = 0.5 + 0.5 * cos(6.2832 * (facing * 1.2 + 0.05 * s + vec3(0.05, 0.38, 0.62)));
	// The dark first, a little blue, and less of it near the floor.
	vec3 light = vec3(0.215, 0.195, 0.270) * mix(1.25, 0.70, smoothstep(0.5, 4.2, at.y));
	light += vec3(0.16, 0.23, 0.30) * smoothstep(3.4, 6.6, at.y) * (1.0 - is_floor);  // Day comes a little way through the tip.
	vec3 to = lamp.xyz - at;
	float d = length(to);
	light += vec3(1.0, 0.70, 0.38) * lamp.w * (0.40 + 0.60 * max(dot(n, to / max(d, 0.01)), 0.0)) * 1.55 / (1.0 + 0.55 * d * d);
	vec3 out_ = door.xyz - at;
	float e = length(out_);
	light += evening * open * (0.30 + 0.70 * max(dot(n, out_ / max(e, 0.01)), 0.0)) * 0.95 / (1.0 + 0.40 * e * e);
	// What falls in over the sill lies along the floor.
	float far = at.z - door.z;
	float half_ = door.w * open * 0.92 + far * 0.24;
	float fan = is_floor * step(0.0, far) * smoothstep(half_ + 0.10 + far * 0.10, half_ - 0.06, abs(at.x - door.x - 0.12 * far)) * exp(-far * 0.36);
	light += evening * fan * open * 0.95;
	light += evening * seam * is_floor * smoothstep(1.0, 0.7, abs(at.x - door.x)) * exp(-max(far, 0.0) * 5.0) * 0.8;
	col *= light;
	col += (pearl - 0.35) * 0.26 * (1.0 - is_floor) * (light + 0.03);
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
