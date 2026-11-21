shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

instance uniform float left = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 e = step(vec2(0.03, 0.2), UV) * step(UV, vec2(0.97, 0.8));
	vec3 c = UV.x < left ? mix(vec3(0.55, 0.02, 0.05), vec3(0.85, 0.12, 0.1), step(UV.y, 0.5)) : vec3(0.05, 0.02, 0.06);
	ALBEDO = mix(vec3(0.01, 0.005, 0.02), c, e.x * e.y);
}
