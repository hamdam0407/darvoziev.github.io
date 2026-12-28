extends Node
## Генератор локаций: godot --headless --path game res://dev/bake_world.tscn [-- id ...]
## Результат — обычные сцены scenes/locations/*.tscn, их можно править в редакторе.
var root_: Location
var nav: NavigationRegion3D
var H := Callable()
var rng := RandomNumberGenerator.new()
var N := FastNoiseLite.new()
var trunks := {}
var paths: Array = []
var frame := "parquet"                       # материал дверных рам
var rock_tex := "rock"                       # скальный слой рельефа
var mtn := [Color(0.32, 0.36, 0.42), Color(0.8, 0.86, 0.94)]  # цвета гор: подножие и вершины

func _ready() -> void: _go()
func _go() -> void:
	await get_tree().process_frame
	var want := OS.get_cmdline_user_args(); N.frequency = 0.02; N.seed = 5
	for f: String in ["town", "forest", "camp", "manor", "home", "school", "cafe", "workshop", "manor_hall", "sanctum"]:
		if want.size() > 0 and not f in want: continue
		rng.seed = hash(f); H = Callable(); trunks = {}; paths = []; call("b_" + f); await _save(f)
	get_tree().quit()

## Оставляет только область, куда можно дойти от точки входа (убирает «острова» на мебели и крышах)
func _connected(nm: NavigationMesh) -> void:
	var v := nm.get_vertices(); var key := {}; var ids := PackedInt32Array(); for p: Vector3 in v: var k := (p * 100.0).round(); if not key.has(k): key[k] = key.size()
	for p: Vector3 in v: ids.append(key[(p * 100.0).round()])
	var by := {}; var n := nm.get_polygon_count(); for i in n: for q in nm.get_polygon(i): var a := ids[q]; if not by.has(a): by[a] = []
	for i in n: for q in nm.get_polygon(i): by[ids[q]].append(i)
	var st: Vector3 = root_.get_node("Markers/start").position; var best := -1; var bd := 1e9
	for i in n:
		var c := Vector3.ZERO; var pg := nm.get_polygon(i); for q in pg: c += v[q] / pg.size()
		var d := c.distance_to(st); if absf(c.y - st.y) < 0.4 and d < bd: bd = d; best = i
	var seen := {best: true}; var todo := [best]
	while todo.size() > 0: for q in nm.get_polygon(todo.pop_back()): for j: int in by[ids[q]]: if not seen.has(j): seen[j] = true; todo.append(j)
	var keep: Array = []; for i in n: if seen.has(i): keep.append(nm.get_polygon(i))
	nm.clear_polygons(); for k: PackedInt32Array in keep: nm.add_polygon(k)

func own(n: Node) -> void:
	n.owner = root_
	if n.scene_file_path == "" and not n is Interactable: for c in n.get_children(): own(c)
func _save(f: String) -> void:
	add_child(root_)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var nm := nav.navigation_mesh; nav.bake_navigation_mesh(false); _connected(nm); print(f, ": узлов ", root_.find_children("*", "", true, false).size(), ", навигация ", nm.get_polygon_count(), " полигонов"); ResourceSaver.save(nm, "res://art/world/%s_nav.res" % f, ResourceSaver.FLAG_COMPRESS); nav.navigation_mesh = load("res://art/world/%s_nav.res" % f)
	for c in root_.get_children(): own(c)
	var ps := PackedScene.new(); ps.pack(root_); ResourceSaver.save(ps, "res://scenes/locations/%s.tscn" % f); root_.free(); await get_tree().process_frame

func loc(id: String, title: String, indoor: bool, surf: String, mus: String) -> void:
	root_ = Location.new(); root_.name = id; root_.id = id; root_.title = title; root_.indoor = indoor; root_.surface = surf; root_.music = mus
	nav = NavigationRegion3D.new(); nav.name = "Nav"; root_.add_child(nav); var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.agent_radius = 0.45 if not indoor else 0.3; nm.agent_height = 1.65; nm.agent_max_climb = 0.3; nm.agent_max_slope = 48; nm.cell_size = 0.15; nm.cell_height = 0.15; nav.navigation_mesh = nm
	for g: String in ["Props", "Markers", "Interact"]:
		var n := Node3D.new(); n.name = g; (nav if g == "Props" else root_).add_child(n)
func h(x: float, z: float) -> float: return float(H.call(x, z)) if H.is_valid() else 0.0
func p(n: String, x: float, z: float, yaw := 0.0, y := INF, sc := 1.0) -> Node3D:
	var i: Node3D = load("res://props/%s.tscn" % n).instantiate(); i.position = Vector3(x, h(x, z) if y == INF else y, z); i.rotation_degrees.y = yaw; if sc != 1.0: i.scale = Vector3.ONE * sc
	nav.get_node("Props").add_child(i, true); return i
func mk(n: String, x: float, z: float, yaw := 0.0) -> void:
	var m := Marker3D.new(); m.name = n; m.position = Vector3(x, h(x, z), z); m.rotation_degrees.y = yaw; root_.get_node("Markers").add_child(m)
func use(kind: String, label: String, x: float, z: float, o := {}) -> Interactable:
	var i := Interactable.new(); i.kind = kind; i.label = label; i.position = Vector3(x, (h(x, z) if not o.has("y") else 0.0) + float(o.get("y", 0.9 if kind == "portal" else 0.1)), z)
	for k: String in o: if k != "y": i.set(k, o[k])
	i.name = (kind + "_" + str(o.get("target", o.get("uid", "")))).validate_node_name(); root_.get_node("Interact").add_child(i, true); return i
func door(label: String, target: String, sp: String, x: float, z: float) -> void: use("portal", label, x, z, {target = target, spawn = sp, reach = 0.6})
func item(id: String, uid: String, x: float, z: float, prop: String, y := 0.1, cond := "") -> void: use("item", "Взять: " + StoryData.ITEMS[id].name, x, z, {target = id, uid = uid, prop = prop, y = y + h(x, z), cond = cond})
func look(label: String, uid: String, x: float, z: float, text: String, y := 1.0) -> void: use("examine", label, x, z, {uid = uid, text = text, y = y + h(x, z), reach = 0.7})
func smat(n: String) -> Material: return load("res://art/materials/p_%s.tres" % n)

# --- сетки ---
class Geo:
	static func mat(n: String) -> Material:
		var path := "res://art/materials/p_%s.tres" % n
		if not FileAccess.file_exists(path):
			var T := "res://art/textures/"; var m := StandardMaterial3D.new(); m.roughness = 0.45 if n == "tile" else 0.9; m.metallic_specular = 0.25; m.vertex_color_use_as_albedo = true; m.albedo_texture = load(T + n + ".png"); m.normal_enabled = true; m.normal_texture = load(T + n + "_n.png"); ResourceSaver.save(m, path)
		return load(path)
	var st := {}
	func q(mt: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile := 2.0) -> void:
		if not st.has(mt): st[mt] = SurfaceTool.new(); st[mt].begin(Mesh.PRIMITIVE_TRIANGLES)
		var s: SurfaceTool = st[mt]; var n := (b - a).cross(d - a).normalized(); var u := (b - a).normalized(); var v := n.cross(u); s.set_color(Color.WHITE if mt != "color" else Color("#4a3423"))
		for t: Vector3 in [a, c, b, a, d, c]: s.set_normal(n); s.set_uv(Vector2(t.dot(u), -t.dot(v)) / tile); s.add_vertex(t)
	func box(mt: String, c: Vector3, sz: Vector3, tile := 2.0) -> void:
		var e := sz / 2.0
		for ax in 3: for sg: float in [1.0, -1.0]:
			var n := Vector3.ZERO; n[ax] = sg; var u := Vector3(0, 0, -sg) if ax == 0 else (Vector3.RIGHT if ax == 1 else Vector3(sg, 0, 0)); var v := n.cross(u); var o := c + n * e[ax]; var hu := absf(u.dot(e)) if false else (e.z if ax == 0 else e.x); var hv := e.y if ax != 1 else e.z; q(mt, o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv, tile)
	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new(); for k: String in st: var s: SurfaceTool = st[k]; s.generate_tangents(); s.set_material(mat(k)); s.commit(m)
		return m
