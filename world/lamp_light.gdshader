shader_type canvas_item;
render_mode unshaded, blend_mul;

// Noční barva s teplým kruhem kolem lucerny. Jen méně ztmavuje, nic proto nepřesvítí.
uniform vec2 lamp;
uniform float radius = 1.0;
uniform float strength : hint_range(0.0, 1.0);

const vec3 WARM = vec3(1.0, 0.8, 0.46);

varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	// Kamera se dívá šikmo, kruh na zemi je proto na obrazovce širší než vyšší.
	float far = length((place - lamp) * vec2(1.0, 1.3)) / radius;
	COLOR.rgb = mix(COLOR.rgb, WARM, strength * (1.0 - smoothstep(0.1, 1.0, far)));
}
