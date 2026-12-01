shader_type canvas_item;
render_mode blend_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float grey = 0.0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(c, vec3(y), grey), 1.0);
}
