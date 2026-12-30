shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 half_size;
uniform vec2 path_points[16];
uniform int path_count;
uniform float path_half_width;
uniform vec3 soils[8];
uniform int soil_count;
uniform vec3 waters[16];
uniform int water_count;

// Textury jsou kreslené z pohledu kamery, na ležící zemi se proto do hloubky natáhnou.
const vec2 GRASS_SIZE = vec2(8.0, 11.2);
const vec2 SOIL_SIZE = vec2(4.6, 6.4);

varying vec2 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.85);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float rough = noise(place * 2.3) - 0.5;
	float wide = noise(place * 0.9 + 3.0) - 0.5;
	float broad = noise(place * 0.3);
	vec3 turf = texture(grass, place / GRASS_SIZE).rgb;
	vec3 color = turf * mix(vec3(0.90, 0.95, 0.86), vec3(1.10, 1.05, 1.02), broad);
	// Stébla trávy přesahují přes okraj hlíny a cesty, hranice proto není rovná.
	float blades = (turf.g - 0.62) * 0.9;

	float path = 100.0;
	for (int i = 0; i < path_count - 1; i++) {
		vec2 along = path_points[i + 1] - path_points[i];
		vec2 to_point = place - path_points[i];
		float t = clamp(dot(to_point, along) / dot(along, along), 0.0, 1.0);
		path = min(path, length(to_point - along * t));
	}
	vec3 crumbs = texture(earth, place / SOIL_SIZE).rgb;
	float edge = path - path_half_width + rough * 0.35 + blades;
	vec3 sand = vec3(0.80, 0.66, 0.45) * (0.72 + 0.62 * crumbs.r) * (0.94 + 0.16 * broad);
	color = mix(color, color * 0.72, 1.0 - smoothstep(0.02, 0.22, edge));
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

	float water = 100.0;
	for (int i = 0; i < water_count; i++) {
		water = min(water, length(place - waters[i].xy) - waters[i].z);
	}
	water += rough * 0.12;
	color = mix(color, vec3(0.80, 0.68, 0.47) * (0.75 + 0.5 * crumbs.r), 1.0 - smoothstep(0.1, 0.24, water + blades * 0.6));
	float wave = sin(place.x * 3.0 + TIME) * sin(place.y * 4.0 - TIME * 0.8);
	vec3 deep = mix(vec3(0.36, 0.72, 0.85), vec3(0.16, 0.48, 0.72), smoothstep(0.0, 1.3, -water));
	color = mix(color, deep + wave * 0.03, 1.0 - smoothstep(-0.03, 0.03, water));

	float outside = length(place / half_size);
	color = mix(color, color * vec3(0.52, 0.62, 0.50), smoothstep(1.0, 1.25, outside));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
