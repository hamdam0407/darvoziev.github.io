shader_type spatial;
// Текучая лава: два слоя, пульсация трещин.
render_mode unshaded, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float n = texture(noise, p * 0.02 + TIME * 0.006).r; vec2 w = vec2(n, texture(noise, p * 0.017 - TIME * 0.005).g) * 0.35;
	vec3 a = texture(tex, p * 0.11 + w + vec2(TIME * 0.012, 0.0)).rgb; vec3 b = texture(tex, p * 0.05 - w * 0.6 - vec2(0.0, TIME * 0.007)).rgb;
	float glow = 0.75 + 0.35 * sin(TIME * 0.7 + n * 9.0); ALBEDO = max(a, b * 0.75) * (0.9 + glow * 0.7) + vec3(0.10, 0.018, 0.0) * glow;
}
