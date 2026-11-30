shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform float frames = 4.0;
uniform float fps = 9.0;
uniform float px = 96.0;
uniform vec2 tile = vec2(1.0, 1.5);
uniform vec2 speed = vec2(0.42, -1.7);
uniform vec4 tint : source_color = vec4(1.0);
uniform float phase = 0.0;

void fragment() {
	vec2 p = fract(UV * tile + speed * TIME + vec2(phase, phase * 0.63));
	vec2 cell = (floor(p * px) + 0.5) / px;
	float f = floor(mod(TIME * fps + phase * frames, frames));
	vec2 uv = vec2((f + cell.x) / frames, cell.y);
	vec4 c = texture(tex, uv) * tint;
	if (c.a < 0.04) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