var _n := 0
func put(g: Geo, name_: String, cols: Array = []) -> void:
	_n += 1; var path := "res://art/world/%s_%s_%d.res" % [root_.id, name_, _n]; var m := g.mesh(); ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); var b := StaticBody3D.new(); b.name = name_; b.collision_mask = 0; var mi := MeshInstance3D.new(); mi.name = "Mesh"; mi.mesh = load(path); b.add_child(mi)
	for c: Array in cols: var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = c[1]; s.shape = x; s.position = c[0]; b.add_child(s, true)
	nav.get_node("Props").add_child(b, true)
func cbox(c: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new(); b.name = "Wall"; b.collision_mask = 0; var k := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; k.shape = x; b.add_child(k); b.position = c; nav.get_node("Props").add_child(b, true)

## Комната: пол, потолок, стены с проёмами. doors: [[сторона, смещение, ширина]], сторона n/s/e/w
func room(x: float, z: float, w: float, d: float, ht: float, wall: String, floor_: String, ceil_: String, doors: Array, trim := "color_3a2a1e", low := "") -> void:
	var n := ceili(w / 5.0); var m := ceili(d / 5.0)
	for i in n: for j in m:
		var g := Geo.new(); var x0 := x - w / 2 + i * w / n; var x1 := x0 + w / n; var z0 := z - d / 2 + j * d / m; var z1 := z0 + d / m
		g.q(floor_, Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0), 1.8); g.q(ceil_, Vector3(x0, ht, z0), Vector3(x1, ht, z0), Vector3(x1, ht, z1), Vector3(x0, ht, z1), 2.4); put(g, "Floor", [[Vector3((x0 + x1) / 2, -0.1, (z0 + z1) / 2), Vector3(w / n, 0.2, d / m)]])
	for sd: String in ["n", "s", "e", "w"]:
		var along := w if sd in ["n", "s"] else d; var cuts: Array = []
		for q: Array in doors: if q[0] == sd: cuts.append(q)
		cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1]); var pos := -along / 2 - 0.1; var segs: Array = []
		for q: Array in cuts: segs.append([pos, float(q[1]) - float(q[2]) / 2, 0.0]); segs.append([float(q[1]) - float(q[2]) / 2, float(q[1]) + float(q[2]) / 2, float(q[3]) if q.size() > 3 else 2.3]); pos = float(q[1]) + float(q[2]) / 2
		segs.append([pos, along / 2 + 0.1, 0.0]); var g := Geo.new(); var cols: Array = []
		for s: Array in segs:
			var l: float = s[1] - s[0]; if l < 0.02: continue
			var c: float = (s[0] + s[1]) / 2; var b: float = s[2]; var hh := ht - b; if hh <= 0.0: continue
			var off := (d if sd in ["n", "s"] else w) / 2 + 0.1; var ns := sd in ["n", "s"]; var sg := -1.0 if sd in ["n", "w"] else 1.0
			var cc := Vector3(x + c, b + hh / 2, z + sg * off) if ns else Vector3(x + sg * off, b + hh / 2, z + c); var sz := Vector3(l, hh, 0.2) if ns else Vector3(0.2, hh, l); var ni := Vector3(0, 0, -sg) if ns else Vector3(-sg, 0, 0); var fu := Vector3.UP.cross(ni) * l / 2.0; var fv := Vector3.UP * hh / 2.0; var fc := cc + ni * 0.1; g.q(wall, fc - fu - fv, fc + fu - fv, fc + fu + fv, fc - fu + fv, 1.6); cols.append([cc, sz])   # рисуется только внутренняя сторона: наружная принадлежит соседней комнате, иначе стены «дерутся»
			var inn := (Vector3(0, 0, -sg) if ns else Vector3(-sg, 0, 0)) * 0.12
			if b == 0.0:
				var ts := Vector3(l, 0.16, 0.05) if ns else Vector3(0.05, 0.16, l); g.box("color", Vector3(cc.x, 0.08, cc.z) + inn, ts, 1.0)
				if low != "": g.box(low, Vector3(cc.x, 0.6, cc.z) + inn * 0.95, Vector3(l, 1.05, 0.04) if ns else Vector3(0.04, 1.05, l), 1.4); g.box(low, Vector3(cc.x, 1.15, cc.z) + inn * 1.15, Vector3(l, 0.07, 0.07) if ns else Vector3(0.07, 0.07, l), 1.0)
			else:
				for e: float in [s[0], s[1]]: var ec := Vector3(x + e, b / 2, z + sg * off) if ns else Vector3(x + sg * off, b / 2, z + e); g.box(frame, ec, Vector3(0.12, b, 0.32) if ns else Vector3(0.32, b, 0.12), 1.0)
				var sc := Vector3(cc.x, -0.05, cc.z); var ss := Vector3(l, 0.1, 0.7) if ns else Vector3(0.7, 0.1, l); g.box(floor_, sc + Vector3.UP * 0.002, ss, 1.8); cols.append([sc, ss]) # порог: без него между комнатами щель
				g.box(frame, Vector3(cc.x, b + 0.06, cc.z), Vector3(l + 0.2, 0.14, 0.32) if ns else Vector3(0.32, 0.14, l + 0.2), 1.0)
		put(g, "Wall", cols)

## Рельеф size×size, шаг step; splat(x,z)->Color(тропа, скала, дорога)
func terrain(size: float, step: float, splat: Callable, base := "grass", path := "dirt", road := "asphalt", rs := 0.25) -> void:
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/terrain.gdshader")
	for k: Array in [["base_tex", base], ["base_n", base + "_n"], ["path_tex", path], ["rock_tex", rock_tex], ["road_tex", road], ["road_n", road + "_n"], ["snow_tex", "snow"], ["noise", "noise"]]: mt.set_shader_parameter(k[0], load("res://art/textures/%s.png" % k[1]))
	mt.set_shader_parameter("road_scale", rs); ResourceSaver.save(mt, "res://art/materials/terrain_%s.tres" % root_.id); mt = load("res://art/materials/terrain_%s.tres" % root_.id)
	var ch := 4; var cs := size / ch; var n := roundi(cs / step); step = cs / n; var body := StaticBody3D.new(); body.name = "Terrain"; body.collision_mask = 0; nav.get_node("Props").add_child(body); var faces := PackedVector3Array()
	for ci in ch: for cj in ch:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n + 1: for j in n + 1:
			var x := -size / 2 + ci * cs + i * step; var z := -size / 2 + cj * cs + j * step; st.set_color(splat.call(x, z)); st.set_uv(Vector2(x, z) * 0.3); st.set_normal(Vector3(h(x - 0.5, z) - h(x + 0.5, z), 1.0, h(x, z - 0.5) - h(x, z + 0.5)).normalized()); st.set_tangent(Plane(1, 0, 0, 1)); st.add_vertex(Vector3(x, h(x, z), z))
		for i in n: for j in n:
			var a := i * (n + 1) + j; for k: int in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]: st.add_index(k)
		var m := st.commit(); m.surface_set_material(0, mt); var pt := "res://art/world/%s_ter_%d%d.res" % [root_.id, ci, cj]; faces.append_array(m.get_faces()); ResourceSaver.save(m, pt, ResourceSaver.FLAG_COMPRESS); var mi := MeshInstance3D.new(); mi.name = "Ter%d%d" % [ci, cj]; mi.mesh = load(pt); body.add_child(mi)
	var sh := ConcavePolygonShape3D.new(); sh.set_faces(faces); ResourceSaver.save(sh, "res://art/world/%s_col.res" % root_.id, ResourceSaver.FLAG_COMPRESS); var c := CollisionShape3D.new(); c.name = "Col"; c.shape = load("res://art/world/%s_col.res" % root_.id); body.add_child(c)
	for s: Array in [[Vector3(size / 2 - 3, 5, 0), Vector3(1, 40, size)], [Vector3(-size / 2 + 3, 5, 0), Vector3(1, 40, size)], [Vector3(0, 5, size / 2 - 3), Vector3(size, 40, 1)], [Vector3(0, 5, -size / 2 + 3), Vector3(size, 40, 1)]]: cbox(s[0], s[1])
