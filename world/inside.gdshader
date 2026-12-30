shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
// Vnitřek domečku, pelíšku nebo dutiny. Na obrazovce je vždy přesně tam, kde stojící obrázek,
// hloubku má ale jako rovina za ním, obvykle zem. Kdo je uvnitř, toho nezakryje,
// a s předním dílem lícuje z každé strany.

uniform sampler2D picture : source_color, filter_linear_mipmap;
// Rovina, podle které má hloubku: její bod a směr kolmo z ní.
uniform vec3 plane_at;
uniform vec3 plane_faces = vec3(0.0, 1.0, 0.0);

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ray = place - CAMERA_POSITION_WORLD;
	vec3 far = place + ray * dot(plane_at - place, plane_faces) / dot(ray, plane_faces);
	vec4 seen = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(place, 1.0));
	vec4 behind = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(far, 1.0));
	// Hloubka roviny je na obrazovce rovnoměrná, stačí ji proto spočítat v rozích obrázku.
	seen.z = behind.z / behind.w * seen.w;
	POSITION = seen;
}

void fragment() {
	vec4 color = texture(picture, UV);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
