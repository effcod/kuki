shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
// Bílé pírko se točí kolem brku a přebíhá po něm lesk.

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float turn = 0.0;
// Kde je zrovna pruh lesku, 0.0 dole a 1.0 nahoře.
uniform float shine = -1.0;
// Kolikrát blíž ke kameře je, aniž by se na obrazovce pohnulo. Vysoké pírko má být před trávou.
uniform float nearer = 1.0;

void vertex() {
	// Prohnuté do hloubky, z boku by jinak na okamžik zmizelo.
	float bend = 2.4 * VERTEX.x * VERTEX.x + 0.12 * VERTEX.y * VERTEX.y - 0.05;
	float c = cos(turn);
	float s = sin(turn);
	VERTEX = vec3(VERTEX.x * c + bend * s, VERTEX.y, bend * c - VERTEX.x * s);
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(seen.xyz * nearer, 1.0);
}

void fragment() {
	vec4 color = texture(picture, UV);
	float from_shine = abs(1.0 - UV.y + 0.35 * (UV.x - 0.5) - shine);
	float gleam = smoothstep(0.13, 0.0, from_shine);
	// Natočené bokem je o něco tmavší, točení je tak vidět i na malém obrázku.
	float facing = mix(0.9, 1.0, abs(cos(turn)));
	// Na trávě musí zářit bíle, modré stínování obrázku proto zesvětlá.
	vec3 white = min(color.rgb * vec3(1.22, 1.18, 1.05), vec3(1.0)) * facing;
	ALBEDO = mix(white, vec3(1.0, 0.97, 0.78), gleam * 0.85);
	ALPHA = color.a;
}
