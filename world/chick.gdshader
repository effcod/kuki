shader_type spatial;
render_mode unshaded, shadows_disabled;

// Barvy modelu jsou malované i se stínováním, světlo jen lehce zvýrazní horní stranu.
uniform sampler2D open_eyes : source_color, filter_linear_mipmap;
uniform sampler2D closed_eyes : source_color, filter_linear_mipmap;
uniform float blink = 0.0;
// Každé víčko zvlášť, levé a pravé: 0 otevřené, 1 zavřené. Shora dolů kryje oko mezi výškami eyes,
// proto se bod převádí zpátky na hlavu bez pózy. Kdo eyes nenastaví, má jen blink.
uniform vec2 lids = vec2(0.0);
uniform vec2 eyes = vec2(1000.0);
uniform mat4 to_head;
// Bok, který se nadechuje: střed, poloměr a o kolik metrů se zvedne.
uniform vec4 flank = vec4(0.0, 0.0, 0.0, 1.0);
uniform float breath = 0.0;
// Jak moc je postava ve tmě, třeba v dutině stromu.
uniform float dark = 0.0;

varying float up;
varying vec3 on_head;

void vertex() {
	on_head = (to_head * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * breath * smoothstep(1.0, 0.2, distance(VERTEX, flank.xyz) / flank.w);
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float lid = mix(eyes.x, eyes.y, on_head.x > 0.0 ? lids.x : lids.y);
	float closed = max(blink, step(lid, on_head.y));
	vec3 color = mix(texture(open_eyes, UV).rgb, texture(closed_eyes, UV).rgb, closed);
	ALBEDO = color * mix(0.86, 1.06, smoothstep(-0.8, 0.8, up));
	ALBEDO *= mix(vec3(1.0), vec3(0.1, 0.07, 0.06), dark);
}