## Заснеженные горы на горизонте
func mountains(r: float, hh: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 220; var rows := 12
	for i in n + 1: for j in rows:
		var a := TAU * (i % n) / n; var t := j / float(rows - 1); var rr := r + j * r * 0.055; var rg := absf(N.get_noise_2d(cos(a) * 160.0, sin(a) * 160.0)) * 0.85 + 0.42 * absf(N.get_noise_2d(cos(a) * 420.0, sin(a) * 420.0)); var y := hh * pow(t, 0.85) * (0.34 + rg + 0.30 * t * absf(N.get_noise_2d(cos(a) * 900.0 + j * 17, sin(a) * 900.0 + j * 5)) + 0.22 * t * N.get_noise_2d(cos(a) * 1900.0, sin(a) * 1900.0 + j * 21)) - 6.0; rr += N.get_noise_2d(i * 31, j * 47) * r * 0.05; st.set_color((mtn[0] as Color).lerp(mtn[1], smoothstep(hh * 0.36, hh * 0.52, y + N.get_noise_2d(i * 40, j * 40) * 8.0))); st.add_vertex(Vector3(cos(a) * rr, y, sin(a) * rr))
	for i in n: for j in rows - 1: var a := i * rows + j; for k: int in [a, a + 1, a + rows, a + 1, a + rows + 1, a + rows]: st.add_index(k)
	st.generate_normals(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 1.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED; st.set_material(m); var me := st.commit(); ResourceSaver.save(me, "res://art/world/%s_mount.res" % root_.id, ResourceSaver.FLAG_COMPRESS); var mi := MeshInstance3D.new(); mi.name = "Mountains"; mi.mesh = load("res://art/world/%s_mount.res" % root_.id); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_.add_child(mi)

## Россыпь растительности. ok(x,z)->bool; trunk — коллизия стволов
func scatter(names: Array, count: int, size: float, ok: Callable, smin := 0.8, smax := 1.25, trunk := false, thin := false, cell := 45.0) -> void:
	var bins := {}; var pts: Array = []; var tries := 0; var got := 0; var gap := 2.4 if trunk else 0.0
	while got < count and tries < count * 14:
		tries += 1; var x := rng.randf_range(-size / 2 + 2, size / 2 - 2); var z := rng.randf_range(-size / 2 + 2, size / 2 - 2)
		if not ok.call(x, z): continue
		if trunk:
			var bad := false; for q: Vector2 in pts: if absf(q.x - x) < gap and absf(q.y - z) < gap: bad = true; break
			if bad: continue
			pts.append(Vector2(x, z))
		got += 1; var nm: String = names[rng.randi() % names.size()]; var key := "%s|%d|%d" % [nm, floori(x / cell), floori(z / cell)]; if not bins.has(key): bins[key] = []
		var s := rng.randf_range(smin, smax); bins[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.1), s)), Vector3(x, h(x, z) - (0.05 if not trunk else 0.0), z)))
	var body: StaticBody3D = null
	if trunk: body = StaticBody3D.new(); body.name = "Trunks"; body.collision_mask = 0; nav.get_node("Props").add_child(body, true)
	for key: String in bins:
		var nm := key.get_slice("|", 0); var c := Vector3((float(key.get_slice("|", 1)) + 0.5) * cell, 0, (float(key.get_slice("|", 2)) + 0.5) * cell); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load("res://art/meshes/%s.res" % nm); mm.instance_count = bins[key].size()
		for i in bins[key].size(): var tr: Transform3D = bins[key][i]; if body: var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.28; cy.height = 4.0; cs.shape = cy; cs.position = tr.origin + Vector3.UP * 1.8; body.add_child(cs, true)
		for i in bins[key].size(): var tr: Transform3D = bins[key][i]; tr.origin -= c; mm.set_instance_transform(i, tr)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = c; mi.name = nm.capitalize().replace(" ", ""); if thin: mi.set_meta("thin", true); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_.add_child(mi, true)
func pd(x: float, z: float) -> float:
	var best := INF; var q := Vector2(x, z)
	for pl: Array in paths: for i in pl.size() - 1: best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, pl[i], pl[i + 1])))
	return best
func water(x: float, z: float, w: float, d: float, y: float) -> void:
	var mi := MeshInstance3D.new(); mi.name = "Water"; var m := PlaneMesh.new(); m.size = Vector2(w, d); mi.mesh = m; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/water.gdshader"); mt.set_shader_parameter("wn", load("res://art/textures/water_n.png")); mi.material_override = mt; mi.position = Vector3(x, y, z); root_.add_child(mi, true)

