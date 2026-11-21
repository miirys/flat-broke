shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float open = 0.0;
uniform vec2 from = vec2(0.5);
uniform float lines = 216.0;

const float D[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float px = max(1.0, floor(res.y / lines + 0.5));
	vec2 cell = floor(SCREEN_UV * res / px);
	vec2 uv = (cell + 0.5) * px / res;
	vec2 d = (uv - from) * vec2(res.x / res.y, 1.0);
	float edge = open * 2.2 - length(d);
	if (edge < 0.0) {
		discard;
	}
	vec3 c = texture(screen, uv).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 1.25);
	ivec2 q = ivec2(mod(cell, 4.0));
	float n = (D[q.y * 4 + q.x] + 0.5) / 16.0 - 0.5;
	c = floor(c * 13.0 + n * 0.55 + 0.5) / 13.0;
	if (edge < 0.035 && open < 1.0) {
		c = vec3(1.0);
	}
	COLOR = vec4(c, 1.0);
}
