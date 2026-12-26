shader_type spatial;
// Кожа: имитация подповерхностного рассеивания (мягкий красноватый переход света в тень).
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D norm : hint_normal, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cold = 0.0;   // бледность вампира
uniform float wet = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb * tint;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(l) * vec3(0.95, 0.96, 1.0), cold * 0.5);
	ALBEDO = c;
	NORMAL_MAP = texture(norm, UV).rgb; NORMAL_MAP_DEPTH = 0.55;
	ROUGHNESS = mix(0.52, 0.28, wet); SPECULAR = 0.42;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * 0.05;
}
void light() {
	float n = dot(NORMAL, LIGHT);
	vec3 w = vec3(0.45, 0.2, 0.14) * (1.0 - cold * 0.6);
	vec3 d = clamp((vec3(n) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), mix(22.0, 70.0, 1.0 - ROUGHNESS)) * 0.10 * step(0.0, n);
	SPECULAR_LIGHT += s * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