# ================= ЛОКАЦИИ =================
func b_town() -> void:
	loc("town", "Мглинск", false, "grass", "town"); var S := 150.0
	paths = [[Vector2(-75, 0), Vector2(75, 0)], [Vector2(0, 0), Vector2(0, -34)]]
	var plaza := func(x: float, z: float) -> float: return maxf(Vector2(x, z).length() - 13.0, 0.0)
	H = func(x: float, z: float) -> float:
		var e := smoothstep(26.0, 60.0, absf(z + 12.0) * 0.9) + smoothstep(56.0, 75.0, absf(x)) * smoothstep(5.0, 16.0, absf(z)); return maxf(0.0, e) * (4.0 + 5.0 * (N.get_noise_2d(x * 1.6, z * 1.6) + 0.5)) if absf(x) > 50 or z > 28 or z < -58 else 0.0
	terrain(S, 1.5, func(x: float, z: float) -> Color:
		var r := minf(absf(z), 99.0) if absf(z) < 9 else 99.0; var ns := absf(x) if z < 0 and z > -36 else 99.0; var d := minf(r - 4.2, ns - 3.6); d = minf(d, plaza.call(x, z) - 0.8 if false else Vector2(x, z).length() - 14.0); var road := clampf(0.5 - d * 0.33, 0.0, 1.0); var side := clampf(0.5 - (minf(minf(r - 6.6, ns - 6.0), Vector2(x, z + 40).length() - 12.0)) * 0.3, 0.0, 1.0); return Color(maxf(side, 0.25 if N.get_noise_2d(x * 5, z * 5) > 0.25 else 0.0), clampf((h(x, z) - 6.0) * 0.4, 0.0, 1.0), road), "grass", "dirt", "cobble", 0.42)
	root_.paved = [Rect2(-75, -7, 150, 14), Rect2(-6, -36, 12, 36), Rect2(-14, -14, 28, 28)] as Array[Rect2]
	# тротуары
	for q: Array in [[-44, -5.6, 62, 1.7], [44, -5.6, 62, 1.7], [-44, 5.6, 60, 1.7], [44, 5.6, 60, 1.7]]: var g := Geo.new(); g.box("rock", Vector3(q[0], 0.06, q[1]), Vector3(q[2], 0.16, q[3]), 2.0); put(g, "Side", [[Vector3(q[0], 0.06, q[1]), Vector3(q[2], 0.16, q[3])]])
	p("monument", 0, 0, 0); p("school", 0, -50, 0); p("cafe", -22, -11.6); p("shop_books", -33, -11.2); p("house_brick", -44, -12.2); p("house_small", -56, -12); p("police", 22, -11.6); p("shop_clock", 33, -11.2); p("house_plaster", 43.5, -11.8); p("house_dark", 55, -12)
	p("house_vera", -36, 14.2, 180); p("house_plaster", -48, 13.6, 180); p("house_dark", -23, 13.6, 180); p("house_small", 23, 13.2, 180); p("house_brick", 35, 13.8, 180); p("house_vera", 48, 14.2, 180)
	for x: float in [-60, -48, -36, -24, -14, 14, 24, 36, 48, 60]: p("lamp", x, -4.6 if int(x) % 24 == 0 else 4.6)
	for q: Array in [[-4.4, -18], [4.4, -26], [-9, -34], [9, -34], [-9.5, 9.5], [9.5, 9.5]]: p("lamp", q[0], q[1])
	p("busstop", 15.5, 8.3, 180); p("mailbox", -31.5, 7.2, 180); p("mailbox", 27, 7.2, 180); p("signpost", -52, -5.2, 90)
	for q: Array in [["car_blue", -28, -3.2, 90], ["car_red", 27, 3.2, -90], ["pickup", -41, 3.1, -90], ["car_police", 16.2, -3.2, 90]]: p(q[0], q[1], q[2], q[3])
	for a in 6: var an := a * TAU / 6 + 0.5; p("bench", sin(an) * 8.0, cos(an) * 8.0, rad_to_deg(an) + 180.0)
	for i in 3: p("fence", -42.5 + i * 3, 8.1); p("fence", 41.5 + i * 3, 8.1)
	for i in 4: p("fence", -31.5 + 0.0, 9.6 + i * 3, 90)
	for i in 5: p("fence_iron", -21.5 + i * 3, -33.5); p("fence_iron", 9.5 + i * 3, -33.5)
	for q: Array in [[-8, 24], [0, 27], [8, 24], [-14, 30], [14, 30], [-15, -26], [-20, -40], [18, -26], [24, -42], [10, 19]]: p(["birch_a", "birch_b", "oak"][rng.randi() % 3], q[0], q[1], rng.randf() * 360)
	p("well", 6, 23, 20); p("bench", -4, 20.5, 180); p("bench", 4, 20.5, 180); p("chapel", 62, 34, -30); for i in 6: p(["grave", "grave_cross"][i % 2], 52 + (i % 3) * 2.6, 32 + (i / 3) * 3.4, rng.randf_range(-12, 12))
	for q: Array in [["crate", -15.2, -12.5], ["barrel", -15.4, -11.2], ["woodpile", -40.2, 19], ["crate", 15.6, -13], ["bush", -26.5, 9.5], ["bush", -44, 9.4], ["bush_red", -30.8, 17], ["bush_red", 18, 10], ["bush", 30, 9.6]]: p(q[0], q[1], q[2], rng.randf() * 360)
	var free := func(x: float, z: float) -> bool: return pd(x, z) > 9.0 and not (absf(x) < 64 and z > -24 and z < 23) and not (absf(x) < 32 and z > -62 and z < -20) and Vector2(x - 58, z - 34).length() > 11 and Vector2(x, z - 25).length() > 15
	scatter(["fir_a", "fir_b", "fir_c", "fir_a"], 300, S, free, 0.8, 1.25, true); scatter(["fir_s", "bush", "fern"], 90, S, free, 0.8, 1.2)
	scatter(["tuft"], 900, S, func(x: float, z: float) -> bool: return pd(x, z) > 7.5 and Vector2(x, z).length() > 15 and absf(x) < 66 and absf(z) < 48 and not (absf(z) > 7.5 and absf(z) < 19 and absf(x) > 15), 0.7, 1.3, false, true); mountains(190, 95)
	door("В лес", "forest", "start", -66, 0); door("Дорога к особняку", "manor", "start", 66, 0); door("Дом бабушки", "home", "start", -36, 8.4); door("Школа", "school", "start", 0, -39.6); door("Кафе «Маяк»", "cafe", "start", -19, -7.3); door("Часовая мастерская", "workshop", "start", 35.1, -7.4)
	mk("start", 13, 4, 180); mk("bus", 14.2, 6.6, 180); mk("rita_bus", 9.6, 2.6, 60); mk("bus_r", 11.6, 4.0, 70); mk("g1", -2.4, 6.6, 150); mk("g2", 2.4, 6.6, -150); mk("g3", 4.2, 4.6, -110); mk("g4", -4.4, 7.4, 140); mk("g5", -4.6, 4.4, 100); mk("g6", 5.4, 7.0, -140); mk("g7", 7.0, 5.0, -110); mk("forest", -60, 0, 90); mk("manor", 60, 0, -90); mk("home", -36, 6, 180); mk("school", 0, -33, 0); mk("cafe", -19, -4.8, 0); mk("workshop", 35, -4.8, 0); mk("plaza", 0, 5.2, 0); mk("plaza_w", -5.5, 2, 90); mk("plaza_e", 5.5, 2, -90); mk("police", 25.5, -6.4, 0); mk("lampost", -30, 3.4, 200); mk("park", 0, 19, 180); mk("park_b", 2.4, 21.6, 200); mk("graves", 54.5, 28.5, 0); mk("claws", 4.6, -7.6, 0); mk("school_yard", -5, -30, 0); mk("walk_a", -12, -5.6, 90); mk("walk_b", 40, 5.6, -90); mk("books", -30.6, -6.4, 0); mk("tracks", 9, -27, 0)
	item("page", "pg_town", 59.6, 31.4, "letter", 0.4); item("tea", "t1", -40.6, 17.6, "", 0.4); item("gear", "gr1", 5.9, 21.6, "pendant_item", 0.25, "active.clock"); item("gear", "gr2", -15.4, -13.4, "pendant_item", 0.7, "active.clock"); item("tea", "t2", 17.4, -14.2, "", 0.3)
	look("Памятник трём сёстрам", "l_mon", 0, 2.9, "«Агнии, Морене и Светлане — трём сёстрам, что в чумной год 1612-й выкупили у смерти наш город. Чем заплатили — о том молчим». Последняя строка сбита зубилом."); look("Расписание автобуса", "l_bus", 17.2, 7.1, "Автобус №7. Последний рейс — «по мере проходимости перевала». Кто-то приписал карандашом: «то есть никогда»."); look("Объявление о пропаже", "l_post", -14, 4.3, "ПРОПАЛ ЧЕЛОВЕК. Егор Лаптев, почтальон, 41 год. Ушёл с сумкой по лесной дороге и не вернулся. Обращаться к лейтенанту Громову."); look("Старые могилы", "l_grave", 57, 33.4, "На трёх плитах — одинаковый год смерти, 1612. Но даты рождения расходятся с церковной книгой на целую жизнь.")

