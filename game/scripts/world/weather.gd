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
}
var env: WorldEnvironment
var sun: DirectionalLight3D
var drops: CPUParticles3D
var flakes: CPUParticles3D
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
	if Settings.quality > 1: e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.0
	env.environment = e; sun = DirectionalLight3D.new(); sun.light_color = Color(cur.sun); sun.light_energy = cur.se; sun.rotation_degrees = Vector3(cur.pitch, 38, 0); sun.shadow_enabled = true; sun.shadow_opacity = 0.85; sun.shadow_blur = 1.2; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if Settings.quality < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = [22.0, 34.0, 55.0][Settings.quality]; sun.directional_shadow_fade_start = 0.75; add_child(sun)
	if cur.get("rain", 0.0) > 0.0: drops = _fall("drop", Vector2(0.018, 0.42), 620.0 * cur.rain, 0.75, 15.0, Color(0.72, 0.8, 0.9, 0.30))
	if cur.get("snow", 0.0) > 0.0: flakes = _fall("flake", Vector2(0.05, 0.05), 520.0 * cur.snow, 6.0, 1.7, Color(0.95, 0.97, 1, 0.85))

func _fall(tex: String, size: Vector2, n: float, life: float, vel: float, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = maxi(40, int(n * Settings.density())); p.lifetime = life; p.preprocess = life; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(11, 0.5, 11); p.direction = Vector3(0.12, -1, 0.05); p.spread = 3.0 if tex == "drop" else 28.0; p.initial_velocity_min = vel * 0.85; p.initial_velocity_max = vel * 1.1; p.gravity = Vector3.ZERO
	var q := QuadMesh.new(); q.size = size; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/textures/%s.png" % tex); m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tex == "drop" else BaseMaterial3D.BILLBOARD_ENABLED; q.material = m; p.mesh = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); p.visibility_aabb = AABB(Vector3(-15, -15, -15), Vector3(30, 30, 30)); return p

func _process(d: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var f := -c.global_basis.z; f.y = 0.0
	if drops: drops.global_position = c.global_position + f * 5.0 + Vector3.UP * 7.0
	if flakes: flakes.global_position = c.global_position + f * 5.0 + Vector3.UP * 5.5
	if cur.get("storm", false) and sun:
		_bolt -= d
		if _bolt < 0.0:
			_bolt = randf_range(9.0, 22.0); var e: float = cur.se; var t := create_tween(); t.tween_property(sun, "light_energy", 3.2, 0.05); t.tween_property(sun, "light_energy", e, 0.12); t.tween_property(sun, "light_energy", 2.2, 0.05); t.tween_property(sun, "light_energy", e, 0.5)
			get_tree().create_timer(randf_range(0.6, 1.8)).timeout.connect(func() -> void: Sound.sfx("thunder", -5.0))
