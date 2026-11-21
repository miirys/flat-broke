shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.6, 1.0);
instance uniform float age = 0.0;
instance uniform float turn = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x) + turn;
	float s = floor(age * 5.0) / 5.0;
	float spike = 0.42 + 0.5 * pow(abs(cos(a * 4.0)), 3.0) + 0.1 * cos(a * 11.0);
	float r = length(p) / spike;
	if (r > 0.45 + s * 0.75 || r < s * 1.15 - 0.12) {
		discard;
	}
	ALBEDO = mix(vec3(1.0), tint.rgb, step(0.3 + s * 0.4, r));
}