func b_forest() -> void:
	loc("forest", "Мглистый лес", false, "leaves", "forest"); var S := 180.0
	paths = [[Vector2(-85, 20), Vector2(-60, 18), Vector2(-40, 10), Vector2(-20, 12), Vector2(0, 8), Vector2(26, 11), Vector2(44, 10), Vector2(62, 0), Vector2(85, -5)], [Vector2(0, 8), Vector2(-8, -14), Vector2(-6, -34), Vector2(-14, -56)], [Vector2(-6, -34), Vector2(18, -44), Vector2(30, -58), Vector2(42, -66)], [Vector2(0, 8), Vector2(6, 30), Vector2(-4, 48), Vector2(4, 66)], [Vector2(-40, 10), Vector2(-46, -14), Vector2(-56, -34)]]
	var riv := func(z: float) -> float: return 34.5 + 5.0 * sin((z - 10.0) * 0.05)
	H = func(x: float, z: float) -> float:
		var b := N.get_noise_2d(x, z) * 7.0 + N.get_noise_2d(x * 3.0 + 90, z * 3.0) * 1.6; var k := smoothstep(2.0, 15.0, pd(x, z)); b *= 0.25 + 0.75 * k
		b += smoothstep(26.0, 6.0, Vector2(x - 44, z + 68).length()) * 9.0; b += smoothstep(66.0, 90.0, maxf(absf(x), absf(z))) * 9.0 * smoothstep(5.0, 16.0, pd(x, z)) * (1.0 - smoothstep(34.0, 18.0, Vector2(x - 48, z + 84).length()))
		for c: Vector2 in [Vector2(0, 8), Vector2(-16, -60), Vector2(-58, -38), Vector2(4, 70)]: b = lerpf(b, 0.0, smoothstep(17.0, 9.0, (Vector2(x, z) - c).length()))
		if x > 24 and x < 46: b = lerpf(b, 0.0, smoothstep(16.0, 6.0, absf(z - 10)))
		var r := absf(x - float(riv.call(z))); b = lerpf(b, minf(b, 0.4), smoothstep(12.0, 5.0, r)); b -= smoothstep(5.0, 1.8, r) * 2.0; return b
	terrain(S, 1.5, func(x: float, z: float) -> Color: var sl := absf(h(x + 1, z) - h(x - 1, z)) + absf(h(x, z + 1) - h(x, z - 1)); return Color(clampf(0.95 - pd(x, z) * 0.26, 0.0, 1.0), clampf(sl * 0.5 - 0.6, 0.0, 1.0) + smoothstep(6.0, 2.0, absf(x - float(riv.call(z)))) * 0.7, 0), "forest", "dirt", "asphalt")
	water(34.5, 0, 26, 180, -1.05); p("bridge", 34.5, 10, 0, 0.02)
	p("chapel", -16, -62, 0); p("mine", 4, 73, 180); p("cliff", -12, 82, 180); p("cliff", 20, 82, 180)
	for i in 7: var a := i * TAU / 7; p("standing", sin(a) * 6.4 - 58, cos(a) * 6.4 - 38, rad_to_deg(a) + 180)
	p("crystal", -58, -38, 0); p("cabin", -26, 22, 160); p("woodpile", -21, 24.5, 70); p("campfire", 6, 3.4); p("log", 8.6, 2, 60); p("log", 4.4, .6, -10); p("signpost", -1.8, 10.4, 20); p("deadtree", -22, -52); p("deadtree", -7, -66); p("deadtree", 12, 62); p("bench", 40, -66.5, 215)
	for q: Array in [["totem", -34, -2], ["totem", 22, -30], ["totem", 14, 36]]: p(q[0], q[1], q[2], rng.randf() * 360)
	for i in 5: p(["grave", "grave_cross"][i % 2], -25 + i * 1.8, -68 + (i % 2) * 2.5, rng.randf_range(-14, 14))
	for i in 34:
		var x := rng.randf_range(-80, 80); var z := rng.randf_range(-80, 80); if pd(x, z) > 4 and absf(x - float(riv.call(z))) > 4: p(["rock_a", "rock_b", "rock_c", "log", "stump"][rng.randi() % 5], x, z, rng.randf() * 360)
	for i in 14: var z := -80.0 + i * 12; if absf(z - 10) > 8: p(["rock_a", "rock_b", "rock_d"][i % 3], float(riv.call(z)) + rng.randf_range(-5, 5), z, rng.randf() * 360)
	var ok := func(x: float, z: float) -> bool: return pd(x, z) > 3.2 and absf(x - float(riv.call(z))) > 5.5 and Vector2(x + 16, z + 60).length() > 9.5 and Vector2(x + 58, z + 38).length() > 10 and Vector2(x - 4, z - 70).length() > 9 and Vector2(x, z - 8).length() > 10 and Vector2(x + 26, z - 22).length() > 7 and Vector2(x - 42, z + 66).length() > 8 and not (x > 30 and x < 58 and z < -66)
	scatter(["fir_a", "fir_b", "fir_c", "fir_a", "birch_a", "fir_c"], 620, S, ok, 0.8, 1.35, true); scatter(["fir_s", "bush", "bush_red"], 160, S, ok, 0.7, 1.2)
	scatter(["fern"], 700, S, func(x: float, z: float) -> bool: return pd(x, z) > 1.9 and absf(x - float(riv.call(z))) > 4, 0.7, 1.4, false, true); scatter(["tuft"], 900, S, func(x: float, z: float) -> bool: return pd(x, z) > 1.6 and pd(x, z) < 14 and absf(x - float(riv.call(z))) > 4, 0.7, 1.3, false, true); mountains(210, 105)
	door("В город", "town", "forest", -82, 20); door("Тропа в Волчий Лог", "camp", "start", 81, -4.6); door("Спуститься в шахту", "sanctum", "start", 4, 70.6)
	(root_.get_node("Interact").get_child(2) as Interactable).cond = "mine_open"; look("Заваленный вход", "l_mine", 6.8, 68.5, "Крепь цела, но проход перетянут мглой, как паутиной. Изнутри тянет холодом. Без ключа — или приглашения — сюда не войти.")
	mk("start", -76, 19.5, -90); mk("camp", 76, -3.4, 90); mk("sanctum", 4, 66, 180); mk("bag", -44, -12, 0); mk("fight1", -46, -16, 0); mk("ilmar1", -42.6, -9.4, 200); mk("junction", 0, 8, 0); mk("chapel", -16, -57, 180); mk("candle", -16, -64, 0); mk("cliff", 42, -66, 180); mk("cliff_v", 41.4, -65.2, 180); mk("cliff_b", 43.6, -67.2, 200); mk("cliff_c", 41, -68.6, 160); mk("fight2", 34, -58, 0); mk("dan1", -66, 17.6, 90); mk("totem1", -34, -0.6, 0); mk("totem2", 22, -28.6, 0); mk("totem3", 14, 37.4, 0); mk("fire", 6, 5.6, 180); mk("fire_b", 7.8, 3.6, -90); mk("stones", -58, -34.5, 180); mk("stones_b", -56.4, -34, 230); mk("stones_v", -59.8, -33.8, 140); mk("mine", 4, 66, 0); mk("mine_a", 5.6, 64.8, 0); mk("cabin", -27.4, 17.6, 200); mk("bridge", 28, 11, -90)
	for q: Array in [["hb1", -50, -30], ["hb2", -20, 32], ["hb3", 24, -40], ["hb4", 50, 14], ["hb5", -10, 44], ["hb6", -4, -48]]: item("herb", q[0], q[1], q[2], "herb", 0.05)
	item("page", "pg_chapel", -13.6, -64.4, "letter", 0.15); item("page", "pg_stones", -60.5, -40.5, "letter", 0.12); item("page", "pg_cliff", 36, -62.5, "letter", 0.12); item("amber", "am1", -22.6, 25.8, "pendant_item", 0.2); item("tea", "t3", -28.6, 18.6, "", 0.5); item("gear", "gr3", 7.2, 1.2, "pendant_item", 0.4, "active.clock")
	look("Менгир с рунами", "l_men", -58, -45.4, "Три знака: снежинка, лепесток огня и круг. Под ними — старославянской вязью: «Иней берёт тепло. Пепел берёт покой. Свет берёт память»."); look("Алтарь часовни", "l_alt", -16, -64.2, "Свежие свечи. Кто-то приходит сюда каждую ночь — уже очень давно: воск натёк сталагмитами."); look("Панорама Мглинска", "l_pan", 41.6, -64.8, "Отсюда город похож на горсть углей, брошенных в туман.")

func b_camp() -> void:
	loc("camp", "Волчий Лог", false, "leaves", "camp"); var S := 110.0
	paths = [[Vector2(-54, 4), Vector2(-24, 2), Vector2(0, 0)], [Vector2(0, 0), Vector2(16, -20)], [Vector2(0, 0), Vector2(20, 14)]]
	H = func(x: float, z: float) -> float: var r := Vector2(x, z).length(); return (N.get_noise_2d(x * 1.5, z * 1.5) * 3.0 + 1.0) * smoothstep(20.0, 34.0, r) * smoothstep(2.0, 9.0, pd(x, z)) + smoothstep(32.0, 54.0, r) * 9.0 * smoothstep(4.0, 14.0, pd(x, z))
	terrain(S, 1.4, func(x: float, z: float) -> Color: return Color(clampf(maxf(1.05 - pd(x, z) * 0.22, 1.2 - Vector2(x, z).length() * 0.09), 0, 1), clampf((h(x, z) - 5.0) * 0.3, 0, 1), 0), "forest", "dirt")
	p("campfire", 0, 0, 0, INF, 1.5); for i in 6: var a := i * TAU / 6 + 0.3; p("log", sin(a) * 4.2, cos(a) * 4.2, rad_to_deg(a), INF, 0.7)
	for q: Array in [[-10, -16, 25], [4, -20, 0], [18, -11, -50], [17, 13, -130], [-9, 18, 155]]: p("cabin", q[0], q[1], q[2])
	for q: Array in [[-7, -6, 40], [8, -8, -40], [9, 7, -130], [-9, 7, 130]]: p("totem", q[0], q[1], q[2])
	p("woodpile", -14, -9, 60); p("woodpile", 11.4, -17, 10); p("pickup", -19, 6, 70); p("well", -2, 12.6, 20); for q: Array in [["crate", 13, -7], ["barrel", 13.8, -5.8], ["barrel", -5, -15.6], ["crate", 12, 9.6], ["stump", -12, 3], ["stump", 6, 11]]: p(q[0], q[1], q[2], rng.randf() * 360)
	p("cliff", 0, -46, 0, 2.0); p("cliff", 22, -42, -20, 2.0); p("rock_c", -24, -14); p("rock_d", 26, -20); p("standing", 0, -30, 0)
	var ok := func(x: float, z: float) -> bool: return Vector2(x, z).length() > 25 and pd(x, z) > 4.5 and not (z < -38 and x > -10 and x < 32)
	scatter(["fir_a", "fir_b", "fir_c", "fir_c"], 330, S, ok, 0.85, 1.4, true); scatter(["fir_s", "bush", "bush_red"], 70, S, ok, 0.7, 1.2); scatter(["fern", "tuft"], 700, S, func(x: float, z: float) -> bool: return Vector2(x, z).length() > 10 and pd(x, z) > 2.4, 0.7, 1.3, false, true); mountains(150, 85)
	door("В лес", "forest", "camp", -48, 4); mk("start", -42, 3.4, -90); mk("fire", -1.6, 3.4, 170); mk("fire_b", 1.6, 3.4, 190); mk("agata", 0.4, -3.6, 0); mk("dan", 3.4, -2.2, -40); mk("gate", -22, 2, 90); mk("edge", 14, -24, 0); mk("edge_b", 15.4, -25.4, 20); mk("arena", 0, 7, 180); mk("pack1", -5, -3.4, 60); mk("pack2", 5.4, 3.4, -100); mk("altar", 0, -27.6, 0)
	item("herb", "hb7", -16, 14, "herb"); item("herb", "hb8", 22, -4, "herb"); item("page", "pg_camp", 1.4, -29.4, "letter", 0.12); item("amber", "am2", 13.4, -8.6, "pendant_item", 0.2); item("tea", "t4", -4.6, -14.6, "", 0.5)
	look("Тотем стаи", "l_tot", -7, -5, "Три волчьих лика: Гнев, Горе и Дом. Верхние два обуглены. Нижний блестит — его касаются на удачу."); look("Менгир у скалы", "l_men2", 0, -28.8, "Лепесток огня. Под ним сотни зарубок — по одной за каждого, кто впервые перекинулся.")

