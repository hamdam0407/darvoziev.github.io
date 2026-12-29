shader_type spatial;
// Ореол вокруг лампы: всегда лицом к камере, гаснет вблизи. Все лампы мира — одна отрисовка.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 1.0;
varying float near_;
void vertex() {
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0); float s = length(MODEL_MATRIX[0].xyz); near_ = smoothstep(1.0, 5.0, -c.z);
	MODELVIEW_MATRIX = mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), c);
}
void fragment() { float d = length(UV - 0.5) * 2.0; float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.4) * 0.5 + pow(clamp(1.0 - d * 3.5, 0.0, 1.0), 2.0) * 0.7; ALBEDO = COLOR.rgb * a * near_ * power; }
