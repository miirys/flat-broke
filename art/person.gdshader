shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_nearest;
instance uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
instance uniform float flip = 1.0;
instance uniform float flash = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float spin = 0.0;
instance uniform vec2 stretch = vec2(1.0);
instance uniform float upright = 1.0;

void vertex() {
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 u = mix(INV_VIEW_MATRIX[1].xyz, vec3(0.0, 1.0, 0.0), upright);
	float c = cos(spin);
	float s = sin(spin);
	vec2 v = VERTEX.xy * stretch;
	v = vec2(v.x * c - v.y * s, v.x * s + v.y * c);
	vec3 at = MODEL_MATRIX[3].xyz + (r * v.x + u * v.y) * length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	VERTEX = at;
	NORMAL = INV_VIEW_MATRIX[2].xyz;
}

void fragment() {
	vec2 uv = UV;
	if (flip < 0.0) {
		uv.x = 1.0 - uv.x;
	}
	vec4 c = texture(tex, cell.xy + uv * cell.zw);
	if (c.a < 0.5) {
		discard;
	}
	vec3 k = c.rgb * tint.rgb;
	ALBEDO = k;
	EMISSION = mix(k * 0.42, vec3(1.0, 0.95, 0.85), flash);
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += floor(ATTENUATION * 4.0 + 0.5) / 4.0 * LIGHT_COLOR * 0.42;
	}
}
