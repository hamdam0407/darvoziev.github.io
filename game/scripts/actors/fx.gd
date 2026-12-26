class_name FX
## Разовые визуальные эффекты.
static var _glow: Texture2D
static func _host() -> Node: return Location.current
static func particles(pos: Vector3, tex: String, col: Color, n: int, life: float, vel: float, size: float, up := 1.0, grav := 0.0, add := true) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 0.9; p.amount = maxi(3, int(n * Settings.density())); p.lifetime = life; p.direction = Vector3.UP; p.spread = 180.0; p.initial_velocity_min = vel * 0.4; p.initial_velocity_max = vel; p.gravity = Vector3(0, up - grav, 0); p.damping_min = 1.0; p.damping_max = 2.5
	var c := Curve.new(); c.add_point(Vector2(0, 0.6)); c.add_point(Vector2(0.3, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; p.scale_amount_min = 0.5; p.scale_amount_max = 1.2
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/textures/%s.png" % tex); m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.disable_fog = add; q.material = m; p.mesh = q
	_host().add_child(p); p.global_position = pos; p.emitting = true; p.finished.connect(p.queue_free); return p
static func spark(pos: Vector3, col: Color, n := 10) -> void: particles(pos, "glow", col, n, 0.45, 4.5, 0.16, 0.0, 5.0)
static func smoke(pos: Vector3, col := Color(0.05, 0.08, 0.12, 0.8), n := 14) -> void: particles(pos, "smoke", col, n, 1.1, 1.8, 0.9, 1.2, 0.0, false)
static func burst(pos: Vector3, r: float, col: Color) -> void:
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 24; s.rings = 12; m.mesh = s
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/burst.gdshader"); mt.set_shader_parameter("color", col); m.material_override = mt; _host().add_child(m); m.global_position = pos; m.scale = Vector3.ONE * 0.2
	var l := OmniLight3D.new(); l.light_color = col; l.light_energy = 6.0; l.omni_range = r * 1.8; _host().add_child(l); l.global_position = pos
	var t := m.create_tween().set_parallel(); t.tween_property(m, "scale", Vector3.ONE * r, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_method(func(v: float) -> void: mt.set_shader_parameter("fade", v), 1.0, 0.0, 0.5); t.tween_property(l, "light_energy", 0.0, 0.6)
	t.chain().tween_callback(func() -> void: m.queue_free(); l.queue_free()); particles(pos, "glow", col, 26, 0.8, r * 1.3, 0.22, 0.3)
static func number(pos: Vector3, v: float, crit: bool) -> void:
	var l := Label3D.new(); l.text = str(int(round(v))) + ("!" if crit else ""); l.font = load("res://ui/fonts/PTS75F.ttf"); l.font_size = 64 if crit else 46; l.pixel_size = 0.0045; l.outline_size = 14; l.modulate = Color("#ffd27a") if crit else Color("#eaf4ff"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; _host().add_child(l); l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.2, 0)
	var t := l.create_tween().set_parallel(); t.tween_property(l, "global_position", l.global_position + Vector3.UP * 0.9, 0.8).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.45); t.tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.45); t.chain().tween_callback(l.queue_free)

## Постоянное пламя костра или камина
static func flame(host: Node3D, small: bool) -> void:
	var p := CPUParticles3D.new(); p.amount = maxi(8, int(26 * Settings.density())); p.lifetime = 0.8; p.preprocess = 1.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.16 if small else 0.22; p.direction = Vector3.UP; p.spread = 12.0; p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.1 if small else 1.7; p.gravity = Vector3(0, 0.6, 0); p.position = Vector3(0, 0.22, 0.0)
	var c := Curve.new(); c.add_point(Vector2(0, 0.5)); c.add_point(Vector2(0.25, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; p.scale_amount_min = 0.6; p.scale_amount_max = 1.2; var g := Gradient.new(); g.set_color(0, Color(1.0, 0.78, 0.36, 0.75)); g.set_color(1, Color(0.9, 0.16, 0.03, 0.0)); p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(0.34, 0.5); var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/textures/glow.png"); m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.disable_fog = true; q.material = m; p.mesh = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(p)
