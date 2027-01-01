shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;
// Rostliny a stromy: vítr, odhrnutí před kuřátkem, měkký spodek bez useknuté hrany a mírně jiný odstín kus od kusu.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float wind = 0.06;
uniform float yields = 0.0;
uniform float soft_base = 0.12;
uniform float tones = 0.10;
// Nad 1.0 je rostlina světlejší než okolí.
uniform float light = 1.0;
// Kde je hráčovo kuřátko, stejné pro všechny rostliny. Nastavuje Picture.part_grass().
global uniform vec3 walker;
// Kde kuřátko vyhrabalo trávu, tam nic neroste, viz ground.gdshader.
uniform vec4 holes[12];
uniform int hole_count = 0;
varying vec3 tone;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float high = 1.0 - UV.y;
	float bend = high * high;
	float gust = sin(TIME * 1.3 + root.x * 0.45 + root.z * 0.3) * 0.7 + sin(TIME * 3.1 + root.x * 1.7) * 0.3;
	float size = length(MODEL_MATRIX[0].xyz);
	float push = gust * wind * bend;
	// Kuřátko trávu před sebou rozhrne.
	vec2 away = root.xz - walker.xz;
	float near = smoothstep(1.05, 0.25, length(away * vec2(1.0, 1.3))) * yields;
	push += near * bend * (away.x >= 0.0 ? 0.42 : -0.42);
	float grown = 1.0;
	for (int i = 0; i < hole_count; i++) {
		grown *= 1.0 - holes[i].z * (1.0 - smoothstep(0.42, 0.55, length(root.xz - holes[i].xy)));
	}
	VERTEX *= grown;
	VERTEX.x += push * grown * sign(MODEL_MATRIX[0].x + 0.0001);
	VERTEX.y -= near * bend * 0.18;
	float dice = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 4375.5);
	float broad = sin(root.x * 0.31) * sin(root.z * 0.43 + 1.7);
	tone = mix(vec3(1.0), mix(vec3(0.88, 0.96, 0.94), vec3(1.10, 1.05, 0.88), dice * 0.6 + 0.2 + broad * 0.2), tones * 10.0);
}
void fragment() {
	vec4 color = texture(picture, UV);
	float high = 1.0 - UV.y;
	ALBEDO = color.rgb * light * tone * mix(0.88, 1.04, smoothstep(0.0, 0.7, high));
	ALPHA = color.a * smoothstep(0.0, soft_base, high);
}
