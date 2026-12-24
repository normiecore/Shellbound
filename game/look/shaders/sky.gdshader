shader_type spatial;
// The open sky: a glazed bowl, palest at the rim, with faint brush marks. The sun or moon is a disc, and at night there
// are fine stars with a band of spattered glaze across them.
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform vec3 g_light;
global uniform vec3 g_deep;
global uniform vec3 g_horizon;
global uniform float g_night;
global uniform float g_cover;
uniform vec3 middle;  // A hand above the horizon.
uniform vec3 top;  // Overhead. Not the same as g_top, which lights the world.
uniform vec3 grey;  // The same two when it is overcast.
uniform vec3 grey_top;
uniform vec3 glow;
uniform vec3 face;  // The disc.
uniform vec3 rim;
uniform vec4 disc;  // Which way, and how large.
uniform vec3 moon;  // 1 for the moon, then the side that is lit and how far the light reaches across.
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

// Hash without Sine by David Hoskins, MIT. Its notice is in licences/shaders.txt.
vec3 hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

// One star at most in each cell of a net laid over a cube round the sky.
float stars(vec3 net, float cells, float share, float size, float dot_) {
	vec2 at = net.xy * cells;
	vec3 r = hash(vec3(floor(at), net.z * 17.0 + cells));
	vec3 r2 = hash(vec3(floor(at) + 71.0, net.z * 5.0 + cells));
	vec2 o = (fract(at) - 0.5 - (r.xy - 0.5) * 0.7) / cells;
	float wide = max(size * (0.45 + 0.55 * r2.x * r2.x), dot_ * 0.8);
	return step(r.z, share) * smoothstep(wide + dot_ * 0.6, wide - dot_ * 0.6, length(o)) * (0.45 + 0.55 * r2.y);
}

void fragment() {
	vec3 e = normalize(dir);
	vec3 col;
	if (e.y < -0.09) {  // Seen through the water: the sea floor, a flat colour.
		col = mix(g_deep, g_light * vec3(0.75, 0.7, 0.55), 0.12);
	} else {
		float up = max(e.y, -0.08);
		// Broad strokes, seen as if painted on a ceiling: long and level near the horizon. They hide the steps in the colour too.
		vec4 b = texture(brush, e.xz / (up + 0.30) * vec2(0.21, 0.23));
		float stroke = (b.a - 0.5) * 0.7 + (b.b - 0.5) * 0.3;
		float h = up + stroke * 0.10 * smoothstep(0.03, 0.22, up);
		float dull = g_cover * 0.85;
		col = mix(g_horizon, mix(middle, grey, dull), smoothstep(-0.015, 0.10, h));
		col = mix(col, mix(top, grey_top, dull), smoothstep(0.06, 0.82, h));
		col *= 1.0 + stroke * 0.05;
		float away = length(e - disc.xyz);
		float open_ = 1.0 - 0.75 * g_cover;
		if (g_night > 0.45) {
			float dark = smoothstep(0.45, 0.95, g_night) * smoothstep(0.02, 0.16, e.y) * open_;
			vec3 a = abs(e);
			vec3 net = a.x > a.y && a.x > a.z ? vec3(e.yz / a.x, e.x > 0.0 ? 1.0 : 2.0) : a.y > a.z ? vec3(e.xz / a.y, 3.0) : vec3(e.xy / a.z, e.z > 0.0 ? 4.0 : 5.0);
			float dot_ = length(fwidth(e)) * 0.6;
			float across = dot(e, vec3(0.55, 0.62, 0.56)) + (b.a - 0.5) * 0.16;  // From the middle of the band.
			float band = exp(-across * across * 42.0);
			float lane = smoothstep(0.02, 0.10, abs(across + 0.02 + (b.b - 0.5) * 0.12));
			col += vec3(0.20, 0.22, 0.30) * band * (0.35 + 0.65 * lane) * (0.55 + 0.9 * b.a) * dark * 0.62;
			float drifts = smoothstep(0.35, 0.75, b.a);
			float many = stars(net, 46.0, 0.16 + 0.44 * drifts, 0.0013, dot_) + stars(net, 120.0, band * lane * 0.75 + 0.05 * drifts, 0.0006, dot_) * 0.75;
			col = mix(col, vec3(1.0, 0.97, 0.88), clamp(many, 0.0, 1.0) * dark * smoothstep(disc.w, disc.w * 1.1, away));
		}
		float near = away / disc.w;
		if (near < 9.0) {
			float line = length(fwidth(e)) * 0.6 / disc.w;
			col += glow * (0.55 * exp(-near * near * 0.16) + 0.45 * exp(-near * near * 0.028)) * (1.0 - near / 9.0) * open_;
			vec3 plate = mix(face, rim, smoothstep(0.80 - line, 0.80 + line, near) * 0.85);
			if (moon.x > 0.5 && near < 1.1) {
				vec3 right = normalize(vec3(disc.z, 0.0, -disc.x));
				vec2 p = vec2(dot(e, right), dot(e, cross(disc.xyz, right))) / disc.w;
				float pools = max(max(1.0 - length(p - vec2(-0.34, 0.30)) / 0.33, 1.0 - length((p - vec2(0.18, 0.42)) * vec2(1.0, 1.25)) / 0.26),
						max(1.0 - length(p - vec2(-0.12, -0.18)) / 0.21, max(1.0 - length(p - vec2(0.42, -0.10)) / 0.17, 1.0 - length(p - vec2(0.12, -0.60)) / 0.14)));
				plate = mix(plate, face * vec3(0.74, 0.79, 0.88), smoothstep(-0.03, 0.08, pools) * (0.75 + 0.5 * pools));
				float edge = p.x * moon.y - moon.z * sqrt(max(1.0 - p.y * p.y, 0.0));
				plate = mix(mix(col, face, 0.10), plate, smoothstep(-line * 1.5, line * 1.5, edge));
			}
			col = mix(plate, col, smoothstep(1.0 - line, 1.0 + line, near));
		}
	}
	col = clamp(col, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	// The picture holds few steps of darkness, so neighbouring points share out what falls between two of them.
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (!OUTPUT_IS_SRGB) col += (vec3(grain, fract(grain + 0.37), fract(grain + 0.71)) - 0.5) / 511.0;
	ALBEDO = col;
}
