shader_type spatial;
// Прозрачный зеркальный слой поверх гладкого пола (станция, лаборатория, Перекрёсток)
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float mirror_k = 0.0;
uniform float power = 0.5;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.13).r; float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec3 r = vec3(0.0);
	for (int i = 0; i < 4; i++) r += texture(mirror, clamp(uv + vec2(0.0, 0.012 + 0.02 * n) * (float(i) - 1.5), 0.002, 0.998)).rgb * 0.25;
	ALBEDO = r * mirror_k * power * (0.10 + 0.9 * f) * (0.55 + 0.6 * n);
}
