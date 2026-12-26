shader_type spatial;
// Рельеф: 4 слоя по цвету вершин (r — тропа, g — скала, b — дорога), лужи и снег.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float road_scale = 0.4;
global uniform float snow;
global uniform float wet;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; vec3 nz = texture(noise, p * 0.06).rgb; float n2 = texture(noise, p * 0.31).g;
	vec3 c = texture(base_tex, p * 0.33).rgb * (0.72 + 0.56 * nz.r);
	vec3 nm = texture(base_n, p * 0.33).rgb;
	float w = smoothstep(0.35, 0.62, COLOR.r + (n2 - 0.5) * 0.5); c = mix(c, texture(path_tex, p * 0.3).rgb, w);
	w = smoothstep(0.35, 0.6, COLOR.g + (nz.g - 0.5) * 0.4); c = mix(c, texture(rock_tex, p * 0.22 + wp.y * 0.1).rgb, w);
	float road = smoothstep(0.44, 0.56, COLOR.b + (n2 - 0.5) * 0.12); c = mix(c, texture(road_tex, p * road_scale).rgb, road); nm = mix(nm, texture(road_n, p * road_scale).rgb, road);
	float up = clamp(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y, 0.0, 1.0);
	float puddle = wet * smoothstep(0.56, 0.64, nz.b * 0.55 + nz.r * 0.45 + road * 0.03) * step(0.95, up) * (0.25 + 0.75 * max(road, COLOR.r));
	c *= 1.0 - 0.38 * wet; c = mix(c, c * 0.45, puddle);
	float s = snow * smoothstep(0.35, 0.75, up + (n2 - 0.5) * 0.4) * (1.0 - 0.45 * max(road, COLOR.r * 0.8) * step(0.45, nz.g)); c = mix(c, texture(snow_tex, p * 0.25).rgb, clamp(s, 0.0, 1.0));
	ALBEDO = c; NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), max(puddle, s * 0.8)); NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(mix(0.95, 0.6, wet * (0.4 + 0.6 * road)), 0.04, puddle); SPECULAR = mix(0.25, 0.7, puddle);
}
