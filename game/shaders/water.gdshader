shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D wn : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.02, 0.05, 0.06);
uniform vec2 flow = vec2(0.05, 0.12);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = texture(wn, wp.xz * 0.14 + flow * TIME).rgb; vec3 b = texture(wn, wp.xz * 0.31 - flow.yx * TIME * 0.6).rgb;
	NORMAL_MAP = normalize(a + b - vec3(0.0)) * 0.5 + 0.25; NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), (a + b) * 0.5, 0.8);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep, vec3(0.22, 0.28, 0.32), f); ROUGHNESS = 0.07; SPECULAR = 0.7; ALPHA = 0.9;
}