func b_manor() -> void:
	loc("manor", "Особняк Аргаст", false, "stone", "manor"); var S := 120.0
	paths = [[Vector2(0, 58), Vector2(0, -12)], [Vector2(0, 14), Vector2(24, 8)], [Vector2(0, 14), Vector2(-24, 8)]]
	H = func(x: float, z: float) -> float: var e := maxf(absf(x) / 40.0, absf(z + 4) / 48.0); return smoothstep(0.85, 1.4, e) * (7.0 + N.get_noise_2d(x * 2, z * 2) * 6.0) * smoothstep(3.5, 10.0, pd(x, z))
	terrain(S, 1.5, func(x: float, z: float) -> Color: return Color(0.4 if N.get_noise_2d(x * 4, z * 4) > 0.2 else 0.0, clampf((h(x, z) - 4) * 0.3, 0, 1), clampf(0.5 - (minf(pd(x, z) - 2.3, Vector2(x, z - 14).length() - 8.0)) * 0.4, 0, 1)), "grass", "forest", "cobble", 0.42)
	p("manor", 0, -30); p("monument", 0, 14, 60, INF, 0.8); for i in 10: if i != 4 and i != 5: p("fence_iron", -13.5 + i * 3, 42)
	for s: float in [-1.0, 1.0]:
		p("lamp", s * 4.6, 36); p("lamp", s * 4.6, 24); p("lamp", s * 4.6, 2); p("lamp", s * 5, -10); p("deadtree", s * 15, 20, 40 * s); p("deadtree", s * 20, -6, 130 * s); p("arch", s * 24, 8, 90); p("bench", s * 9.5, 14, -90 * s); p("candelabra", s * 5.6, -14.6); p("oak", s * 28, 24, 30)
		for i in 5: p("fence_iron", s * 34, 38 - i * 3, 90); p("bush", s * (6 + i * 0.1), 30 - i * 5, i * 50)
	for i in 9: p(["grave", "grave_cross", "grave"][i % 3], -30 + (i % 3) * 2.8, 4 + (i / 3) * 3.6, rng.randf_range(-10, 10) - 90 * 0)
	p("chapel", 30, 2, -90); p("crystal", 30, 4.6, 0, INF, 0.7)
	var ok := func(x: float, z: float) -> bool: return (absf(x) > 38 or z < -46 or z > 46) and pd(x, z) > 4.5
	scatter(["fir_c", "fir_a", "fir_c", "deadtree"], 300, S, ok, 0.9, 1.4, true); scatter(["tuft", "fern"], 700, S, func(x: float, z: float) -> bool: return pd(x, z) > 3.6 and Vector2(x, z - 14).length() > 9.5 and not (absf(x) < 17 and z < -13), 0.7, 1.2, false, true); mountains(160, 100)
	door("В город", "town", "manor", 0, 51); door("Войти в особняк", "manor_hall", "start", 0, -17.8); mk("start", 0, 46, 0); mk("manor_hall", 0, -13, 180); mk("gate", 0, 38, 0); mk("fount", 3.6, 19.4, 200); mk("fount_b", 2.2, 20.6, 180); mk("garden", 24, 11.4, 180); mk("garden_b", 25.4, 12, 200); mk("graves", -27, 16.5, 180); mk("door", 0, -14.6, 0); mk("kassia", 5, -9.6, 20)
	item("page", "pg_manor", -27.2, 14.6, "letter", 0.15); item("herb", "hb9", 27.4, 8.6, "herb"); item("tea", "t5", 9.5, 13, "", 0.6); look("Родовое кладбище", "l_mgr", -26.6, 9.4, "Аргаст, Вейс, Аргаст… Даты смерти есть у всех. Но ни под одной плитой земля никогда не проседала."); look("Фонтан сестёр", "l_font", 0, 17.6, "Та же тройка, что и на площади. Только здесь средняя сестра — Морена — улыбается.")

func b_home() -> void:
	loc("home", "Дом бабушки", true, "wood", "home"); root_.ambient = Color("#b8aea2"); root_.ambient_energy = 0.8
	room(0, 0, 7.4, 6, 2.8, "wallpaper2", "parquet", "plaster", [["s", 1.6, 1.0], ["e", 0.6, 1.3], ["n", -1.8, 1.0]], "", "color_c9c4b8" if false else "parquet"); room(6.3, 0, 5, 6, 2.8, "plaster", "tile", "plaster", [["w", 0.6, 1.3]]); room(-0.9, -5.9, 5.6, 5.6, 2.8, "wallpaper", "parquet", "plaster", [["s", -0.9, 1.0]])
	p("fireplace", -3.2, 0.2, 90); p("sofa", -0.6, 0.2, -90); p("armchair", -1.8, 2.1, 160); p("rug", -1.7, 0.2, 90); p("shelf", 2.4, -2.72); p("shelf", 0.75, -2.72); p("clock_grand", -3.2, -2.6, 30); p("lamp_floor", -3.2, 2.5); p("radio", 3.3, 2.5, -120, 0.77); p("table_s", 3.2, 2.5); p("painting", -3.68, 0.2, 90, 2.35, 0.6); p("curtain_win", -1.0, 2.93, 180); p("curtain_win", 3.62, -1.4, -90)
	p("kitchen", 6.9, -2.65); p("fridge", 4.7, -2.6); p("table", 6.6, 1.2); p("chair", 6.1, 2.1, 180); p("chair", 7.1, 0.3); p("curtain_win", 8.73, 0.8, -90); p("painting", 6.4, 2.95, 180, 1.6, 0.6)
	p("bed", 0.7, -7.5); p("wardrobe", -3.2, -8.3); p("desk", -3.1, -5.2, 90); p("chair", -2.3, -5.2, -90); p("curtain_win", 1.83, -5.4, -90); p("rug", -0.6, -5.4, 0, 0.0, 0.8); p("lamp_floor", 1.4, -4.0); p("door_in", 1.6, 2.98, 180); for q: Array in [["book", 6.7, 1.1, 20, 0.77], ["book", 0.4, 0.2, 0, 0.0]]: if q[0] == "book" and q[1] > 1: p(q[0], q[1], q[2], q[3], q[4])
	door("Выйти в город", "town", "home", 1.6, 2.6); mk("start", 1.6, 1.8, 0); mk("town", 1.6, 1.8, 0); mk("desk", -2.4, -5.0, -90); mk("bed", -0.7, -7.0, 90); mk("window", 1.0, -5.4, 90); mk("sofa", -0.3, 1.5, -60); mk("kitchen", 5.6, 0.2, -90); mk("guest", 1.4, 0.4, -120); mk("guest_b", -0.4, 1.9, 60); mk("shelf", 1.6, -1.9, 0)
	use("bed", "Отдохнуть и сохраниться", -0.5, -7.4, {y = 0.7, reach = 0.5}); item("tea", "t6", 7.6, 1.3, "", 0.85); item("page", "pg_home", 2.3, -2.4, "letter", 1.25); look("Портрет", "l_port", -3.4, 0.2, "Бабушка Софья в молодости. На обороте: «1961. Последний год без снов».", 1.4); look("Напольные часы", "l_clock", -3.0, -2.4, "Идут безупречно, хотя завести их некому. На дверце — клеймо: «И. Вейс, Мглинск»."); look("Радиоприёмник", "l_radio", 3.1, 2.3, "Сквозь помехи — прогноз погоды: «…в Мглинске дождь». Диктор делает паузу и повторяет: «Дождь. Дождь. Дождь».", 0.9)

