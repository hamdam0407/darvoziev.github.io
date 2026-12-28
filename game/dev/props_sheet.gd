extends SceneTree
## Лист объектов: -- out.png высота имена...
func _init(): _go()
func _go():
	await process_frame
	var a := OS.get_cmdline_user_args(); var names := Array(a).slice(2); var w := Node3D.new(); root.add_child(w); root.size = Vector2i(1600, 700); var S := float(a[1])
	var l := DirectionalLight3D.new(); w.add_child(l); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 1.; var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.12, .14, .18); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.6, .65, .75); e.environment.ambient_light_energy = .6; e.environment.tonemap_mode = 2; w.add_child(e)
	var x := 0.0; var xs: Array = []
	for n in names:
		var c: Node3D = load("res://props/%s.tscn" % n).instantiate(); w.add_child(c); var b: AABB = (c.get_node("Mesh") as MeshInstance3D).mesh.get_aabb(); x += b.size.x / 2 + S * .06; c.position = Vector3(x - b.get_center().x, 0, -b.size.z / 2); x += b.size.x / 2; xs.append(x)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 26; cam.far = 900; var D := maxf(S / .46, x / 1.05); cam.look_at_from_position(Vector3(x / 2, S * .75, D), Vector3(x / 2, S * .42, 0))
	for q in 4: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
