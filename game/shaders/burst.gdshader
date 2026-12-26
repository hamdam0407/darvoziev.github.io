shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(0.6, 0.85, 1.0);
uniform float fade = 1.0;
void fragment() { float r = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0); ALBEDO = color * (r * 1.6 + 0.08) * fade; ALPHA = clamp((r + 0.1) * fade, 0.0, 1.0); }
