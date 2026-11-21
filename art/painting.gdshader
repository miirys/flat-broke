shader_type spatial;
render_mode unshaded;

void fragment() {
	vec2 p = floor(UV * vec2(29.0, 36.0));
	vec2 u = p / vec2(29.0, 36.0);
	vec3 c = mix(vec3(0.36, 0.5, 0.6), vec3(0.62, 0.74, 0.82), step(0.3, u.y));
	c = mix(c, vec3(0.2, 0.36, 0.24), step(0.66 + 0.03 * sin(p.x * 0.7), u.y));
	float drop = step(0.93, fract(sin(p.x * 91.7 + floor(p.y / 4.0) * 17.3) * 431.2));
	c = mix(c, vec3(0.85, 0.93, 1.0), drop * 0.7);
	vec2 e = min(u, 1.0 - u);
	if (min(e.x * 29.0, e.y * 36.0) < 1.6) {
		c = vec3(0.36, 0.22, 0.12);
	}
	ALBEDO = pow(c, vec3(2.2));
}
