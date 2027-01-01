shader_type canvas_item;
render_mode unshaded, blend_mul;

// Noční barva, světlejší kolem kuřátka a teplá kolem lucerny. Jen méně ztmavuje, nic proto
// nepřesvítí.
uniform vec2 chick;
uniform float reach = 1.0;
uniform vec4 near = vec4(1.0);
uniform vec2 lamp;
uniform float radius = 1.0;
uniform float strength : hint_range(0.0, 1.0);

const vec3 WARM = vec3(1.0, 0.8, 0.46);

varying vec2 place;

void vertex() {
	place = VERTEX;
}

// Jak moc bod patří do kruhu: od středu po share poloměru celý, na kraji vůbec.
float circle(vec2 middle, float size, float share) {
	// Kamera se dívá šikmo, kruh na zemi je proto na obrazovce širší než vyšší.
	float far = length((place - middle) * vec2(1.0, 1.3)) / size;
	return 1.0 - smoothstep(share, 1.0, far);
}

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, near.rgb, circle(chick, reach, 0.5));
	COLOR.rgb = mix(COLOR.rgb, WARM, strength * circle(lamp, radius, 0.1));
}
