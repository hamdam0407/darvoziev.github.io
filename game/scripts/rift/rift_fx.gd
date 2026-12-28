class_name RFX
## Эффекты Разлома: ударные волны, предупреждения на земле, молнии, лучи, росчерки, обломки, монеты.
static var _mat := {}
static func host() -> Node3D: return Location.current
static func mat(tex: String, col: Color, add := true, bill := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/textures/%s.png" % tex) if tex != "" else null; m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; m.no_depth_test = false; m.render_priority = 1
	if bill: m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true
	return m
static func quad(tex: String, col: Color, size: Vector2, flat := true, add := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; q.material = mat(tex, col, add, not flat); if flat: q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return mi
static func fade(n: Node3D, m: StandardMaterial3D, t: float, delay := 0.0) -> void: var tw := n.create_tween(); tw.tween_property(m, "albedo_color:a", 0.0, t).set_delay(delay); tw.tween_callback(n.queue_free)
static func light(p: Vector3, c: Color, e: float, r: float, t: float) -> void:
	if Settings.quality == 0: return
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; host().add_child(l); l.global_position = p; var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, t); tw.tween_callback(l.queue_free)

## Кольцо ударной волны по земле
static func wave(p: Vector3, r: float, c: Color, t := 0.45) -> void:
	var m := quad("ring", Color(c, 0.95), Vector2(2, 2)); host().add_child(m); m.global_position = p + Vector3.UP * 0.08; m.scale = Vector3.ONE * 0.2; var mt: StandardMaterial3D = m.mesh.material; m.create_tween().tween_property(m, "scale", Vector3.ONE * r * 1.28, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); fade(m, mt, t * 0.6, t * 0.45)
## Красный круг: сюда сейчас ударят
static func warn(p: Vector3, r: float, t: float, c := Color(1, 0.16, 0.10)) -> MeshInstance3D:
	var m := quad("ring", Color(c, 0.85), Vector2(2.55, 2.55) * r); host().add_child(m); m.global_position = p + Vector3.UP * 0.09; var f := quad("glow", Color(c, 0.5), Vector2(2.4, 2.4) * r); m.add_child(f); f.scale = Vector3.ONE * 0.1; var tw := m.create_tween(); tw.tween_property(f, "scale", Vector3.ONE, t); tw.tween_callback(m.queue_free); return m
## Красная полоса: направление рывка, луча или трещины
static func warn_line(p: Vector3, dir: Vector3, w: float, l: float, t: float, c := Color(1, 0.16, 0.10)) -> MeshInstance3D:
	var m := quad("", Color(c, 0.30), Vector2(w, l)); host().add_child(m); m.global_position = p + dir * l * 0.5 + Vector3.UP * 0.1; m.rotation.y = atan2(dir.x, dir.z); var mt: StandardMaterial3D = m.mesh.material; var tw := m.create_tween(); tw.tween_property(mt, "albedo_color:a", 0.65, t); tw.tween_callback(m.queue_free); return m
## Светящийся росчерк удара
static func slash(at: Node3D, c: Color, h := 1.15, size := 2.6, tilt := 0.0) -> void:
	var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	for i in n:
		var a0 := lerpf(-1.25, 1.25, i / float(n)); var a1 := lerpf(-1.25, 1.25, (i + 1) / float(n)); var u0 := i / float(n); var u1 := (i + 1) / float(n)
		for q: Array in [[a0, 0.3, u0, 1.0], [a1, 0.3, u1, 1.0], [a1, 1.0, u1, 0.0], [a0, 0.3, u0, 1.0], [a1, 1.0, u1, 0.0], [a0, 1.0, u0, 0.0]]: st.set_uv(Vector2(q[2], q[3])); st.add_vertex(Vector3(sin(q[0]), 0, cos(q[0])) * q[1])
	m.mesh = st.commit(); var mt := mat("slash", Color(c.lightened(0.3), minf(1.0, c.a + 0.1)), false); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host().add_child(m); m.global_position = at.global_position + Vector3.UP * h; m.global_basis = at.global_basis.orthonormalized() * Basis(Vector3.BACK, tilt); m.scale = Vector3.ONE * size * 0.8
	m.create_tween().tween_property(m, "scale", Vector3.ONE * size, 0.16).set_ease(Tween.EASE_OUT); fade(m, mt, 0.17, 0.10)
## Ломаная молния между двумя точками
static func bolt(a: Vector3, b: Vector3, c: Color, w := 0.5) -> void:
	var cam := host().get_viewport().get_camera_3d(); if cam == null: return
	for k in 2:
		var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var d := b - a; var s := d.cross(cam.global_position - a).normalized() * w * (1.0 if k == 0 else 0.55); var j := Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)) * k
		for q: Array in [[a - s, 0, 0], [a + s, 1, 0], [b + s + j, 1, 1], [a - s, 0, 0], [b + s + j, 1, 1], [b - s + j, 0, 1]]: st.set_uv(Vector2(q[1], q[2])); st.add_vertex(q[0])
		m.mesh = st.commit(); var mt := mat("bolt", c); m.material_override = mt; host().add_child(m); fade(m, mt, 0.22, 0.05 + 0.05 * k)
