shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
stencil_mode read, write, compare_not_equal, 7;
// Vržený stín 3D postavy: celý model placatý na zemi. Stencil hlídá, aby se nikde nezdvojil.
uniform vec2 fall = vec2(0.62, -0.40);
const float STRENGTH = 0.24;
void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float high = max(0.0, place.y);
	place = vec3(place.x + high * fall.x, 0.025, place.z + high * fall.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}
void fragment() {
	ALBEDO = vec3(0.05, 0.13, 0.12);
	ALPHA = STRENGTH;
}
