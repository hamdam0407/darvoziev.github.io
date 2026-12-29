class_name Weather
extends Node3D
## Время суток и погода: небо, свет, туман, дождь, снег, гроза.
const P := {
	dusk_rain = {top = "#1b2430", hor = "#58616b", cloud = "#49525c", cover = .85, sun = "#a9b6c8", se = .55, pitch = -28, amb = "#7688a0", ae = .75, fog = "#46505b", fd = .016, rain = 1.0, wet = 1.0, wind = .5, exp = 1.05},
	day = {top = "#4a5c70", hor = "#a3adb4", cloud = "#9aa4ab", cover = .8, sun = "#e6e4d8", se = .95, pitch = -48, amb = "#93a3b4", ae = .85, fog = "#8d999f", fd = .007, rain = 0.0, wet = .55, wind = .3, exp = 1.0},
	day_rain = {top = "#3a4652", hor = "#7f8a92", cloud = "#737e86", cover = .95, sun = "#c4ccd2", se = .6, pitch = -50, amb = "#8797a6", ae = .85, fog = "#717d85", fd = .013, rain = .8, wet = 1.0, wind = .5, exp = 1.0},
	dusk = {top = "#1d2436", hor = "#8a5f52", cloud = "#5c4a50", cover = .62, sun = "#ff9d62", se = .8, pitch = -12, amb = "#6a7090", ae = .65, fog = "#5d5259", fd = .010, rain = 0.0, wet = .5, wind = .25, exp = 1.1},
	night = {top = "#070b14", hor = "#1c2838", cloud = "#1a2330", cover = .6, sun = "#8fb0e6", se = .8, pitch = -42, amb = "#5a76a4", ae = 1.0, fog = "#1c2a3e", fd = .016, rain = 0.0, wet = .6, wind = .3, exp = 1.65, stars = .7, moon = 1.0, dark = true},
	night_rain = {top = "#05080e", hor = "#151e2a", cloud = "#151c26", cover = .95, sun = "#7f9cc8", se = .55, pitch = -45, amb = "#566f94", ae = 1.0, fog = "#18242f", fd = .02, rain = 1.0, wet = 1.0, wind = .8, exp = 1.65, dark = true, storm = true},
	snow_day = {top = "#7e8c9c", hor = "#c0c8d0", cloud = "#b4bdc6", cover = .9, sun = "#dfe8f4", se = .7, pitch = -40, amb = "#a8b6c8", ae = .85, fog = "#b0bac4", fd = .015, rain = 0.0, snow = 1.0, wet = .1, wind = .35, exp = .92, ground = 1.0},
	snow_night = {top = "#0a101c", hor = "#2b3a50", cloud = "#26324a", cover = .55, sun = "#a3c0f0", se = .6, pitch = -40, amb = "#6a84b0", ae = .85, fog = "#22304a", fd = .018, snow = .8, wet = .1, wind = .35, exp = 1.15, stars = .8, moon = 1.0, dark = true, ground = 1.0},
	mist = {top = "#0c1420", hor = "#34485a", cloud = "#2b3c4c", cover = .8, sun = "#9fd0e8", se = .4, pitch = -55, amb = "#6088a0", ae = .9, fog = "#2c4252", fd = .04, wet = .7, wind = .6, exp = 1.2, dark = true, moon = .5},
	dawn = {top = "#54709a", hor = "#f0b98a", cloud = "#d99a86", cover = .5, sun = "#ffd2a0", se = 1.25, pitch = -14, amb = "#8f98b8", ae = .8, fog = "#c49c8c", fd = .007, wet = .4, wind = .2, exp = 1.05},
	# --- миры Разлома: день, вечер, ночь и ненастье для каждого ---
	r_city_night = {top = "#04080c", hor = "#2c3a3a", cloud = "#1a2628", cover = .8, sun = "#a8c0d0", se = .4, pitch = -48, amb = "#5c7078", ae = .75, fog = "#33453f", fd = .022, rain = 0.35, wet = 1.0, wind = .3, exp = 1.25, stars = .1, dark = true},
	r_city_rain = {top = "#04070a", hor = "#222e34", cloud = "#121a1e", cover = .95, sun = "#90a8c0", se = .35, pitch = -52, amb = "#526670", ae = .75, fog = "#26343a", fd = .030, rain = 1.0, wet = 1.0, wind = .7, exp = 1.3, dark = true, storm = true},
	r_city_dawn = {top = "#3a3a72", hor = "#f08a78", cloud = "#b0608a", cover = .55, sun = "#ffb088", se = 1.0, pitch = -16, amb = "#8c80b4", ae = .85, fog = "#9a6484", fd = .008, wet = .6, wind = .2, exp = 1.08, dark = true},
	r_king_dusk = {top = "#2a3050", hor = "#e08a50", cloud = "#8a5a58", cover = .6, sun = "#ffa860", se = 1.25, pitch = -15, amb = "#7c80a4", ae = .75, fog = "#80624e", fd = .008, wet = .2, wind = .4, exp = 1.05, dark = true},
	r_king_storm = {top = "#161c26", hor = "#4e5a62", cloud = "#39434c", cover = .97, sun = "#a8b8c8", se = .55, pitch = -40, amb = "#6e8094", ae = .85, fog = "#46525c", fd = .017, rain = .9, wet = 1.0, wind = 1.0, exp = 1.1, dark = true, storm = true},
	r_king_night = {top = "#060a16", hor = "#22304a", cloud = "#1a2436", cover = .4, sun = "#9cb8ee", se = .85, pitch = -38, amb = "#5c74a4", ae = .95, fog = "#1e2c44", fd = .012, wet = .2, wind = .3, exp = 1.5, stars = .9, moon = 1.0, dark = true},
	r_wood_glow = {top = "#0c1a30", hor = "#28566e", cloud = "#23425c", cover = .5, sun = "#8fd8e8", se = .75, pitch = -52, amb = "#6c88b0", ae = .95, fog = "#1a3c50", fd = .010, wet = .5, wind = .25, exp = 1.35, stars = .9, moon = .8, dark = true},
	r_wood_day = {top = "#4a88b0", hor = "#c8e0b8", cloud = "#d8e8d8", cover = .4, sun = "#fff0c0", se = 1.35, pitch = -52, amb = "#84a89c", ae = .8, fog = "#9cc4a8", fd = .008, wet = .2, wind = .3, exp = .98},
	r_wood_mist = {top = "#24304a", hor = "#7a78a8", cloud = "#5c5a88", cover = .8, sun = "#d0b8f0", se = .6, pitch = -30, amb = "#7c80b0", ae = .9, fog = "#6a6898", fd = .034, wet = .7, wind = .5, exp = 1.12, dark = true},
	r_ice_day = {top = "#3a74b4", hor = "#c4dcf0", cloud = "#e4eef8", cover = .35, sun = "#fff2dc", se = 1.25, pitch = -32, amb = "#9ab8dc", ae = .75, fog = "#bcd4ea", fd = .006, wet = 0.0, wind = .4, exp = .88},
	r_ice_storm = {top = "#6c7c90", hor = "#aab8c8", cloud = "#9caabc", cover = .98, sun = "#d4e0f0", se = .5, pitch = -40, amb = "#9cb0c8", ae = .85, fog = "#a4b4c6", fd = .034, snow = 1.0, wet = 0.0, wind = 1.0, exp = .92, dark = true},
	r_ice_aurora = {top = "#081226", hor = "#1c5a6a", cloud = "#2a8a7a", cover = .32, sun = "#a8d8f0", se = .7, pitch = -42, amb = "#5a90b0", ae = .9, fog = "#1c4058", fd = .010, snow = .3, wet = 0.0, wind = .3, exp = 1.25, stars = 1.0, moon = 1.0, dark = true},
	r_lava_glow = {top = "#1a0c10", hor = "#8a4024", cloud = "#3a2424", cover = .85, sun = "#ffc090", se = 1.1, pitch = -34, amb = "#8c7478", ae = .85, fog = "#4a2c24", fd = .009, wet = 0.0, wind = .5, exp = 1.2, dark = true, ash = 1.0},
	r_lava_storm = {top = "#0c0a14", hor = "#6a2c1c", cloud = "#2a2028", cover = 1.0, sun = "#ffc09a", se = .85, pitch = -40, amb = "#7a6a78", ae = .9, fog = "#2c1c1e", fd = .014, wet = 0.0, wind = .9, exp = 1.35, dark = true, ash = 2.0, storm = true},
	r_temple_day = {top = "#3a78b8", hor = "#f0d8a8", cloud = "#f4e8d0", cover = .25, sun = "#fff0cc", se = 1.45, pitch = -46, amb = "#a8a8b0", ae = .7, fog = "#e0c898", fd = .005, wet = 0.0, wind = .3, exp = .88},
	r_temple_sand = {top = "#8a6a44", hor = "#d8a868", cloud = "#c09460", cover = .95, sun = "#ffd090", se = .75, pitch = -40, amb = "#b89874", ae = .8, fog = "#c89c64", fd = .032, wet = 0.0, wind = 1.0, exp = .95, dust = 1.0, dark = true},
	r_temple_night = {top = "#060818", hor = "#3a3058", cloud = "#2a2444", cover = .2, sun = "#a8b4f0", se = .9, pitch = -40, amb = "#6c70a8", ae = .9, fog = "#2c2848", fd = .007, wet = 0.0, wind = .2, exp = 1.35, stars = 1.0, moon = 1.0, dark = true},
	r_space = {top = "#010206", hor = "#060a18", cloud = "#141034", cover = .3, sun = "#fff4e4", se = 1.1, pitch = -42, amb = "#7c8cb4", ae = .8, fog = "#0a1020", fd = .002, wet = 0.0, wind = 0.0, exp = 1.1, stars = 1.6, dark = true},
	r_space_red = {top = "#080206", hor = "#200a14", cloud = "#3c1024", cover = .4, sun = "#ffb09a", se = 1.0, pitch = -30, amb = "#a07484", ae = .8, fog = "#1c0a12", fd = .003, wet = 0.0, wind = 0.0, exp = 1.1, stars = 1.6, dark = true},
	r_hub = {top = "#0a0a24", hor = "#4a3a80", cloud = "#5a4a9c", cover = .55, sun = "#ffe0c0", se = 1.15, pitch = -34, amb = "#8480b8", ae = .75, fog = "#3c3468", fd = .006, wet = 0.0, wind = .2, exp = 1.1, stars = 1.4, dark = true},
}
var env: WorldEnvironment
var sun: DirectionalLight3D
var drops: CPUParticles3D
var flakes: CPUParticles3D
var motes: CPUParticles3D
var cur := {}
var _bolt := 8.0

