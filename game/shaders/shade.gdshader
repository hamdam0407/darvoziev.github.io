shader_type spatial;
// Порождение Мглы: рваный дымный силуэт с холодной кромкой и растворением.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float dissolve = 0.0;
uniform vec3 edge : source_color = vec3(0.35, 0.75, 1.0);
uniform vec3 base : source_color = vec3(0.02, 0.025, 0.035);
uniform float rag = 1.0;
instance uniform float hurt = 0.0;
varying vec3 wp;
void vertex() {
	wp = VERTEX;
	float low = clamp(1.2 - VERTEX.y, 0.0, 1.2) * rag;
	VERTEX.x += sin(TIME * 2.6 + VERTEX.y * 7.0 + VERTEX.z * 5.0) * 0.045 * low;
	VERTEX.z += cos(TIME * 2.1 + VERTEX.y * 6.0) * 0.045 * low;
}
void fragment() {
	float n = texture(noise, wp.xy * 0.9 + vec2(0.0, TIME * 0.07)).r * 0.6 + texture(noise, wp.zy * 1.9 - vec2(TIME * 0.05, 0.0)).g * 0.4;
	float k = n - (0.18 + clamp(0.9 - wp.y, 0.0, 1.0) * 0.36) * rag - dissolve * 1.1 + 0.05;
	if (k < 0.0) discard;
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.5);
	ALBEDO = base;
	EMISSION = edge * (rim * 0.55 + smoothstep(0.06, 0.0, k) * (0.8 + dissolve * 4.0)) + vec3(1.0, 0.5, 0.3) * hurt;
}
