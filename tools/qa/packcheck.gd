extends SceneTree
# запускается поверх экспортированного пакета: всё ли грузится без исходников
func _init(): _go()
func _go():
	await process_frame
	var bad := 0; var n := 0; var dirs := ["res://characters", "res://scenes/locations", "res://props", "res://art/materials", "res://shaders", "res://audio/music", "res://audio/sfx", "res://audio/ambience", "res://ui/fonts"]
	for d in dirs:
		var c := 0
		for f in ResourceLoader.list_directory(d):
			if f.ends_with("/"): continue
			n += 1; c += 1; var r = load(d + "/" + f)
			if r == null: bad += 1; print("НЕТ ", d, "/", f)
			elif r is PackedScene: var x = r.instantiate(); if x == null: bad += 1; print("ПУСТО ", f)
			else: pass
			if d.ends_with("characters") and r: var x: Node = r.instantiate(); var m := x.find_children("*", "MeshInstance3D", true, false); if m.is_empty() or m[0].mesh == null: bad += 1; print("НЕТ МЕША ", f)
		print(d, " ", c)
	var v := 0; var lines := 0; var rx := RegEx.create_from_string("^([a-z]+)\\s*(?:\\(\\w+\\))?\\s*:\\s*(.+)$")
	for f in ["ch1", "ch2", "ch3", "ch4", "ch5", "side"]:
		var t := FileAccess.get_file_as_string("res://data/story/%s.txt" % f); if t == "": bad += 1; print("НЕТ СЦЕНАРИЯ ", f)
		for l in t.split("\n"):
			var m := rx.search(l.strip_edges())
			if m: lines += 1; if ResourceLoader.exists("res://audio/voice/%s.ogg" % (m.get_string(1) + "|" + m.get_string(2).strip_edges()).md5_text().substr(0, 12)): v += 1
	print("реплик ", lines, " озвучено ", v, " dev в пакете: ", ResourceLoader.exists("res://dev/playtest.gd"), "; ресурсов ", n, " ошибок ", bad); quit()
