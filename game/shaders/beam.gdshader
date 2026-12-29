shader_type spatial;
// Объёмный луч фонаря: конус, плотный у лампы и тающий к земле и краям
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 1.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float e = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6); float h = 1.0 - UV.y * 2.0; float m = 0.6 + 0.6 * texture(noise, wp.xy * 0.12 + vec2(TIME * 0.02, TIME * 0.035)).r;
	ALBEDO = COLOR.rgb * e * pow(clamp(h, 0.0, 1.0), 1.5) * m * 0.28 * power * smoothstep(0.5, 3.0, -VERTEX.z);
}
