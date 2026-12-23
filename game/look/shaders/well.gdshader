shader_type spatial;
// The side of a deep rock pool, seen from inside it: layers of glazed stone. Where the water has only just been, the
// stone is dark and runs with drips. Only its inner side is drawn, so that one can look in from anywhere.
render_mode unshaded, shadows_disabled, cull_back;
uniform float level = 0.0;  // Where the water stands, along UV.y, in metres.
uniform float t = 0.0;
uniform float dim = 0.0;  // 1 when it is night outside: easier on the eyes.
varying vec3 at;
varying vec3 n_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_ = mat3(MODEL_MATRIX) * NORMAL;
}

float rnd(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(n_);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	float a = UV.x * 6.2832;
	float y = UV.y + 0.10 * sin(a * 3.0 + UV.y) + 0.05 * sin(a * 7.0 - UV.y * 2.0);
	float layer = y * 1.7;
	float w = max(fwidth(layer), 0.0001);
	float f = fract(layer);
	float which = rnd(floor(layer));
	vec3 col = COLOR.rgb * mix(0.84, 1.16, which);
	col = mix(col, mix(col, vec3(1.0, 0.95, 0.86), 0.40), step(0.72, which));
	col *= 1.0 - 0.34 * (1.0 - smoothstep(0.07 - w, 0.07 + w, f));  // The shadow under each layer,
	col = mix(col, vec3(1.0, 0.96, 0.88), 0.34 * smoothstep(0.86 - w, 0.86 + w, f));  // and the light on its top.
	col *= mix(0.62, 1.05, smoothstep(-0.9, 0.7, dot(n, normalize(vec3(0.35, 0.75, 0.45)))));
	float up = UV.y - level;
	float line = up - 0.05 * sin(a * 9.0 + t * 1.3);
	float wet = smoothstep(1.9, 0.2, line);
	col *= mix(1.0, 0.70, wet);
	float lane = UV.x * 58.0;
	float one = rnd(floor(lane));
	float run = fract(UV.y * 0.8 + t * (0.35 + 0.35 * one) + one * 7.0);
	float drip = step(abs(fract(lane) - 0.5), 0.17 * sqrt(clamp(1.0 - run / 0.42, 0.0, 1.0)) * smoothstep(0.0, 0.03, run)) * step(0.60, one) * step(run, 0.42) * step(line, 0.5 + 1.7 * rnd(floor(lane) + 3.0));
	col = mix(col, vec3(0.80, 0.95, 0.96), drip * 0.65);
	float shine = pow(max(dot(reflect(-v, n), normalize(vec3(0.2, 0.9, 0.35))), 0.0), 24.0);
	col += vec3(0.30, 0.32, 0.32) * smoothstep(0.42, 0.50, shine) * (0.35 + 0.65 * wet);
	col = mix(col, vec3(0.94, 1.0, 0.98), step(line, 0.05));  // Foam, where it touches.
	col = clamp(col * mix(1.0, 0.64, dim), 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	ALBEDO = col;
}
