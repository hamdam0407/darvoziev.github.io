extends SceneTree
# лист персонажей: -- out.png anim time cam(full|face) имена...
func _init(): _go()
func _go():
	await process_frame
	var a := OS.get_cmdline_user_args(); var names := Array(a).slice(4); var w := Node3D.new(); root.add_child(w); root.size = Vector2i(1600, 800)
	var l := DirectionalLight3D.new(); w.add_child(l); l.rotation_degrees = Vector3(-35, 40, 0); l.light_energy = .8; l.shadow_enabled = true
	var l2 := DirectionalLight3D.new(); w.add_child(l2); l2.rotation_degrees = Vector3(-20, -150, 0); l2.light_energy = .4; l2.light_color = Color(.6, .75, 1)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.25, .28, .32); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.6, .65, .75); e.environment.ambient_light_energy = .5; e.environment.tonemap_mode = 3; w.add_child(e)
	var face := a[3] == "face"; var step := .55 if face else .95; var i := 0; var anims := a[1].split(",")
	for n in names:
		var c: Node3D = load("res://characters/%s.scn" % n).instantiate(); w.add_child(c); c.position.x = (i - (names.size() - 1) / 2.0) * step; var p: AnimationPlayer = c.get_node("Anim"); p.play(anims[i % anims.size()]); p.seek(float(a[2]) * p.current_animation_length, true); p.pause()
		if face: var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]; c.position.y = 1.6 - (sk.get_bone_global_pose(sk.find_bone("head")).origin.y)
		i += 1
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 20 if face else 32
	if face: cam.look_at_from_position(Vector3(0, 1.68, names.size() * step * 1.5 + .2), Vector3(0, 1.66, 0))
	else: cam.look_at_from_position(Vector3(0, 1.3, maxf(4., names.size() * step * .95)), Vector3(0, .95, 0))
	for q in 4: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
