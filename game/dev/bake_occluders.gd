extends Node
## Заслонки для скрытия невидимого: godot --headless res://dev/bake_occluders.tscn  (после каждой перестройки миров)
## Берёт коробки столкновений и оставляет только те, что целиком лежат за настоящими стенами: луч сквозь коробку обязан упереться в видимую сетку.
const MIN := 1.6
func _ready() -> void:
	for f: String in DirAccess.get_files_at("res://scenes/locations"):
		var l: Node3D = load("res://scenes/locations/" + f).instantiate(); var V := PackedVector3Array(); var I := PackedInt32Array(); var n := 0; var all := 0; var cache := {}
		for b: StaticBody3D in l.find_children("*", "StaticBody3D", true, false):
			var tm: Array = []
			for m in b.get_children():
				if not m is MeshInstance3D or not m.mesh: continue
				var solid := ArrayMesh.new()   # стекло и листва не заслоняют
				for i in m.mesh.get_surface_count():
					var mt: Material = m.get_active_material(i); if mt is StandardMaterial3D and mt.transparency == 0: solid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.mesh.surface_get_arrays(i))
				if solid.get_surface_count() > 0: tm.append([solid.generate_triangle_mesh(), m.transform.affine_inverse()])
			if tm.is_empty(): continue
			for c in b.get_children():
				if not c is CollisionShape3D or not c.shape is BoxShape3D: continue
				all += 1; var h: Vector3 = c.shape.size / 2.0; var ax := h.max_axis_index(); var mn := h.min_axis_index(); var mid := 3 - ax - mn if ax != mn else 0
				if h[mid] * 2.0 < MIN: continue
				h -= Vector3.ONE * minf(0.04, h[mn] * 0.3); if not _solid(tm, c.transform, h): continue
				var x: Transform3D = c.transform; var p: Node = b
				while p and p != l: x = p.transform * x if p is Node3D else x; p = p.get_parent()
				var o := V.size(); n += 1
				for i in 8: V.append(x * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
				for q: int in [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5]: I.append(o + q)
		var path := "res://art/world/%s_occ.res" % l.id
		if n > 0: var r := ArrayOccluder3D.new(); r.set_arrays(V, I); ResourceSaver.save(r, path)
		print("> ", l.id, ": заслонок ", n, " из ", all); l.free()
	get_tree().quit()
## Сквозь коробку пускаем лучи по всем трём осям: каждый должен встретить стену не дальше противоположной грани
func _solid(tm: Array, x: Transform3D, h: Vector3) -> bool:
	var thin: bool = h[h.min_axis_index()] < 0.2
	for a in 3:
		if h[h.min_axis_index()] < 0.2 and a != h.min_axis_index(): continue   # тонкой стене хватает проверки поперёк
		var u := (a + 1) % 3; var v := (a + 2) % 3
		for i in 9: for j in 9:
			var p := Vector3.ZERO; p[u] = h[u] * (i / 4.0 - 1.0) * 0.98; p[v] = h[v] * (j / 4.0 - 1.0) * 0.98; var ok := false
			for s: float in [1.0, -1.0]:
				var d := Vector3.ZERO; d[a] = s; var from := p - d * (h[a] + 0.35); ok = false
				for t: Array in tm:
					var k: Transform3D = t[1] * x; var hit: Dictionary = t[0].intersect_ray(k * from, (k.basis * d).normalized())
					if not hit.is_empty() and (k * from).distance_to(hit.position) <= (h[a] * 2.0 + 0.35) * k.basis.get_scale().x: ok = true; break
				if ok == thin: break   # тонкой стене довольно видимой стороны, толстой нужны обе
			if not ok: return false
	return true
