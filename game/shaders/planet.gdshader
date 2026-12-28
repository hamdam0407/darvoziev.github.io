shader_type spatial;
// Планета в иллюминаторе: океан, материки, облака, ночная сторона, атмосфера.
render_mode unshaded, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 light_dir = vec3(-0.7, 0.45, 0.55);
varying vec3 on;
void vertex() { on = NORMAL; }
void fragment() {
	vec2 u = vec2(atan(on.x, on.z) / 6.2832 * 2.0 + TIME * 0.0006, on.y * 0.6); float h = texture(noise, u * 1.0).r * 0.6 + texture(noise, u * 3.1).g * 0.28 + texture(noise, u * 9.0).b * 0.12;
	vec3 c = mix(vec3(0.015, 0.06, 0.16), mix(vec3(0.10, 0.17, 0.07), vec3(0.34, 0.27, 0.17), smoothstep(0.55, 0.68, h)), smoothstep(0.50, 0.525, h)); c = mix(c, vec3(0.85), smoothstep(0.75, 0.92, abs(on.y) + h * 0.12));
	float cl = smoothstep(0.50, 0.70, texture(noise, u * 1.7 + vec2(TIME * 0.0009, 0.3)).g * 0.6 + texture(noise, u * 5.0).r * 0.4); c = mix(c, vec3(0.9), cl * 0.8);
	float l = dot(normalize(on), normalize(light_dir)); float day = smoothstep(-0.08, 0.35, l); float lights = step(0.63, texture(noise, u * 24.0).g) * smoothstep(0.52, 0.56, h) * (1.0 - day);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); ALBEDO = c * (0.02 + day * 1.05) + vec3(1.0, 0.7, 0.35) * lights * 0.35 + vec3(0.25, 0.55, 1.0) * rim * (0.12 + 1.1 * day);
}