func b_school() -> void:
	loc("school", "Мглинская школа", true, "wood", "school"); root_.ambient = Color("#8f9aa2"); root_.ambient_energy = 0.85
	room(0, 0, 30, 4.6, 3.6, "plaster", "tile", "plaster", [["s", 0, 1.8, 2.7], ["n", -8, 1.2], ["n", 8, 1.6]], "", "parquet"); room(-8, -6.5, 11, 8, 3.6, "wallpaper2", "parquet", "plaster", [["s", 0, 1.2]]); room(8, -7.5, 14, 10, 3.6, "plaster", "parquet", "planks", [["s", 0, 1.6]], "", "parquet")
	for x: float in [-13, -10.8, -4.6, -2.4, 3.2, 13]: p("locker", x, -2.02)
	for x: float in [-12, -4.5, 4.5, 12]: p("curtain_win", x, 2.24, 180)
	for x: float in [-10, 0, 10]: p("chandelier", x, 0, 0, 2.2, 0.8)
	for x: float in [-9, 9]: p("bench", x, 1.7, 180)
	p("painting", -6, -2.2, 0, 1.8); p("painting", 5.6, -2.2, 0, 1.8); p("clock_grand", 1.4, -2.05); p("door_in", -0.5, 2.28, 180); p("door_in", 0.5, 2.28, 180)
	p("blackboard", -13.4, -6.5, 90); p("desk", -11.6, -6.5, 90); p("chair", -12.4, -6.5, 90); for i in 3: for j in 3: p("schooldesk", -9.4 + i * 2.1, -8.6 + j * 2.2, -90)
	p("curtain_win", -11, -10.42, 0); p("curtain_win", -8, -10.42, 0); p("curtain_win", -5, -10.42, 0); p("shelf", -3.0, -9.6, -90); p("chandelier", -8, -6.5, 0, 2.2, 0.8)
	for x: float in [2.4, 4.1, 5.8, 10.2, 11.9, 13.6]: p("shelf", x, -12.24)
	for z: float in [-9.6, -7.0, -4.6]: p("shelf", 1.25, z, 90); p("shelf", 14.75, z, -90)
	for x: float in [4.6, 11.6]: p("shelf", x, -9.2, 90); p("shelf", x + 0.45, -9.2, 90 + 180)
	p("table_long", 8, -7, 90, 0.0, 0.7); p("chair", 7.1, -8, 90); p("chair", 8.9, -6.4, -90); p("chair", 8.9, -8, -90); p("rug", 8, -7, 90, 0.0, 1.4); p("chandelier", 8, -7, 0, 2.1); p("lamp_floor", 13.6, -11.2); p("armchair", 12.9, -10.6, -40); p("gothic_win", 8, -12.38, 0, 0.3, 0.85); p("ladder" if false else "stool", 3.4, -10.4); p("clock_grand", 2.2, -3.0, 180)
	door("Выйти во двор", "town", "school", 0, 1.9); mk("start", 0, 1.0, 0); mk("town", 0, 1.0, 0); mk("tihon", 3.6, 0.6, -120); mk("rita", -11.0, -4.6, 110); mk("class", -9.0, -4.0, 60); mk("library", 8, -3.6, 0); mk("ilmar", 10.6, -4.6, 160); mk("ilmar_b", 8.4, -4.4, 0); mk("archive", 12.4, -9.0, 0); mk("hall_w", -11, 0, 90); mk("hall_e", 11, 0, -90); mk("rita_hurt", 10.4, -10.4, 90); mk("rita_v", 9.4, -9.6, 140)
	item("page", "pg_school", -3.4, -8.8, "letter", 1.2); item("tea", "t7", -11.5, -6.1, "", 0.85); item("tea", "t8", 8, -7.4, "", 0.65); item("gear", "gr4", 1.4, -1.5, "pendant_item", 0.2, "active.clock"); look("Школьная доска", "l_board", -12.9, -6.5, "Рита готовит урок: «Чума 1612 года. Почему город не вымер?» Под вопросом — рисунок: снежинка, огонь и круг.", 1.4); look("Стенд «Выпускники»", "l_grad", -6, -1.7, "Выпуск 1931 года. В третьем ряду стоит юноша, которого Вера могла бы поклясться, что видела вчера.", 1.5)

func b_cafe() -> void:
	loc("cafe", "Кафе «Маяк»", true, "wood", "home"); root_.ambient = Color("#c0ab94"); root_.ambient_energy = 0.8
	room(0, 0, 11, 8, 3.1, "brick", "planks", "planks", [["s", 3.2, 1.1]], "", "parquet"); p("counter", -2.4, -2.2); for i in 4: p("stool", -3.9 + i * 1.0, -1.2); p("shelf", -4.0, -3.72); p("shelf", -0.8, -3.72); p("fridge", -5.0, -3.4)
	for q: Array in [[-3.8, 2.0], [-0.6, 2.2], [3.6, -1.0]]: p("table_s", q[0], q[1]); p("chair", q[0] - 0.8, q[1], 90); p("chair", q[0] + 0.8, q[1], -90)
	p("fireplace", 5.05, 1.4, -90); p("armchair", 3.6, 2.6, 120); p("chandelier", -2.4, 1.4, 0, 1.9, 0.7); p("chandelier", 2.6, 0.2, 0, 1.9, 0.7); for x: float in [-3.6, 0.0]: p("curtain_win", x, 3.94, 180)
	p("painting", 2.4, -3.95, 0, 1.7); p("painting", 4.0, -3.95, 0, 1.6, 0.8); p("piano", 4.4, -3.4); p("door_in", 3.2, 3.98, 180); p("rug", 3.6, 1.0, 90)
	door("Выйти на улицу", "town", "cafe", 3.2, 3.6); mk("start", 3.2, 2.8, 0); mk("town", 3.2, 2.8, 0); mk("pavel", -2.4, -3.0, 0); mk("bar", -2.0, -0.5, 0); mk("gromov", -3.0, 2.0, -90); mk("gromov_s", -0.9, 0.6, 180); mk("dan", 1.6, 1.4, 160); mk("ilmar", 2.2, -1.4, -30); mk("rita", -0.4, -0.4, 200); mk("table", 1.4, -0.6, 60)
	item("tea", "t9", 3.6, -1.0, "", 0.85); look("Карта рейдов", "l_cafe", 2.4, -3.5, "Фотография старого маяка. «Какой маяк в горах?» — спрашивают туристы. «Тот, что зажигали, когда ложилась Мгла», — отвечает Павел.", 1.4)

func b_workshop() -> void:
	loc("workshop", "Часовая мастерская", true, "wood", "ilmar"); root_.ambient = Color("#a09ca8"); root_.ambient_energy = 0.75
	room(0, 0, 8.4, 6.4, 3.0, "wallpaper", "parquet", "planks", [["s", 2.2, 1.1]], "", "parquet"); for i in 4: p("clock_grand", -3.4 + i * 1.25, -2.9)
	p("clock_grand", -3.9, -1.2, 90); p("clock_grand", 3.9, -2.2, -90); p("desk", 1.9, -2.5); p("chair", 1.9, -1.7, 180); p("table", -2.4, 1.2, 90); p("lamp_floor", -3.7, 2.6); p("armchair", -0.6, 2.2, 190); p("rug", 0.2, 0.4); p("shelf", 3.95, 0.4, -90); p("cello", -3.6, 0.6, 70); p("curtain_win", -1.8, 3.14, 180); p("candelabra", 3.7, -1.0); p("painting", 0.6, -3.15, 0, 1.9, 0.8); p("door_in", 2.2, 3.18, 180); for q: Array in [[-2.3, 0.8], [-2.6, 1.5]]: p("pendant_item", q[0], q[1], 0, 0.77)
	door("Выйти на улицу", "town", "workshop", 2.2, 2.8); mk("start", 2.2, 2.0, 0); mk("town", 2.2, 2.0, 0); mk("ilmar", 0.2, -1.2, 10); mk("vera", 0.6, 0.7, 190); mk("cello", -2.6, 0.2, 60); mk("seat", -0.4, 1.4, 180)
	item("page", "pg_shop", 3.6, 0.9, "letter", 1.2); look("Стена часов", "l_clocks", -1.5, -2.4, "Все показывают разное время. Под каждыми — табличка с именем и датой. Это не часовые пояса. Это люди.", 1.5); look("Виолончель", "l_cello", -3.2, 0.6, "Струны новые, гриф вытерт до белизны. Сколько лет надо играть, чтобы так стереть чёрное дерево?", 0.8)

