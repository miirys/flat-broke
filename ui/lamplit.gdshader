shader_type canvas_item;

// stone is too blue to take an orange light normally
void light() {
	float l = max(0.0, dot(NORMAL, LIGHT_DIRECTION));
	float v = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
	vec3 want = mix(COLOR.rgb, vec3(v) * 1.9, 0.8);
	LIGHT = vec4(LIGHT_COLOR.rgb * want * l * LIGHT_ENERGY, LIGHT_COLOR.a);
}
