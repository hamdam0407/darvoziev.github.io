class_name Batcher
extends RefCounted
## Облегчает отрисовку локации при загрузке. Сцены остаются разобранными на предметы — их по-прежнему удобно править.
##  1. join     — неподвижные предметы с одним материалом склеиваются внутри клетки карты: одна отрисовка вместо десятков.
##     Тени отбрасывает отдельная невидимая сетка клетки: материалы ей не нужны, поэтому она всегда одна.
##  2. дальность — мелочь и средние предметы гаснут на расстоянии, большие видны всегда.
##  3. occlude  — невидимые «заслонки» внутри стен: что за ними, не рисуется. Готовит их dev/bake_occluders.gd.
const CELL := 16.0
const FAR_CELL := 40.0   ## для больших предметов под открытым небом
const SMALL := 1.7   ## предмет меньше — «мелочь», м
const MID := 4.5
static var on := true       ## выключается только проверками
static var stats := {}

static func run(l: Location) -> void:
	if not on or l.has_meta("batched"): return
	l.set_meta("batched", true); var t := Time.get_ticks_msec(); join(l); occlude(l); ranges(l); stats["ms"] = Time.get_ticks_msec() - t

static func _fixed(n: Node, l: Node) -> bool: # предмет никто не двигает и не прячет
	var p := n.get_parent()
	while p and p != l:
		if p.get_script() != null or not (p is Node3D or p.get_class() == "Node") or p is Node3D and not p.visible or p is CharacterBody3D or p is Skeleton3D: return false
		p = p.get_parent()
	return p == l
static func _mat_ok(m: Material) -> bool: # вода, листва и лава (свои шейдеры) остаются отдельно: им важно своё место
	return m is StandardMaterial3D and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not m.uv1_triplanar
static func size_of(b: AABB) -> int: var s := b.get_longest_axis_size(); return 0 if s < SMALL else (1 if s < MID else 2)

static func join(l: Location) -> void:
	var inv := l.global_transform.affine_inverse(); var G := {}; var W := {}; var used := {}; var was := 0; var R := {}; var refl := Looks.FLOOR.has(l.id)
	for m: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
		if not m.mesh is ArrayMesh or not m.visible or m.skin or m.get_script() or m.get_child_count() > 0 or m.mesh.get_blend_shape_count() > 0 or not _fixed(m, l): continue
		var x := inv * m.global_transform; var b := x * m.mesh.get_aabb()
		if x.basis.determinant() <= 0.0 or maxf(b.size.x, b.size.z) > CELL * 1.6: continue
		var fit := true
		for i in m.mesh.get_surface_count(): fit = fit and _mat_ok(m.get_active_material(i))
		if not fit: continue
		var c := b.get_center(); var z := size_of(b); var cs := FAR_CELL if z == 2 and not l.indoor and not l.id in ["w_station", "w_lab"] else CELL; var cell := Vector2i(floori(c.x / cs), floori(c.z / cs)); used[m] = 1
		for i in m.mesh.get_surface_count():
			var k := [m.get_active_material(i), cell, z, m.cast_shadow, (m.mesh as ArrayMesh).surface_get_format(i) & 0xFF, cs]; was += 1
			if not G.has(k): G[k] = []
			G[k].append([m.mesh, i, x])
			var lit: bool = k[0].shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or k[0].emission_enabled
			if refl and (z == 2 or lit) and k[0].transparency != BaseMaterial3D.TRANSPARENCY_ALPHA: # копия для отражения: только большое и светящееся
				var rk := [k[0], Vector2i(floori(c.x / 64.0 + 0.5), floori(c.z / 64.0 + 0.5)), k[4]]
				if not R.has(rk): R[rk] = []
				R[rk].append([m.mesh, i, x])
			if m.cast_shadow and k[0].transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
				var w := Vector2i(floori(c.x / CELL), floori(c.z / CELL))
				if not W.has(w): W[w] = []
				W[w].append([m.mesh, i, x])
	var root := Node3D.new(); root.name = "Batched"; l.add_child(root)
	for k: Array in G:
		var o := Vector3((k[1].x + 0.5) * k[5], 0, (k[1].y + 0.5) * k[5]); var st := _glue(G[k], Transform3D(Basis(), -o))
		st.set_material(k[0]); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.position = o; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("size", k[2]); root.add_child(mi)
	for k: Array in R: var st := _glue(R[k], Transform3D()); st.set_material(k[0]); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.layers = FloorMirror.ONLY; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("size", 2); root.add_child(mi)
	var sh := Node3D.new(); sh.name = "BatchedShadows"; l.add_child(sh)
	for w: Vector2i in W: var o := Vector3((w.x + 0.5) * CELL, 0, (w.y + 0.5) * CELL); var mi := _caster(_glue(W[w], Transform3D(Basis(), -o)).commit()); mi.position = o; sh.add_child(mi)
	for m: MeshInstance3D in used: m.free()
	stats["было"] = was; stats["стало"] = G.size()

static func _glue(parts: Array, back: Transform3D) -> SurfaceTool:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var raw := SurfaceTool.new(); raw.begin(Mesh.PRIMITIVE_TRIANGLES); var any := false
	for q: Array in parts: # сетки без индексов: сперва индексируем, иначе при склейке с обычными они пропадут
		if q[0].surface_get_format(q[1]) & Mesh.ARRAY_FORMAT_INDEX: st.append_from(q[0], q[1], back * q[2])
		else: raw.append_from(q[0], q[1], back * q[2]); any = true
	if any: raw.index(); st.append_from(raw.commit(), 0, Transform3D())
	return st
static var _dark: StandardMaterial3D
static var _cast := {}
static func _caster(m: Mesh) -> MeshInstance3D:
	if _dark == null: _dark = StandardMaterial3D.new(); _dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = _dark; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; return mi
## Предмет из нескольких материалов отбрасывает тень одной общей сеткой (сундуки, ящики, порталы)
static func one_shadow(mi: MeshInstance3D) -> void:
	var m := mi.mesh as ArrayMesh
	if not on or m == null or m.get_surface_count() < 2: return
	if not _cast.has(m):
		var P: Array = []
		for i in m.get_surface_count():
			var t := m.surface_get_material(i)
			if not (t is BaseMaterial3D and t.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA): P.append([m, i, Transform3D()])
		_cast[m] = _glue(P, Transform3D()).commit() if P.size() > 0 else null
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _cast[m]: mi.add_child(_caster(_cast[m]))

## Дальность видимости по размеру; вызывается и при смене качества
static func ranges(l: Location) -> void:
	var f := Settings.far()
	for m: GeometryInstance3D in l.get_node("Batched").get_children():
		var s: int = m.get_meta("size"); m.visibility_range_end = [f * 0.34 + 6.0, f * 0.75 + 6.0, 0.0][s]; m.visibility_range_end_margin = 3.0 if s < 2 else 0.0

static func occlude(l: Location) -> void:
	var p := "res://art/world/%s_occ.res" % l.id
	if not ResourceLoader.exists(p): return
	var o := OccluderInstance3D.new(); o.name = "Occluder"; o.occluder = load(p); l.add_child(o)
