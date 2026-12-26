shader_type spatial;
// Хвоя, листва, трава: ветер, просвет и снежный покров.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float sway = 1.0;
uniform float tint = 1.0;
global uniform float wind;
global uniform float snow;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sway * (0.35 + wind) * clamp(VERTEX.y * 0.12 + length(VERTEX.xz) * 0.12, 0.0, 1.0);
	VERTEX.x += (sin(TIME * 1.3 + w.x * 0.4 + w.z * 0.3) + 0.4 * sin(TIME * 3.7 + w.z * 1.7)) * 0.09 * a;
	VERTEX.z += cos(TIME * 1.1 + w.z * 0.5) * 0.07 * a;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 px = fwidth(UV) * 512.0;
	if (t.a * (1.0 + 0.35 * max(0.0, log2(max(max(px.x, px.y), 1.0)))) < 0.4) discard;
	// ветки у самой камеры растворяются
	float near = clamp((-VERTEX.z - 0.5) / 1.6, 0.0, 1.0); if (near < 1.0 && fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) > near) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = t.rgb * COLOR.rgb * 1.25 * tint;
	ALBEDO = mix(c, vec3(0.78, 0.84, 0.92) * COLOR.rgb, snow * smoothstep(0.25, 0.8, abs(n.y)) * 0.85);
	ROUGHNESS = 1.0;
	BACKLIGHT = c * 0.35;
}
