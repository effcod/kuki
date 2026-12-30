shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Skořápka: skvrnky, tři praskliny po sobě a kousek, který vypadne.
uniform sampler2D shell : source_color, filter_linear_mipmap;
uniform sampler2D crack_lines : filter_linear;
uniform vec3 cracks = vec3(0.0);
uniform float hole = 0.0;

varying vec3 toward;

void vertex() {
	toward = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 lines = texture(crack_lines, UV);
	if (hole > 0.5 && lines.a > 0.5) {
		discard;
	}
	vec3 color = texture(shell, UV).rgb;
	float light = dot(toward, normalize(vec3(-0.45, 0.8, 0.5)));
	color *= mix(vec3(0.66, 0.56, 0.5), vec3(1.04), smoothstep(-0.7, 0.75, light));
	float crack = max(max(lines.r * cracks.r, lines.g * cracks.g), lines.b * cracks.b);
	float edge = hole * smoothstep(0.02, 0.4, lines.a);
	color = mix(color, vec3(0.27, 0.16, 0.09), max(crack, edge));
	// Obrys jako u malovaných věcí kolem.
	float rim = abs(dot(NORMAL, VIEW));
	color = mix(vec3(0.29, 0.16, 0.08), color, smoothstep(0.16, 0.3, rim));
	ALBEDO = FRONT_FACING ? color : vec3(0.93, 0.84, 0.72) * mix(0.72, 1.0, UV.y);
}
