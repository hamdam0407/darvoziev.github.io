extends SceneTree
## Сцены объектов: godot --headless --path game -s dev/bake_props.gd
var mats := {}
func _init(): _go()
func mat(n: String) -> Material:
	if mats.has(n): return mats[n]
	var T := "res://art/textures/"; var p := n.split("_"); var s := StandardMaterial3D.new(); s.roughness = .9; s.metallic_specular = .25
	if n in ["fir", "leaves", "ivy", "fern", "tuft", "mleaf"]:
		var f := ShaderMaterial.new(); f.shader = load("res://shaders/foliage.gdshader"); f.set_shader_parameter("tex", load(T + (n if n != "mleaf" else "ivy") + ".png")); f.set_shader_parameter("sway", {"fir": .5, "tuft": 1.6, "fern": 1.0}.get(n, .9)); f.set_shader_parameter("tint", {"tuft": .55, "fern": .6, "mleaf": 2.2}.get(n, 1.)); ResourceSaver.save(f, "res://art/materials/%s.tres" % n); mats[n] = load("res://art/materials/%s.tres" % n); return mats[n]
	match p[0]:
		"tower": s.albedo_texture = load(T + "tower.png"); s.emission_enabled = true; s.emission_texture = load(T + "tower_e.png"); s.emission_energy_multiplier = 1.5; s.roughness = .35; s.metallic = .2
		"neon": s.albedo_texture = load(T + n + ".png"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(1.5, 1.5, 1.5)
		"shop", "signs2": s.albedo_texture = load(T + n + ".png"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(1.25, 1.25, 1.25)
		"bone": s.albedo_texture = load(T + "plaster.png"); s.albedo_color = Color("#b8a684"); s.vertex_color_use_as_albedo = true; s.normal_enabled = true; s.normal_texture = load(T + "bark_n.png"); s.normal_scale = .5; s.roughness = .75
		"glowwin": s.albedo_color = Color("#7affc8") * .8; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"runeglow": s.albedo_texture = load(T + "rune.png"); s.albedo_color = Color("#7affd8"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		"mwing": s.albedo_texture = load(T + "glow.png"); s.albedo_color = Color("#9affd8"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		"tankglass": s.albedo_color = Color(.45, .9, .85, .22); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = .05; s.metallic_specular = .9; s.rim_enabled = true
		"screen": s.albedo_texture = load(T + "neon_4.png"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"lavaglow": s.albedo_texture = load(T + "lava.png"); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(1.4, 1.4, 1.4)
		"ice": s.albedo_texture = load(T + "ice.png"); s.normal_enabled = true; s.normal_texture = load(T + "ice_n.png"); s.roughness = .12; s.metallic_specular = .8; s.emission_enabled = true; s.emission = Color("#1c4a66"); s.emission_energy_multiplier = .5; s.rim_enabled = true; s.rim = .5
		"color": s.vertex_color_use_as_albedo = true; s.roughness = .75
		"emis": s.vertex_color_use_as_albedo = true; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(1.6, 1.6, 1.6)
		"glass": s.albedo_color = Color("#1c2630") if p.size() == 1 else Color("#22344a"); s.roughness = .08; s.metallic = .35; s.metallic_specular = .8; if p.size() > 1: s.emission_enabled = true; s.emission = Color("#182a44"); s.emission_energy_multiplier = .8
		"glasslit": s.albedo_color = Color("#c98a48"); s.roughness = .2; s.emission_enabled = true; s.emission = Color("#ffac58"); s.emission_energy_multiplier = 1.25
		"mirror": s.albedo_color = Color("#9fb4c4"); s.metallic = 1.; s.roughness = .05; s.emission_enabled = true; s.emission = Color("#2c4a60")
		"crystal": s.albedo_color = Color("#7fd4ff"); s.roughness = .05; s.metallic_specular = .9; s.emission_enabled = true; s.emission = Color("#3fa8e0"); s.emission_energy_multiplier = 1.6; s.rim_enabled = true
		"gold": s.albedo_color = Color("#a57e38"); s.metallic = .75; s.roughness = .35
		"paint": s.albedo_color = Color("#" + p[1]) if p.size() > 1 else Color(1.7, 1.7, 1.7); s.vertex_color_use_as_albedo = p.size() == 1; s.roughness = .22; s.metallic = .3; s.metallic_specular = .6
		"sign": s.albedo_texture = load(T + n + ".png"); s.roughness = .7
		_:
			s.albedo_texture = load(T + p[0] + ".png"); s.vertex_color_use_as_albedo = true
			if FileAccess.file_exists(T + p[0] + "_n.png"): s.normal_enabled = true; s.normal_texture = load(T + p[0] + "_n.png")
			if p.size() > 1: s.albedo_color = Color("#" + p[1])
			if p[0] == "metal": s.albedo_color = Color("#8a8f94"); s.metallic = .7; s.roughness = .4
			if p[0] in ["hull", "panel", "labtile"]: s.roughness = .42; s.metallic = .35; s.metallic_specular = .5
			if p[0] in ["parquet", "marble", "slab"]: s.roughness = .35; s.metallic_specular = .45
			if p[0] in ["leather", "silk"]: s.roughness = .45
			if p[0] == "books": s.roughness = .7
	var path := "res://art/materials/p_%s.tres" % n; ResourceSaver.save(s, path); mats[n] = load(path); return mats[n]
func _go():
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://props")); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/meshes"))
	var J: Dictionary = {}
	if not OS.get_cmdline_user_args().has("rift"): J.merge(JSON.parse_string(FileAccess.get_file_as_string("res://art/props/props.json")))
	J.merge(JSON.parse_string(FileAccess.get_file_as_string("res://art/props/rift.json")))
	for n in J:
		var g: Node = load("res://art/props/%s.glb" % n).instantiate(); var src: MeshInstance3D = g.find_children("*", "MeshInstance3D", true, false)[0]; var mesh: ArrayMesh = src.mesh.duplicate(true)
		for k in mesh.get_surface_count(): mesh.surface_set_material(k, mat(mesh.surface_get_material(k).resource_name))
		var mp := "res://art/meshes/%s.res" % n; ResourceSaver.save(mesh, mp, ResourceSaver.FLAG_COMPRESS); mesh = load(mp)
		var b := StaticBody3D.new(); b.name = n; b.collision_layer = 1; b.collision_mask = 0; var mi := MeshInstance3D.new(); mi.name = "Mesh"; mi.mesh = mesh; b.add_child(mi); mi.owner = b
		for c in J[n].col:
			var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(c.s[0], c.s[1], c.s[2]); cs.shape = bx; var m: Array = c.m; cs.transform = Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]), Vector3(m[6], m[7], m[8])), Vector3(c.p[0], c.p[1], c.p[2])); b.add_child(cs, true); cs.owner = b
		for l in J[n].lights:
			var o := OmniLight3D.new(); o.name = "Light"; o.position = Vector3(l.p[0], l.p[1], l.p[2]); o.light_color = Color(l.c); o.light_energy = l.e; o.omni_range = l.r; o.omni_attenuation = 1.3; o.distance_fade_enabled = true; o.distance_fade_begin = 24; o.distance_fade_length = 10; b.add_child(o, true); o.owner = b
		var ps := PackedScene.new(); ps.pack(b); ResourceSaver.save(ps, "res://props/%s.tscn" % n)
	print("объекты: ", J.size(), " материалы: ", mats.size()); quit()
