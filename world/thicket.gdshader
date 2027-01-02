shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

// Houští s dírou uprostřed. Tma v díře vypadá stejně jako na obrázku, ale leží až na zemi za ním,
// proto z ní může kuřátko vykouknout. Tyčky a kapradí zůstanou před kuřátkem.
uniform sampler2D picture : source_color, filter_linear_mipmap;
// Díra na obrázku: levý horní a pravý dolní roh.
uniform vec4 hole = vec4(0.34, 0.5, 0.66, 1.0);
// Kousek nad trávou, aby ji tma zakryla.
uniform float ground = 0.05;
// Kolikrát je díra větší než na obrázku. Listí kolem se tím rozhrne do stran.
uniform float grown = 1.0;
// Prostředek díry a kam až se listí kolem ní rozhrnuje, v šířkách obrázku.
const vec2 MIDDLE = vec2(0.5, 0.95);
const float SPREADS_TO = 0.42;

void fragment() {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 away = (UV - MIDDLE) * vec2(1.0, size.y / size.x);
	float pull = smoothstep(0.0, SPREADS_TO, length(away));
	vec2 spot = MIDDLE + (UV - MIDDLE) * mix(1.0 / grown, 1.0, pull);
	vec4 color = texture(picture, spot);
	ALBEDO = color.rgb;
	ALPHA = color.a;
	float light = max(color.r, max(color.g, color.b));
	vec2 inside = step(hole.xy, spot) * step(spot, hole.zw);
	vec3 place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (inside.x * inside.y > 0.5 && light < 0.17) {
		vec3 ray = place - CAMERA_POSITION_WORLD;
		place += ray * max(0.0, (ground - place.y) / ray.y);
	}
	vec4 seen = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(place, 1.0));
	float depth = seen.z / seen.w;
	if (OUTPUT_IS_SRGB) {
		// Renderer Compatibility má hloubku od -1 do 1.
		depth = depth * 0.5 + 0.5;
	}
	DEPTH = depth;
}
