shader_type spatial;
// Волосы-карточки: анизотропный блик Кадзия — Кея, отсечение по альфе.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.3, 0.17, 0.09);
uniform float cut = 0.42;
uniform float snow = 0.0;
varying vec3 tang;
void vertex() { tang = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 px = fwidth(UV) * 512.0;
	float a = t.a * (1.0 + 0.45 * max(0.0, log2(max(max(px.x, px.y), 1.0))));
	if (a < cut) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = color * COLOR.rgb * (0.25 + 0.85 * t.r);
	ROUGHNESS = 0.48; SPECULAR = 0.35;
	NORMAL = normalize(NORMAL + tang * (t.r - 0.6) * 0.35);
	BACKLIGHT = color * 0.12;
}
