shader_type spatial;
render_mode unshaded, shadows_disabled;

// Barvy modelu jsou malované i se stínováním, světlo jen lehce zvýrazní horní stranu, viz chick.gdshader.
uniform sampler2D open_eyes : source_color, filter_linear_mipmap;
uniform sampler2D closed_eyes : source_color, filter_linear_mipmap;
uniform float blink = 0.0;
// O kolik metrů je hlína výš než spodek modelu. Co je pod ní, není vidět ani v díře v kůře.
uniform float buried = 0.0;

varying float up;
varying float above;

void vertex() {
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - NODE_POSITION_WORLD.y - buried;
}

void fragment() {
	if (above < 0.0) {
		discard;
	}
	ALBEDO = mix(texture(open_eyes, UV).rgb, texture(closed_eyes, UV).rgb, blink);
	ALBEDO *= mix(0.86, 1.06, smoothstep(-0.8, 0.8, up)) * mix(0.72, 1.0, smoothstep(0.0, 0.1, above));
}
