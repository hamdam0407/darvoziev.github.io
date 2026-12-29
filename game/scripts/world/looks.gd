class_name Looks
extends RefCounted
## «Кино-свет» локации: мокрые улицы и зеркальные полы, ореолы и лучи ламп, цветокоррекция.
const FLOOR := {w_city = 0.0, w_station = 0.0, w_lab = 0.0, w_hub = 0.0}
## Цвет кадра: контраст, насыщенность, оттенок теней, оттенок светов
const GRADE := {w_city = [1.10, 1.02, "#0c2226", "#fff0d2"], w_station = [1.14, 1.0, "#0a1826", "#fff0dc", 0.66], w_lab = [1.14, 1.0, "#08201c", "#fff8e8", 0.72], w_king = [1.10, 1.02, "#1c1420", "#ffeccc"], w_wood = [1.10, 0.86, "#0e1626", "#fff2cc"], w_ice = [1.12, 1.02, "#0e1c30", "#fff4e4", 0.86], w_lava = [1.12, 0.94, "#1a1014", "#ffe6c0"], w_temple = [1.14, 0.88, "#141c30", "#fff6e8", 0.80], w_hub = [1.10, 1.0, "#14122a", "#fff0dc"]}
static func run(l: Location) -> void:
	if l.has_meta("looks") or not Batcher.on: return
	l.set_meta("looks", true); lamps(l); floors(l)
## Цветокоррекция: тени уводит в один тон, света — в другой; вызывается при каждой смене погоды
static func grade(l: Location) -> void:
	var g: Array = GRADE.get(l.id, [1.06, 1.0, "#101622", "#fff4e0"]); var e := l.weather.env.environment
	if e == null: return
	if g.size() > 4: e.tonemap_exposure *= g[4]
	var a := Color(g[2]); var b := Color(g[3]); var gr := Gradient.new(); gr.set_color(0, Color(a.r * 0.16, a.g * 0.16, a.b * 0.16)); gr.set_color(1, b); gr.add_point(0.25, Color(0.25, 0.25, 0.25).lerp(Color(a.r + 0.17, a.g + 0.17, a.b + 0.17), 0.6)); gr.add_point(0.6, Color(0.6, 0.6, 0.6) * Color(b.r, b.g, b.b).lerp(Color.WHITE, 0.4))
	var t := GradientTexture1D.new(); t.gradient = gr; t.width = 64; e.adjustment_enabled = true; e.adjustment_contrast = g[0]; e.adjustment_saturation = g[1]; e.adjustment_color_correction = t

static func lamps(l: Location) -> void:
	var H: Array = []; var B: Array = []; var inv := l.global_transform.affine_inverse()
	for o: OmniLight3D in l.find_children("Light*", "OmniLight3D", true, false):
		o.layers |= FloorMirror.ONLY; var p := inv * o.global_position; var c := o.light_color; H.append([p, clampf(o.omni_range * 0.3, 1.0, 3.6), Color(c.r, c.g, c.b) * clampf(o.light_energy * 0.4, 0.2, 0.9)])
		if o.get_parent().scene_file_path.contains("streetneon") or o.get_parent().scene_file_path.contains("streetlamp"): B.append([p + Vector3.UP * 0.4, Color(c.r, c.g, c.b)])
	if H.size() > 0:
		var q := QuadMesh.new(); q.size = Vector2.ONE; _many(l, "Halos", q, "halo", H.map(func(x: Array) -> Array: return [Transform3D(Basis.from_scale(Vector3.ONE * x[1]), x[0]), x[2]]))
	if B.size() > 0:
		var c := CylinderMesh.new(); c.top_radius = 0.12; c.bottom_radius = 2.3; c.height = 4.9; c.radial_segments = 20; c.rings = 3; c.cap_top = false; c.cap_bottom = false; _many(l, "Beams", c, "beam", B.map(func(x: Array) -> Array: return [Transform3D(Basis(), x[0] + Vector3.DOWN * 2.45), x[1]]))
static func _many(l: Location, n: String, mesh: Mesh, sh: String, L: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = L.size()
	for i in L.size(): mm.set_instance_transform(i, L[i][0]); mm.set_instance_color(i, L[i][1])
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh); if sh == "beam": m.set_shader_parameter("noise", load("res://art/textures/noise.png"))
	var mi := MultiMeshInstance3D.new(); mi.name = n; mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("glow", true); mi.layers |= FloorMirror.ONLY; l.add_child(mi)

static func floors(l: Location) -> void:
	if not FLOOR.has(l.id): return
	var mr := FloorMirror.new(); var T := "res://art/textures/"
	if l.id == "w_city":
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/street.gdshader")
		for k: Array in [["road_tex", "asphalt"], ["road_n", "asphalt_n"], ["walk_tex", "pave"], ["walk_n", "pave_n"], ["noise", "noise"]]: m.set_shader_parameter(k[0], load(T + k[1] + ".png"))
		mr.mats.append(m)
		for x: MeshInstance3D in l.find_children("Ter*", "MeshInstance3D", true, false): x.material_override = m; x.layers = FloorMirror.SKIP
	else:
		var g := ShaderMaterial.new(); g.shader = load("res://shaders/gloss.gdshader"); g.set_shader_parameter("noise", load(T + "noise.png")); g.set_shader_parameter("power", 0.9 if l.id != "w_hub" else 0.6); mr.mats.append(g); var q := PlaneMesh.new(); q.size = Vector2(130, 130); var mi := MeshInstance3D.new(); mi.name = "Gloss"; mi.mesh = q; mi.material_override = g; mi.position.y = float(FLOOR[l.id]) + 0.012; mi.layers = FloorMirror.SKIP; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.add_child(mi)
	mr.setup(l, FLOOR[l.id])
