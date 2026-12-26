shader_type sky;
// Небо: градиент, слоистые облака, луна и звёзды.
uniform vec3 top : source_color = vec3(0.1, 0.14, 0.2);
uniform vec3 horizon : source_color = vec3(0.35, 0.4, 0.46);
uniform vec3 cloud : source_color = vec3(0.4, 0.44, 0.5);
uniform float cover = 0.7;
uniform float stars = 0.0;
uniform float moon = 0.0;
uniform vec3 moon_dir = vec3(0.3, 0.5, -0.8);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void sky() {
	vec3 d = EYEDIR; float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.25);
		if (stars > 0.0) { vec2 q = vec2(atan(d.x, d.z) * 46.0, asin(d.y) * 60.0); vec2 g = floor(q); float r = fract(sin(dot(g, vec2(12.98, 78.2))) * 43758.5); vec2 o = vec2(fract(r * 91.7), fract(r * 37.3)) * 0.6 + 0.2; c += stars * step(0.9, r) * fract(r * 173.0) * (0.7 + 0.3 * sin(TIME * 2.0 + r * 900.0)) * smoothstep(0.075, 0.02, length((fract(q) - o) * vec2(max(cos(asin(d.y)), 0.2), 1.0))) * smoothstep(0.05, 0.3, h); }
		float m = distance(d, normalize(moon_dir)); c += moon * (vec3(0.95, 0.96, 1.0) * smoothstep(0.052, 0.047, m) * (0.8 + 0.3 * texture(noise, (d.xy - moon_dir.xy) * 6.0).r) + vec3(0.25, 0.32, 0.45) * exp(-m * 5.0));
		float n = texture(noise, uv * 0.10 + TIME * 0.0012).r * 0.6 + texture(noise, uv * 0.27 - TIME * 0.002).g * 0.4;
		float k = smoothstep(1.0 - cover - 0.22, 1.0 - cover + 0.22, n) * smoothstep(0.0, 0.16, h); c = mix(c, cloud * (0.75 + 0.6 * n), k * 0.92);
	}
	COLOR = c;
}
