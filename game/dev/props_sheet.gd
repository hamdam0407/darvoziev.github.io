extends SceneTree
# -- out.png шаг высота имена...
func _init(): _go()
func _go():
	await process_frame
	var a := OS.get_cmdline_user_args(); var N := Array(a).slice(3); if N.is_empty(): N = JSON.parse_string(FileAccess.get_file_as_string("res://art/props/props.json")).keys()
	var st := float(a[1]); var w := Node3D.new(); root.add_child(w); root.size = Vector2i(1600, 900); var c := int(ceil(sqrt(N.size() * 1.9)))
	var l := DirectionalLight3D.new(); w.add_child(l); l.rotation_degrees = Vector3(-42, 35, 0); l.light_energy = 1.1; l.shadow_enabled = true
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.35, .38, .42); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.6, .65, .75); e.environment.ambient_light_energy = .7; e.environment.tonemap_mode = 3; w.add_child(e)
	for i in N.size(): var p: Node3D = load("res://props/%s.tscn" % N[i]).instantiate(); w.add_child(p); p.position = Vector3((i % c - (c - 1) / 2.0) * st, 0, (i / c) * st * 1.1)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 30; var r: float = ceil(N.size() / float(c)); var L: float = maxf(c * st * 1.02, r * st * 1.3); cam.look_at_from_position(Vector3(0, L * .75 + float(a[2]), r * st * .5 + L * .95), Vector3(0, float(a[2]) * .5, r * st * .42))
	for q in 5: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