static func indoor_env(amb: Color, energy: float, fog: Color, dens := 0.0) -> Environment:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = fog * 0.4; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = amb; e.ambient_light_energy = energy; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.2; e.tonemap_white = 5.0
	if dens > 0.0: e.fog_enabled = true; e.fog_light_color = fog; e.fog_density = dens
	return e

func setup(n: String, indoor: bool) -> void:
	cur = P.get(n, P.day); env = WorldEnvironment.new(); add_child(env)
	RenderingServer.global_shader_parameter_set("wet", 0.0 if indoor else float(cur.wet)); RenderingServer.global_shader_parameter_set("snow", 0.0 if indoor else float(cur.get("ground", 0.0))); RenderingServer.global_shader_parameter_set("wind", 0.0 if indoor else float(cur.wind))
	if indoor: return
	var e := Environment.new(); var sk := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.set_shader_parameter("noise", load("res://art/textures/noise.png")); m.set_shader_parameter("top", Color(cur.top)); m.set_shader_parameter("horizon", Color(cur.hor)); m.set_shader_parameter("cloud", Color(cur.cloud)); m.set_shader_parameter("cover", cur.cover); m.set_shader_parameter("stars", cur.get("stars", 0.0)); m.set_shader_parameter("moon", cur.get("moon", 0.0))
	sk.sky_material = m; sk.radiance_size = Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL; e.background_mode = Environment.BG_SKY; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(cur.amb); e.ambient_light_energy = cur.ae; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = cur.exp; e.tonemap_white = 3.0; e.fog_enabled = true; e.fog_light_color = Color(cur.fog); e.fog_density = cur.fd; e.fog_sky_affect = 0.35; e.fog_height = -2.0; e.fog_height_density = 0.04
	e.glow_enabled = Settings.glow(); e.glow_intensity = 0.75; e.glow_strength = 1.05; e.glow_bloom = 0.04; e.glow_hdr_threshold = 0.85; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.environment = e; sun = DirectionalLight3D.new(); sun.light_color = Color(cur.sun); sun.light_energy = cur.se; sun.rotation_degrees = Vector3(cur.pitch, 38, 0); sun.shadow_enabled = true; sun.shadow_opacity = 0.85; sun.shadow_blur = 1.2; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if Settings.quality < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = Settings.shadow_dist() * (0.55 if cur.get("dark", false) else 1.0); sun.directional_shadow_fade_start = 0.75; sun.layers = FloorMirror.SUN; add_child(sun)
	_precip()

