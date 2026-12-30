shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Stín na staré fotografii. Koho kuřátko našlo, ten z něj vystoupí a může kolem sebe zářit.
// S cut kreslí naopak jen jednu postavu, vystřiženou z obrázku domečku, aby mohla vyskočit.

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
uniform vec3 paper_color : source_color = vec3(0.94, 0.87, 0.74);
uniform vec3 shadow_color : source_color = vec3(0.09, 0.08, 0.2);
uniform vec3 glow_color : source_color = vec3(1.0, 0.83, 0.42);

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
	ALBEDO = mix(ALBEDO, mix(paper_color, shadow_color, shade), hole);
	ALPHA = mix(ALPHA, mask.a, hole);
	if (dot(cut, vec3(1.0)) > 0.0) {
		vec3 picture = texture(house, on_house.xy + UV * on_house.zw).rgb;
		float figure = dot(figures, cut);
		float rim = dot(smoothstep(0.02, 0.45, mask.rgb), cut) * dot(glow, cut) * 0.55;
		ALBEDO = mix(glow_color, mix(picture, shadow_color, shade * (1.0 - dot(cut, lit))), figure);
		ALPHA = max(figure, rim);
	}
}