func b_manor_hall() -> void:
	loc("manor_hall", "Зал клана Инея", true, "stone", "manor"); root_.ambient = Color("#8088a0"); root_.ambient_energy = 0.8; root_.fog = Color("#1a1e2a"); root_.fog_density = 0.012
	room(0, 0, 18, 26, 7.0, "stonewall", "marble", "planks", [["s", 0, 2.4, 3.6], ["e", 3, 2.4, 3.2]], "", "parquet"); room(14.2, 3, 10, 10, 4.2, "wallpaper", "parquet", "planks", [["w", 0, 2.4, 3.2]], "", "parquet")
	for s: float in [-1.0, 1.0]:
		for i in 4: p("column", s * 5.6, -8.5 + i * 5.6, 0, 0.0, 1.0)
		for i in 3: if s < 0 or i != 1: p("gothic_win", s * 8.92, -8 + i * 7.6, -90 * s, 1.4)
		for i in 3: p("candelabra", s * 4.4, -6 + i * 6.0)
		p("candelabra", s * 2.4, -10.6)
	p("throne", 0, -11.4); p("rug_long", 0, 1.5); p("chandelier", 0, -4, 0, 4.4, 1.5); p("chandelier", 0, 6, 0, 4.4, 1.5); for x: float in [-4.6, 4.6]: p("gothic_win", x, -12.9, 0, 1.4); p("painting", x * 1.6, 12.9, 180, 2.4, 1.3)
	p("table_long", -7.3, 2, 90); for i in 4: p("chair", -8.3, -0.2 + i * 1.5, 90); p("door_in", -0.6, 12.95, 180); p("door_in", 0.6, 12.95, 180)
	p("piano", 14.2, -1.5); p("cello", 11.4, 6.8, 140); p("fireplace", 18.8, 3, -90); p("armchair", 16.6, 1.6, 60); p("armchair", 16.6, 4.6, 120); p("rug", 16.2, 3, 90, 0.0, 1.3); p("shelf", 12, 7.8, 180); p("shelf", 14, 7.8, 180); p("shelf", 16, 7.8, 180); p("chandelier", 14, 3, 0, 2.7); p("curtain_win", 17, -1.95, 0); p("painting", 11, -1.95, 0, 2.0)
	door("Выйти в парк", "manor", "manor_hall", 0, 12.4); mk("start", 0, 10.8, 0); mk("manor", 0, 10.8, 0); mk("severin", 0, -9.0, 0); mk("severin2", 0, -7.4, 0); mk("kassia", -3.0, -8.2, 30); mk("ilmar", 3.0, -7.8, -30); mk("center", 0, -5.4, 180); mk("dance", 0, 1.2, 180); mk("dance_b", 0, 0.2, 0); mk("salon", 13.4, 3.4, 60); mk("salon_b", 12.4, 5.6, 150); mk("salon_v", 13.6, 5.2, -110); mk("council_w", 3.4, -4.4, -60); mk("council_d", 2.6, -3.0, -80)
	item("page", "pg_hall", 15.2, 7.4, "letter", 1.2); item("tea", "t10", -7.3, 3.4, "", 0.9); look("Портрет основательницы", "l_mor", 7.4, 12.4, "Морена Аргаст. Кисть неизвестного мастера. Глаза дописаны позже — другой рукой и с большой нежностью.", 2.0); look("Трон", "l_thr", 1.6, -10.4, "Подлокотники исцарапаны изнутри. Кто бы ни сидел здесь, власть держала его крепче, чем он её.")

func b_sanctum() -> void:
	loc("sanctum", "Источник", true, "stone", "sanctum"); root_.ambient = Color("#5f8aa6"); root_.ambient_energy = 0.85; root_.fog = Color("#16303f"); root_.fog_density = 0.022; root_.env_override = "mist"
	var g := Geo.new(); g.q("rock", Vector3(-3.4, 0, 46), Vector3(3.4, 0, 46), Vector3(3.4, 0, 6), Vector3(-3.4, 0, 6), 3.0); put(g, "TunnelFloor", [[Vector3(0, -0.1, 26), Vector3(6.8, 0.2, 40)]])
	for i in 8:
		var z := 43.0 - i * 5.0; for s: float in [-1.0, 1.0]: p("rock_c", s * 4.9, z, rng.randf() * 360, -0.4, 1.35); p("rock_c", s * 4.6, z - 2.5, rng.randf() * 360, 1.7, 1.2)
		p("rock_c", 0, z, rng.randf() * 360, 3.6, 1.6); p("rock_c", 0, z - 2.5, rng.randf() * 360, 3.7, 1.6)
		if i % 2 == 0: for s: float in [-1.0, 1.0]: var b := Geo.new(); b.box("logs", Vector3(s * 2.5, 1.6, z), Vector3(0.3, 3.2, 0.3), 1.0); if s > 0: b.box("logs", Vector3(0, 3.2, z), Vector3(5.4, 0.3, 0.32), 1.0); put(b, "Beam", [[Vector3(s * 2.5, 1.6, z), Vector3(0.3, 3.2, 0.3)]])
	for s: float in [-1.0, 1.0]: cbox(Vector3(s * 3.3, 3, 26), Vector3(0.6, 8, 42))
	cbox(Vector3(0, 3, 46.2), Vector3(8, 8, 0.6)); p("crystal", -2.3, 33, 0, 0, 0.6); p("crystal", 2.4, 22, 90, 0, 0.7); p("crystal", -2.4, 12, 0, 0, 0.6); p("crate", 2, 41, 20); p("barrel", 2.2, 39.6)
	var f := Geo.new(); for i in 8: for j in 8: var x0 := -20.0 + i * 5; var z0 := -32.0 + j * 5; if Vector2(x0 + 2.5, z0 + 14.5).length() < 24: var t := Geo.new(); t.q("stonewall", Vector3(x0, 0, z0 + 5), Vector3(x0 + 5, 0, z0 + 5), Vector3(x0 + 5, 0, z0), Vector3(x0, 0, z0), 2.6); put(t, "Hall", [[Vector3(x0 + 2.5, -0.1, z0 + 2.5), Vector3(5, 0.2, 5)]])
	for i in 30:
		var a := i * TAU / 30; var x := sin(a) * 18.6; var z := -12 + cos(a) * 18.6; if absf(x) < 3.4 and z > 0: continue
		p("rock_c", x, z, rng.randf() * 360, -0.5, 1.5); p("rock_c", x * 1.05, -12 + cos(a) * 19.4, rng.randf() * 360, 2.6, 1.6); p("rock_c", x * 0.97, -12 + cos(a) * 18.2, rng.randf() * 360, 5.6, 1.7)
		var c := StaticBody3D.new(); c.name = "Ring"; c.collision_mask = 0; var k := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4.4, 10, 1); k.shape = bx; c.add_child(k); c.position = Vector3(sin(a) * 17.4, 4, -12 + cos(a) * 17.4); c.rotation.y = a; nav.get_node("Props").add_child(c, true)
	for i in 8: var a := i * TAU / 8 + 0.39; p("column", sin(a) * 12.6, -12 + cos(a) * 12.6, 0, 0.0, 1.15)
	p("spring", 0, -20); for i in 6: var a := i * TAU / 6 + 0.5; p("crystal", sin(a) * 15.6, -12 + cos(a) * 15.6, i * 50, 0.0, rng.randf_range(0.8, 1.6)); if i != 5: p("standing", sin(a + 0.5) * 15, -12 + cos(a + 0.5) * 15, rad_to_deg(a + 0.5) + 180, 0.0, 1.2)
	for q: Array in [["m1", -8, -8], ["m2", 8, -8], ["m3", 0, -3.0]]: use("mirror", "Повернуть зеркало", q[1], q[2], {uid = "", target = q[0], y = 0.0, prop = "mirror_stand", reach = 0.5, cond = "mirrors & !mirrors_done"})
	door("Подняться наружу", "forest", "sanctum", 0, 44.6); mk("start", 0, 42, 0); mk("forest", 0, 42, 0); mk("hall", 0, 4, 0); mk("center", 0, -11, 0); mk("spring", 0, -15.4, 0); mk("boss", 0, -17, 0); mk("ilmar", -3.2, -9.4, 170); mk("dan", 3.2, -9.4, -170); mk("sev", -5, -6.4, 160); mk("aga", 5, -6.4, -160); mk("mid", 0, 20, 0); mk("vera", 0, -13.4, 180); mk("f2", 0.3, -14.0, 0); mk("m1", -8, -8, 0)
	item("page", "pg_sanct", 2.2, 37.6, "letter", 0.12); item("tea", "t11", -1.8, 16, "", 0.3); item("tea", "t12", 1.8, 8.6, "", 0.3); item("amber", "am3", -13.4, -16, "pendant_item", 0.2)