## Столб света или луч вдоль направления
static func beam(a: Vector3, b: Vector3, c: Color, w: float, t: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = w; cy.bottom_radius = w; cy.height = a.distance_to(b); cy.radial_segments = 14; cy.rings = 1; cy.cap_top = false; cy.cap_bottom = false; var mt := mat("", Color(c, 0.75)); cy.material = mt; m.mesh = cy; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host().add_child(m); m.global_position = (a + b) / 2.0; var y := (b - a).normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); m.global_basis = Basis(x, y, x.cross(y))
	var i := MeshInstance3D.new(); var ci: CylinderMesh = cy.duplicate(); ci.top_radius = w * 0.45; ci.bottom_radius = w * 0.45; ci.material = mat("", Color(1, 1, 1, 0.6)); i.mesh = ci; m.add_child(i); fade(m, mt, 0.2, t); fade(i, ci.material, 0.2, t); return m
## Взрыв с огнём, дымом и волной
static func boom(p: Vector3, r: float, c: Color) -> void:
	FX.particles(p, "glow", c, 22, 0.6, r * 2.4, 0.5, 0.6); FX.particles(p, "glow", Color(1, 1, 0.9), 8, 0.35, r * 1.2, 0.7, 0.0); wave(p - Vector3.UP * 0.4 if host().has_method("ground") else p, r, c); if Settings.quality > 0: FX.smoke(p, Color(0.09, 0.08, 0.09, 0.55), int(4 + r * 2))
	light(p + Vector3.UP, c, 5.0, r * 2.4, 0.4); var pl := Location.current.player; if pl and pl.cam and pl.global_position.distance_to(p) < 14.0: pl.cam.shake(clampf(r * 0.035, 0.05, 0.22))
## Обломки разбитых предметов
static func debris(p: Vector3, c: Color, n := 7, k := 0.2) -> void:
	for i in int(n * (0.5 + 0.5 * Settings.density())):
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(randf_range(0.5, 1.3), randf_range(0.3, 1.0), randf_range(0.4, 1.2)) * k; var mt := StandardMaterial3D.new(); mt.albedo_color = c.lightened(randf_range(-0.1, 0.2)); mt.roughness = 0.8; b.material = mt; m.mesh = b; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host().add_child(m); m.global_position = p + Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.6), randf_range(-0.3, 0.3)); m.rotation = Vector3(randf(), randf(), randf()) * TAU
		var to := m.global_position + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)); to.y = p.y + 0.06; var t := m.create_tween().set_parallel(); var d := randf_range(0.35, 0.6); t.tween_property(m, "global_position:x", to.x, d); t.tween_property(m, "global_position:z", to.z, d); t.tween_property(m, "global_position:y", to.y, d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_property(m, "rotation", m.rotation + Vector3(4, 3, 5) * randf(), d); t.chain().tween_interval(1.4); t.chain().tween_property(m, "scale", Vector3.ONE * 0.01, 0.3); t.chain().tween_callback(m.queue_free)
## Обледенение, горение, разряд — оболочка поверх модели
static func overlay(v: CharacterVisual, c: Color) -> void:
	var m: StandardMaterial3D = null
	if c.a > 0.01:
		var k := c.to_html(); if not _mat.has(k): var q := StandardMaterial3D.new(); q.albedo_color = c; q.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; q.rim_enabled = false; _mat[k] = q
		m = _mat[k]
	for i in v._meshes: i.material_overlay = m
static func text(p: Vector3, t: String, c: Color, sz := 60) -> void:
	var l := Label3D.new(); l.text = t; l.font = load("res://ui/fonts/PTS75F.ttf"); l.font_size = sz; l.pixel_size = 0.0045; l.outline_size = 16; l.modulate = c; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; host().add_child(l); l.global_position = p; l.scale = Vector3.ONE * 0.5; var tw := l.create_tween(); tw.tween_property(l, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.set_parallel(); tw.tween_property(l, "global_position:y", p.y + 0.7, 0.9); tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.6); tw.tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.6); tw.chain().tween_callback(l.queue_free)
