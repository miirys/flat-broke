shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float open = 0.0;
uniform float tear = 0.0;
uniform vec2 from = vec2(0.5);
uniform float px = 3.0;

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 at = SCREEN_UV * res;
	// slabs of screen slide while it changes over
	float slab = floor(at.y / (px * 10.0));
	float r = fract(sin(slab * 91.3) * 4371.7);
	at.x += (r - 0.5) * tear * res.x * 0.16 * step(0.35, r);
	vec2 cell = floor(at / px);
	vec2 uv = (cell + 0.5) * px / res;
	vec2 d = (uv - from) * vec2(res.x / res.y, 1.0);
	float edge = open * 2.3 - length(d) + (r - 0.5) * 0.16;
	if (edge < 0.0 && tear < 0.01) {
		discard;
	}
	vec3 c = texture(screen, edge < 0.0 ? at / res : uv).rgb;
	if (tear > 0.01) {
		float o = tear * 0.012;
		c.r = texture(screen, uv + vec2(o, 0.0)).r;
		c.b = texture(screen, uv - vec2(o, 0.0)).b;
		if (abs(edge) < 0.02) {
			c = vec3(1.0, 0.86, 0.6);
		}
	}
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(g), c, 1.12);
	COLOR = vec4(c, 1.0);
}
