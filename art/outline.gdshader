shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

global uniform float flatness;
uniform vec4 ink : source_color = vec4(0.06, 0.04, 0.09, 1.0);

void vertex() {
	float w = mix(0.012, 0.045, flatness);
	VERTEX += normalize(NORMAL) * w / length(MODEL_MATRIX[0]);
}

void fragment() {
	ALBEDO = ink.rgb;
}
