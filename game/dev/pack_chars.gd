extends SceneTree
## Готовит персонажей к упаковке: округляет координаты до 1/16384 м и пишет сцены без внутреннего сжатия — APK сжимает их сам и лучше.
## godot --headless -s dev/pack_chars.gd  (повторный запуск безвреден)
func _q(b: PackedByteArray, from: int, n: int, k: float) -> PackedByteArray: # n чисел float32 начиная с байта from
	var f := b.slice(from, from + n * 4).to_float32_array()
	for i in f.size(): f[i] = roundf(f[i] * k) / k
	return f.to_byte_array()
func _w(b: PackedByteArray, mask: int) -> PackedByteArray: # младшие биты 16-битных чисел в ноль
	for i in range(0, b.size(), 2): b[i] = b[i] & mask
	return b
func _verts(b: PackedByteArray, n: int, sets: int) -> PackedByteArray:
	var o := PackedByteArray(); var st := b.size() / sets
	for s in sets: o.append_array(_q(b, s * st, n * 3, 16384.0)); o.append_array(_w(b.slice(s * st + n * 12, (s + 1) * st), 0xF0))
	return o
func _mesh(a: ArrayMesh) -> void:
	var S: Array = a.get("_surfaces"); var bs := a.get_blend_shape_count()
	for s: Dictionary in S:
		var n: int = s.vertex_count
		if (int(s.format) >> 29) & 1 or (s.vertex_data as PackedByteArray).size() < n * 12: continue
		s.vertex_data = _verts(s.vertex_data, n, 1)
		if bs > 0 and s.has("blend_shapes"): s.blend_shapes = _verts(s.blend_shapes, n, bs)
	a.set("_surfaces", S)
func _init() -> void:
	for d: String in ["art/world", "art/meshes", "art/props"]:
		for f: String in DirAccess.get_files_at("res://" + d):
			if not f.ends_with(".res"): continue
			var r: Resource = load("res://%s/%s" % [d, f])
			if r is ArrayMesh: _mesh(r)
			ResourceSaver.save(r, "res://%s/%s" % [d, f], 0)
	for f: String in DirAccess.get_files_at("res://characters"):
		if not f.ends_with(".scn"): continue
		var p := "res://characters/" + f; var root: Node = (load(p) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var a := m.mesh as ArrayMesh
			if a == null: continue
			_mesh(a)
		var ps := PackedScene.new(); ps.pack(root); var e := ResourceSaver.save(ps, p, 0); if e != OK: printerr("не сохранено ", p, " ", e)
		root.free()
	print("готово"); quit()
