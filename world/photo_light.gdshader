shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Stín na staré fotografii. Koho kuřátko našlo, ten z něj vystoupí a může kolem sebe zářit.
// S cut kreslí naopak jen jednu postavu, vystřiženou z obrázku domečku, aby mohla vyskočit.
// Mámu na něm zčásti zakrývají kuřátka. Má proto vlastní obrázek whole a vyskakuje zpoza nich.

// Kde na fotografii kdo je: červená Juli, zelená Maja, modrá máma. Průhlednost je její plocha.
uniform sampler2D masks : filter_linear_mipmap;
uniform vec3 lit;
uniform vec3 glow;
uniform float shade;
// Kdo zrovna skáče. Po něm je na fotografii vidět jen papír.
uniform vec3 away;
uniform vec3 cut;
uniform sampler2D house : source_color, filter_linear_mipmap;
// Kde na obrázku domečku fotografie je: levý horní roh a velikost.
uniform vec4 on_house;
uniform bool has_whole;
uniform sampler2D whole : source_color, filter_linear_mipmap;
// Kde sedí kuřátka před ní. Sama se hýbe, místo na fotografii se proto počítá z jejího posunu.
uniform sampler2D in_front : filter_linear_mipmap;
uniform mat4 leap;
uniform vec2 photo_size = vec2(1.0);
// Papír nahoře a dole za mámou.
uniform vec3 paper_high : source_color = vec3(0.99, 0.92, 0.78);
uniform vec3 paper_low : source_color = vec3(0.93, 0.81, 0.64);
uniform vec3 shadow_color : source_color = vec3(0.09, 0.08, 0.2);
uniform vec3 glow_color : source_color = vec3(1.0, 0.83, 0.42);

varying vec2 on_photo;

void vertex() {
	vec2 moved = (leap * vec4(VERTEX, 1.0)).xy - VERTEX.xy;
	on_photo = UV + moved / photo_size * vec2(1.0, -1.0);
}

void fragment() {
	vec4 mask = texture(masks, UV);
	vec3 figures = smoothstep(0.45, 0.75, mask.rgb);
	vec3 parts = figures * lit * (1.0 - away);
	vec3 halos = smoothstep(0.02, 0.45, mask.rgb) * glow * (1.0 - away);
	vec3 gone = smoothstep(0.06, 0.25, mask.rgb) * away;
	float inside = max(parts.r, max(parts.g, parts.b));
	float halo = max(halos.r, max(halos.g, halos.b)) * (1.0 - inside);
	float hole = max(gone.r, max(gone.g, gone.b)) * (1.0 - inside);
	ALBEDO = mix(shadow_color, glow_color, halo);
	ALPHA = mask.a * mix(shade * (1.0 - inside), 0.55, halo * shade);
	vec3 paper = mix(paper_high, paper_low, smoothstep(0.4, 0.9, UV.y));
	// Barvy se váží krytím, jinak by kolem prázdného místa zůstala tenká čára.
	float cover = mix(ALPHA, mask.a, hole);
	vec3 empty = mix(paper, shadow_color, shade) * mask.a * hole;
	ALBEDO = (ALBEDO * ALPHA * (1.0 - hole) + empty) / max(cover, 0.001);
	ALPHA = cover;
	if (dot(cut, vec3(1.0)) > 0.0) {
		vec4 picture = vec4(texture(house, on_house.xy + UV * on_house.zw).rgb, dot(mask.rgb, cut));
		float covered = 0.0;
		if (has_whole) {
			picture = texture(whole, UV);
			covered = texture(in_front, on_photo).r;
		}
		float figure = smoothstep(0.45, 0.75, picture.a);
		float rim = smoothstep(0.02, 0.45, picture.a) * dot(glow, cut) * 0.55;
		vec3 color = mix(picture.rgb, shadow_color, shade * (1.0 - dot(cut, lit)));
		ALBEDO = mix(glow_color, color, figure);
		ALPHA = max(figure, rim) * (1.0 - covered);
	}
}
