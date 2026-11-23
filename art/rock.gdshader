shader_type spatial;
render_mode specular_disabled;

uniform sampler2D side : source_color, filter_nearest, repeat_enable;
uniform sampler2D side_n : filter_nearest, repeat_enable;
uniform sampler2D top : source_color, filter_nearest, repeat_enable;
uniform sampler2D top_n : filter_nearest, repeat_enable;
uniform float dark = 1.0;

varying vec3 w;
varying vec3 wn;
varying float grain;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(wn);
	vec2 p;
	vec3 t;
	vec3 b = vec3(0.0, 1.0, 0.0);
	bool up = a.y > 0.6;
	if (up) {
		p = w.xz;
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		p = vec2(-w.z * sign(wn.x), -w.y);
		t = vec3(0.0, 0.0, -sign(wn.x));
	} else {
		p = vec2(w.x * sign(wn.z), -w.y);
		t = vec3(sign(wn.z), 0.0, 0.0);
	}
	p *= 24.0;
	vec3 n;
	if (up) {
		vec2 uv = p / vec2(textureSize(top, 0));
		ALBEDO = texture(top, uv).rgb;
		n = texture(top_n, uv).rgb;
	} else {
		vec2 uv = p / vec2(textureSize(side, 0));
		ALBEDO = texture(side, uv).rgb;
		n = texture(side_n, uv).rgb;
	}
	n = n * 2.0 - 1.0;
	vec3 nn = normalize(t * n.x + b * n.y + wn * n.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO *= dark;
	grain = fract(sin(dot(floor(p / 2.0), vec2(12.9898, 78.233))) * 43758.5453);
}

// lamps land in steps, one pixel of the texture at a time
void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) {
		l = floor(l * 7.0 + 0.3 + grain * 0.55) / 7.0;
		float v = max(dot(ALBEDO, vec3(0.3, 0.55, 0.15)), 0.004);
		vec3 want = mix(ALBEDO, vec3(v) * 1.9, 0.85);
		DIFFUSE_LIGHT += l * LIGHT_COLOR * want / max(ALBEDO, vec3(0.004));
	} else {
		DIFFUSE_LIGHT += l * LIGHT_COLOR;
	}
}