## Качество изменилось на ходу
func requality() -> void:
	if sun: sun.directional_shadow_max_distance = Settings.shadow_dist() * (0.55 if cur.get("dark", false) else 1.0); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if Settings.quality - Settings.step < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; env.environment.glow_enabled = Settings.glow()
## Плавный переход к другой погоде или времени суток за t секунд
func shift(n: String, t := 8.0) -> void:
	if not P.has(n) or sun == null or P[n] == cur: return
	var a := cur; var b: Dictionary = P[n]; cur = b; var e := env.environment; var m: ShaderMaterial = e.sky.sky_material; var rs := RenderingServer; var g := func(d: Dictionary, k: String) -> float: return float(d.get(k, 0.0)); e.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	for q: Array in [["drops", "rain"], ["flakes", "snow"], ["motes", "ash"], ["motes", "dust"]]:
		var o: CPUParticles3D = get(q[0]); if o and g.call(b, q[1]) <= 0.0 and g.call(a, q[1]) > 0.0: o.emitting = false; set(q[0], null); get_tree().create_timer(o.lifetime).timeout.connect(o.queue_free)
	_precip(a)
	var f := func(k: float) -> void:
		for q: Array in [["top", "top"], ["horizon", "hor"], ["cloud", "cloud"]]: m.set_shader_parameter(q[0], Color(a[q[1]]).lerp(Color(b[q[1]]), k))
		for q: String in ["cover", "stars", "moon"]: m.set_shader_parameter(q, lerpf(g.call(a, q), g.call(b, q), k))
		sun.light_color = Color(a.sun).lerp(Color(b.sun), k); sun.light_energy = lerpf(a.se, b.se, k); sun.rotation_degrees.x = lerpf(a.pitch, b.pitch, k); e.ambient_light_color = Color(a.amb).lerp(Color(b.amb), k); e.ambient_light_energy = lerpf(a.ae, b.ae, k); e.fog_light_color = Color(a.fog).lerp(Color(b.fog), k); e.fog_density = lerpf(a.fd, b.fd, k); e.tonemap_exposure = lerpf(a.exp, b.exp, k)
		rs.global_shader_parameter_set("wet", lerpf(a.wet, b.wet, k)); rs.global_shader_parameter_set("wind", lerpf(a.wind, b.wind, k)); rs.global_shader_parameter_set("snow", lerpf(g.call(a, "ground"), g.call(b, "ground"), k))
	create_tween().tween_method(f, 0.0, 1.0, t)
