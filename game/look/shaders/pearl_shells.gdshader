shader_type spatial;
// The shells that ring at the edge of the cave's pool. No sun gets here: the pool lights them from below, and each lights
// up from the inside while it sounds.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://look/shaders/glaze.gdshaderinc"
global uniform vec3 g_light;
global uniform float g_night;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform vec4 shells[3];  // Where the hinge of each stands, and how large it is.
uniform vec3 lit = vec3(0.0);  // How much each is alight.
varying vec3 here;
varying vec3 facing;
varying vec3 world;
varying vec3 paint_;

void vertex() {
	here = VERTEX;
	facing = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint_ = lin(COLOR.rgb);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 eye = transpose(mat3(MODEL_MATRIX)) * normalize(CAMERA_POSITION_WORLD - world);
	if (dot(n, eye) < 0.0) n = -n;
	int which = 0;
	float least = 1e6;
	for (int i = 0; i < 3; i++) {
		float d = distance(here, shells[i].xyz) / shells[i].w;
		if (d < least) { least = d; which = i; }
	}
	float on = lit[which];
	vec3 sky = lin(g_light) * (1.0 - 0.80 * g_night);
	float a = texture(brush, vec2(here.x + here.z * 0.6, here.y * 0.6) * 0.30 + vec2(TIME * 0.012, TIME * 0.017)).a;
	vec3 light = mix(vec3(0.16, 0.20, 0.34), vec3(0.22, 0.22, 0.42), n.y * 0.5 + 0.5);
	light += vec3(0.05, 0.50, 0.50) * (0.5 + 0.7 * smoothstep(0.35, 0.65, a)) * smoothstep(0.7, -0.4, n.y) * mix(1.0, 0.7, g_night);
	light += sky * 0.42 * smoothstep(-0.2, 1.0, n.z);
	vec3 col = paint_ * light * 1.2;
	// The light starts at the hinge and runs out along the ribs.
	float run = smoothstep(on * 1.5 + 0.05, on * 1.5 - 0.45, least);
	col += (paint_ * vec3(1.25, 0.95, 0.60) + vec3(0.30, 0.18, 0.05)) * on * run * 1.15;
	float shine = max(dot(n, normalize(vec3(0.2, 0.6, 0.75) + eye)), 0.0);
	col += vec3(0.7, 0.95, 1.0) * (pow(shine, 60.0) * 0.55 + pow(1.0 - max(dot(n, eye), 0.0), 4.0) * 0.12);
	col = tone(col);
	if (!OUTPUT_IS_SRGB) col = lin(col);
	ALBEDO = col;
}
