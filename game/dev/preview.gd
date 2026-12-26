extends SceneTree
# godot --path game -s dev/preview.gd -- vera out.png
func _init(): _go()
func mat(n, c):
	if n.begins_with("hair"):
		var m = ShaderMaterial.new(); m.shader = load("res://shaders/hair.gdshader"); m.set_shader_parameter("tex", load("res://art/textures/hair.png")); m.set_shader_parameter("color", Color("#6a3a20"));
		if n == "haircap": m.set_shader_parameter("cut", -1.0); m.set_shader_parameter("color", Color("#3a2010"))
		return m
	if n == "skin":
		var m = ShaderMaterial.new(); m.shader = load("res://shaders/skin.gdshader"); m.set_shader_parameter("tex", load("res://art/characters/%s_skin.png" % c)); m.set_shader_parameter("norm", load("res://art/characters/%s_skin_n.png" % c)); return m
	var s = StandardMaterial3D.new(); s.roughness = .8
	if n == "lashes": s.albedo_texture = load("res://art/textures/lashes.png"); s.transparency = 1; s.cull_mode = 2
	elif n == "eye": s.albedo_texture = load("res://art/textures/eye_green.png"); s.roughness = .08
	elif ResourceLoader.exists("res://art/textures/%s.png" % n): s.albedo_texture = load("res://art/textures/%s.png" % n); s.normal_enabled = true; s.normal_texture = load("res://art/textures/%s_n.png" % n); s.albedo_color = {"knit": Color("#7a2f35"), "denim": Color("#2f4260"), "leather": Color("#4a2f20")}.get(n, Color.WHITE)
	elif FileAccess.file_exists("res://art/textures/%s.png" % n.split("_")[0]): s.albedo_texture = load("res://art/textures/%s.png" % n.split("_")[0]); s.albedo_color = Color(n.split("_")[1])
	elif n == "teeth": s.albedo_color = Color("#d8d0c0")
	return s
func _go():
	await process_frame
	var a = OS.get_cmdline_user_args(); var w = Node3D.new(); root.add_child(w); var i = 0
	var cam = Camera3D.new(); w.add_child(cam); cam.fov = 30
	var l = DirectionalLight3D.new(); w.add_child(l); l.rotation_degrees = Vector3(-35, 40, 0); l.light_energy = .75; l.shadow_enabled = true
	var l2 = DirectionalLight3D.new(); w.add_child(l2); l2.rotation_degrees = Vector3(-20, -150, 0); l2.light_energy = .35; l2.light_color = Color(.6, .75, 1)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.25, .28, .32); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.6, .65, .75); e.environment.ambient_light_energy = .45; e.environment.tonemap_mode = 3; w.add_child(e)
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_file("res://art/characters/%s.glb" % a[0], st); var n = d.generate_scene(st); w.add_child(n)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for k in m.mesh.get_surface_count(): m.set_surface_override_material(k, mat(m.mesh.surface_get_material(k).resource_name, a[0]))
		if a.size() > 2 and m.name == "Head": m.set("blend_shapes/" + a[2], 1.0)
	root.size = Vector2i(1500, 800); var out = Image.create(1500, 800, false, Image.FORMAT_RGB8)
	var H = 1.62
	for v in [[Vector3(0, .9, 4.2), Vector3(0, .85, 0), 0], [Vector3(.75, .95, -4), Vector3(0, .85, 0), 300], [Vector3(0, H, .95), Vector3(0, H - .06, 0), 600], [Vector3(.75, H, .6), Vector3(0, H - .06, 0), 1050]]:
		cam.look_at_from_position(v[0], v[1])
		for q in 3: await process_frame
		var im = root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var ww = 300 if v[2] < 600 else 450; out.blit_rect(im, Rect2i(750 - ww / 2, 0, ww, 800), Vector2i(v[2], 0))
	out.save_png(a[1]); quit()