func _precip(old := {}) -> void:
	var g := func(d: Dictionary, k: String) -> float: return float(d.get(k, 0.0))
	if g.call(cur, "rain") > 0.0 and g.call(old, "rain") <= 0.0: drops = _fall("drop", Vector2(0.018, 0.42), 620.0 * cur.rain, 0.75, 15.0, Color(0.72, 0.8, 0.9, 0.30))
	if g.call(cur, "snow") > 0.0 and g.call(old, "snow") <= 0.0: flakes = _fall("flake", Vector2(0.05, 0.05), 520.0 * cur.snow, 6.0, 1.7, Color(0.95, 0.97, 1, 0.85))
	if g.call(cur, "ash") > 0.0 and g.call(old, "ash") <= 0.0: motes = _fall("flake", Vector2(0.045, 0.045), 200.0 * cur.ash, 7.0, 1.0, Color(1.0, 0.45, 0.16, 0.9))
	if g.call(cur, "dust") > 0.0 and g.call(old, "dust") <= 0.0: motes = _fall("smoke", Vector2(2.6, 1.6), 60.0, 4.0, 5.0, Color(0.85, 0.66, 0.42, 0.13)); motes.direction = Vector3(1, -0.12, 0.2); motes.spread = 8.0; motes.emission_box_extents = Vector3(12, 4, 12)

func _fall(tex: String, size: Vector2, n: float, life: float, vel: float, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = maxi(40, int(n * Settings.density())); p.lifetime = life; p.preprocess = life; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(11, 0.5, 11); p.direction = Vector3(0.12, -1, 0.05); p.spread = 3.0 if tex == "drop" else 28.0; p.initial_velocity_min = vel * 0.85; p.initial_velocity_max = vel * 1.1; p.gravity = Vector3.ZERO
	var q := QuadMesh.new(); q.size = size; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/textures/%s.png" % tex); m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tex == "drop" else BaseMaterial3D.BILLBOARD_ENABLED; q.material = m; p.mesh = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); p.visibility_aabb = AABB(Vector3(-15, -15, -15), Vector3(30, 30, 30)); return p

func _process(d: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var f := -c.global_basis.z; f.y = 0.0
	if drops: drops.global_position = c.global_position + f * 5.0 + Vector3.UP * 7.0
	if flakes: flakes.global_position = c.global_position + f * 5.0 + Vector3.UP * 5.5
	if motes: motes.global_position = c.global_position + f * 5.0 + Vector3.UP * (4.5 if cur.has("ash") else 0.5)
	if cur.get("storm", false) and sun:
		_bolt -= d
		if _bolt < 0.0:
			_bolt = randf_range(9.0, 22.0); var e: float = cur.se; var t := create_tween(); t.tween_property(sun, "light_energy", 3.2, 0.05); t.tween_property(sun, "light_energy", e, 0.12); t.tween_property(sun, "light_energy", 2.2, 0.05); t.tween_property(sun, "light_energy", e, 0.5)
			get_tree().create_timer(randf_range(0.6, 1.8)).timeout.connect(func() -> void: Sound.sfx("thunder", -5.0))
