shader_type spatial;
// Мокрая улица: асфальт с разметкой, тротуарная плитка, лужи и настоящее зеркальное отражение (кадр зеркальной камеры — scripts/world/mirror.gd).
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D road_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D walk_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirror_k = 0.0;
uniform vec3 sky_tint : source_color = vec3(0.08, 0.1, 0.12);
global uniform float wet;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float band(float x, float c, float w) { return 1.0 - smoothstep(w, w + 0.05, abs(x - c)); }
void fragment() {
	vec2 p = wp.xz; vec3 nz = texture(noise, p * 0.045).rgb; float fine = texture(noise, p * 0.37).g;
	// две улицы крест-накрест, остальное — тротуар
	float ns = 1.0 - smoothstep(7.0, 7.12, abs(p.x)); float we = 1.0 - smoothstep(6.0, 6.12, abs(p.y + 1.0)); float road = max(ns, we); float cross_ = ns * we;
	float curb = max(band(abs(p.x), 7.2, 0.13) * (1.0 - we), band(abs(p.y + 1.0), 6.2, 0.13) * (1.0 - ns));
	vec3 a = texture(road_tex, p * 0.25).rgb; vec3 w = texture(walk_tex, p * 0.5).rgb; vec3 nm = mix(texture(walk_n, p * 0.5).rgb, texture(road_n, p * 0.25).rgb, road);
	vec3 c = mix(w * 0.62, a * 0.5, road) * (0.75 + 0.5 * nz.r); c = mix(c, vec3(0.30, 0.30, 0.29) * (0.7 + 0.4 * fine), curb);
	float paint = ns * (1.0 - we) * (band(p.x, 0.0, 0.07) * step(0.45, fract(p.y / 5.0)) + band(abs(p.x), 6.5, 0.07)) + we * (1.0 - ns) * (band(p.y, -1.0, 0.07) * step(0.45, fract(p.x / 5.0)) + band(abs(p.y + 1.0), 5.5, 0.07));
	paint += ns * (1.0 - we) * step(0.5, fract(p.x / 1.1)) * band(abs(p.y + 1.0), 8.6, 1.3) + we * (1.0 - ns) * step(0.5, fract(p.y / 1.1)) * band(abs(p.x), 9.6, 1.3);
	c = mix(c, vec3(0.62, 0.60, 0.52), clamp(paint, 0.0, 1.0) * smoothstep(0.25, 0.6, fine + nz.g * 0.35) * 0.8);
	float h = nz.b * 0.6 + nz.r * 0.4; float gutter = max(band(abs(p.x), 6.3, 0.9) * ns, band(abs(p.y + 1.0), 5.3, 0.8) * we) * 0.07;
	float puddle = wet * smoothstep(0.50, 0.60, h + gutter - fine * 0.05); float film = wet * (0.35 + 0.35 * road);
	c *= 1.0 - 0.45 * wet; c = mix(c, c * 0.4, puddle);
	float cosv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float f = 0.05 + 0.95 * pow(1.0 - cosv, 4.0);
	vec2 d = (nm.xy - 0.5) * mix(0.10, 0.012, puddle) + (vec2(texture(noise, p * 0.9 + TIME * 0.03).r, texture(noise, p * 0.9 - TIME * 0.025).g) - 0.5) * 0.012;
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + d; float s = mix(0.055, 0.004, puddle) ; vec3 r = vec3(0.0);
	for (int i = 0; i < 5; i++) r += texture(mirror, clamp(uv + vec2(d.x * 0.5, 1.0) * s * (float(i) - 2.0), 0.002, 0.998)).rgb * 0.2;
	r = mix(sky_tint, r, mirror_k);
	ALBEDO = c; NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), puddle * 0.95); NORMAL_MAP_DEPTH = 1.0;
	EMISSION = r * mix(film * 0.55, 0.95, puddle) * clamp(f * 1.7 + 0.10, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.92, 0.34, film), 0.06, puddle); SPECULAR = 0.5;
}
