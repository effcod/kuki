shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Vržený stín stojícího obrázku: položí ho na zem směrem od slunce a rozmaže.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec2 fall = vec2(0.62, -0.40);
uniform float strength = 0.34;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float across = VERTEX.x * MODEL_MATRIX[0].x;
	float high = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	vec3 place = vec3(root.x + across + high * fall.x, 0.02, root.z + high * fall.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}
void fragment() {
	float high = 1.0 - UV.y;
	float far = 2.0 + high * 2.5;
	float shape = textureLod(picture, UV, far).a;
	ALBEDO = vec3(0.05, 0.13, 0.12);
	ALPHA = shape * strength * mix(1.0, 0.55, high) * smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x) * smoothstep(0.0, 0.08, UV.y);
}
