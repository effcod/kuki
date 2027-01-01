shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noises : repeat_enable, filter_linear;
uniform vec2 half_size;
uniform vec2 path_points[16];
uniform int path_count;
uniform float path_half_width;
uniform vec3 soils[8];
uniform int soil_count;
uniform vec3 waters[16];
uniform int water_count;
// Co kuřátko vyhrabalo v trávě: místo, jak je půda otevřená a jak rozrytá.
uniform vec4 holes[12];
uniform int hole_count;

// Textury jsou kreslené z pohledu kamery, na ležící zemi se proto do hloubky natáhnou.
const vec2 GRASS_SIZE = vec2(8.0, 11.2);
const vec2 SOIL_SIZE = vec2(4.6, 6.4);
// Stejně velké jako Tuning.DUG_RADIUS.
const float HOLE_RADIUS = 0.45;

varying vec2 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.85);
}

// Hladký šum z hotového obrázku, počítat ho pro každý bod obrazovky je drahé.
float noise(vec2 p) {
	return texture(noises, p / 64.0).r;
}

// Spojí dva tvary oblým přechodem místo ostrého rohu.
float merge(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// Síť světla na hladině: vzdálenost k hranici pohyblivých buněk.
float net(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash(cell + g) * 6.283;
			vec2 r = g + 0.5 + 0.38 * vec2(sin(t + h), cos(t * 0.9 + h * 1.7)) - f;
			float d = dot(r, r);
			if (d < first) {
				second = first;
				first = d;
			} else {
				second = min(second, d);
			}
		}
	}
	return sqrt(second) - sqrt(first);
}

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float rough = noise(place * 2.3) - 0.5;
	float wide = noise(place * 0.9 + 3.0) - 0.5;
	float broad = noise(place * 0.3);
	float vast = noise(place * 0.13 + 9.0);
	vec3 turf = texture(grass, place / GRASS_SIZE).rgb;
	// Druhá, jinak velká vrstva trávy schová opakování obrázku.
	vec3 other = texture(grass, place.yx / GRASS_SIZE.yx * 0.63 + 0.37).rgb;
	turf = mix(turf, other, smoothstep(0.35, 0.65, noise(place * 0.55 + 21.0)) * 0.55);
	// Louka hraje do žluta na sluníčku a do modrozelena ve stínu.
	vec3 color = turf * mix(vec3(0.80, 0.95, 0.92), vec3(1.20, 1.09, 0.82), smoothstep(0.15, 0.85, broad * 0.55 + vast * 0.45));
	color = mix(color, vec3(0.70, 0.84, 0.34), 0.10 * smoothstep(0.55, 0.8, broad));
	// Stíny mraků, které pomalu plují přes louku.
	float cloud = noise(place * 0.11 + vec2(TIME * 0.035, TIME * 0.012)) * 0.65 + noise(place * 0.27 + vec2(TIME * 0.05, 3.0)) * 0.35;
	float shade = smoothstep(0.52, 0.72, cloud);
	// Stébla trávy přesahují přes okraj hlíny a cesty, hranice proto není rovná.
	float blades = (turf.g - 0.62) * 0.9;

	float path = 100.0;
	for (int i = 0; i < path_count - 1; i++) {
		vec2 along = path_points[i + 1] - path_points[i];
		vec2 to_point = place - path_points[i];
		float t = clamp(dot(to_point, along) / dot(along, along), 0.0, 1.0);
		path = merge(path, length(to_point - along * t), 0.7);
	}
	vec3 crumbs = texture(earth, place / SOIL_SIZE).rgb;
	float edge = path - path_half_width + rough * 0.35 + blades;
	vec3 sand = vec3(0.80, 0.66, 0.45) * (0.72 + 0.62 * crumbs.r) * (0.94 + 0.16 * broad);
	// Uprostřed je cesta vyšlapaná a světlejší, u kraje tmavší a vlhčí.
	sand *= mix(vec3(1.09, 1.07, 1.03), vec3(0.84, 0.80, 0.78), smoothstep(-0.55, -0.02, edge));
	color = mix(color, color * vec3(0.66, 0.74, 0.70), 1.0 - smoothstep(0.0, 0.34, edge));
	color = mix(color, sand, 1.0 - smoothstep(-0.10, 0.03, edge));

	for (int i = 0; i < soil_count; i++) {
		vec2 out_of = place - soils[i].xy;
		float away = length(out_of) - soils[i].z + wide * 0.75 + rough * 0.3 + blades;
		// Pod trávou nad hlínou je stín, spodní okraj je naopak nakypřený a světlejší.
		float lip = smoothstep(-0.55, 0.0, away) * clamp(-out_of.y / soils[i].z, -0.35, 1.0);
		vec3 dirt = crumbs * (1.06 - 0.55 * lip) * (0.9 + 0.2 * broad);
		color = mix(color, color * 0.62, 1.0 - smoothstep(0.02, 0.2, away));
		color = mix(color, dirt, 1.0 - smoothstep(-0.07, 0.02, away));
	}

	vec4 hole = vec4(0.0);
	float from_hole = 100.0;
	for (int i = 0; i < hole_count; i++) {
		float away = length(place - holes[i].xy);
		if (away < from_hole) {
			from_hole = away;
			hole = holes[i];
		}
	}
	if (from_hole < HOLE_RADIUS * 2.0) {
		float open = hole.z;
		float dug = hole.w;
		vec2 out_of = (place - hole.xy) / HOLE_RADIUS;
		// Zarůstá od kraje a mezi stébly, ne jako zmenšující se kolečko. Po prvním hrábnutí je půda
		// menší a trčí z ní drny.
		float away = from_hole - HOLE_RADIUS * (1.0 + 0.2 * dug) + rough * 0.22 + blades * (1.5 - 0.8 * dug);
		away += (1.0 - open) * 0.6;
		// S každým hrábnutím jsou hrudky jinde.
		float clods = texture(earth, place / SOIL_SIZE * 1.5 + hole.xy + dug * 0.3).r;
		float clay = smoothstep(0.12, 0.62, clods);
		vec3 dirt = mix(vec3(0.27, 0.16, 0.09), vec3(0.66, 0.44, 0.27), clay);
		// Uprostřed je jamka: vzadu do ní padá stín od trávy, vpředu je nakypřená hlína.
		float pit = (1.0 - smoothstep(0.15, 0.95, length(out_of))) * dug;
		float lip = smoothstep(-0.3, 0.0, away) * clamp(-out_of.y, -0.4, 1.0);
		dirt *= (1.05 - 0.45 * pit) * (1.0 - 0.5 * lip) * (0.9 + 0.2 * broad);
		color = mix(color, color * 0.62, (1.0 - smoothstep(0.0, 0.14, away)) * open);
		// Hrudky, které vylétly na trávu kolem.
		float thrown = step(0.72 - 0.16 * dug, clods) * (1.0 - smoothstep(0.02, 0.1 + 0.2 * dug, away)) * open;
		color = mix(color, dirt, max(1.0 - smoothstep(-0.06, 0.02, away), thrown));
	}

	float water = 100.0;
	for (int i = 0; i < water_count; i++) {
		water = merge(water, length(place - waters[i].xy) - waters[i].z, 0.9);
	}
	water += rough * 0.14;
	color = mix(color, color * vec3(0.72, 0.80, 0.74), 1.0 - smoothstep(0.2, 0.65, water));
	vec3 beach = vec3(0.86, 0.74, 0.52) * (0.75 + 0.5 * crumbs.r) * mix(0.68, 1.0, smoothstep(0.0, 0.16, water));
	color = mix(color, beach, 1.0 - smoothstep(0.16, 0.30, water + blades * 0.6));
	if (water < 0.06) {
		float deep = smoothstep(0.0, 1.9, -water);
		vec2 drift = vec2(noise(place * 0.8 + TIME * 0.15), noise(place * 0.8 - TIME * 0.12 + 7.0)) * 0.7;
		// Vlnky jsou na ležící hladině z pohledu kamery protáhlé do šířky.
		vec2 flat_place = place * vec2(0.85, 1.25) + drift;
		float light = 1.0 - smoothstep(0.02, 0.16, net(flat_place, TIME * 0.7));
		float small = 1.0 - smoothstep(0.02, 0.20, net(flat_place * 1.9 + 5.0, TIME * 0.9));
		vec3 lake = mix(vec3(0.50, 0.84, 0.80), vec3(0.17, 0.58, 0.72), smoothstep(0.0, 0.45, deep));
		lake = mix(lake, vec3(0.09, 0.38, 0.60), smoothstep(0.35, 1.0, deep));
		// V mělčině prosvítá písek.
		lake = mix(lake, lake * 0.55 + beach * 0.45, (1.0 - smoothstep(0.0, 0.35, deep)) * 0.6);
		lake += vec3(0.55, 0.75, 0.70) * light * mix(0.17, 0.07, deep) + vec3(0.4, 0.6, 0.6) * small * 0.07;
		// Odraz oblohy v širokých pruzích.
		float sky = smoothstep(0.45, 0.8, noise(vec2(place.x * 0.35 + TIME * 0.05, place.y * 1.1)));
		lake = mix(lake, vec3(0.72, 0.90, 0.97), sky * 0.22);
		// Pěna u břehu a vlnka, která se k němu vrací.
		float lap = 0.5 + 0.5 * sin(water * 9.0 + TIME * 1.1 + noise(place * 1.3) * 4.0);
		float foam = smoothstep(-0.09, -0.03, water) + smoothstep(0.86, 0.98, lap) * smoothstep(-0.8, -0.2, water) * 0.28;
		lake = mix(lake, vec3(0.93, 0.99, 0.98), clamp(foam, 0.0, 1.0) * 0.72);
		// Občasné třpytky.
		vec2 spark = floor(place * 3.2);
		float glint = step(0.93, hash(spark)) * pow(max(0.0, sin(TIME * 1.6 + hash(spark + 4.0) * 40.0)), 12.0);
		vec2 star = abs(fract(place * 3.2) - 0.5);
		lake += glint * smoothstep(0.10, 0.0, min(star.x, star.y) * 1.6 + max(star.x, star.y) * 0.35 - 0.03);
		color = mix(color, lake, 1.0 - smoothstep(-0.03, 0.03, water));
	}
	color *= mix(vec3(1.0), vec3(0.80, 0.86, 0.94), shade);

	float outside = length(place / half_size);
	color = mix(color, color * vec3(0.52, 0.62, 0.50), smoothstep(1.0, 1.25, outside));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
