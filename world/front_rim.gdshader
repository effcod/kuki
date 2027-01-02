shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
// Okraj díry, ze které kouká žížalka. Na obrazovce je přesně tam, kde stojí, hloubku má ale blíž
// ke kameře, takže zakryje to, co z díry vylézá, a s obrázkem pod sebou lícuje z každé strany.

uniform sampler2D picture : source_color, filter_linear_mipmap;
// O kolik metrů blíž ke kameře.
uniform float nearer = 0.3;

void vertex() {
	vec4 place = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 seen = PROJECTION_MATRIX * place;
	vec4 near = PROJECTION_MATRIX * vec4(place.xyz * (1.0 - nearer / length(place.xyz)), 1.0);
	seen.z = near.z / near.w * seen.w;
	POSITION = seen;
}

void fragment() {
	vec4 color = texture(picture, UV);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
