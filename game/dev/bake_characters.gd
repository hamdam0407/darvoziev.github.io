extends SceneTree
## Собирает готовые сцены персонажей: godot --headless --path game -s dev/bake_characters.gd
const HAIR := {vera="#5a2f1a", ilmar="#1c1613", severin="#b9b6b2", kassia="#b89a68", dan="#2a1a11", agata="#9a958f", rita="#9a5220", tihon="#cfcbc4", gromov="#40301f", pavel="#5e3e24", townm="#4a4038", townf="#33241b", mistress="#e6edf2", bran="#6a3418", yara="#1c1613", kai="#20202c", orvin="#d6d0c6", astra="#e6e2da", eon="#eef0ff", neira="#2c3648", nulla="#f2eefa"}
const EYES := {vera="green", ilmar="gold", severin="gold", kassia="red", dan="amber", agata="amber", rita="brown", tihon="blue", gromov="grey", pavel="hazel", townm="blue", townf="brown", mistress="blue", shade="red", bran="hazel", yara="grey", kai="amber", orvin="blue", astra="blue", eon="blue", neira="green", nulla="red"}
const COLD := {ilmar=0.75, severin=0.95, kassia=0.9, mistress=1.0, eon=0.55, nulla=0.8}
var mats := {}
func _init(): _go()
func shader(path: String, p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(path)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func keep(n: String, m: Material) -> Material:
	var path := "res://art/materials/%s.tres" % n
	ResourceSaver.save(m, path); mats[n] = load(path); return mats[n]
func mat(n: String, c: String) -> Material:
	var key := n
	if n in ["skin", "hair", "haircap", "eye"]: key = "%s_%s" % [c, n]
	if c == "mistress" and n.begins_with("silk"): key = "mistress_silk"
	if c == "shade" and n in ["skin", "teeth", "tongue", "lashes"]: key = "shade_body"
	if mats.has(key): return mats[key]
	var T := "res://art/textures/"
	match n if key != "shade_body" and key != "mistress_silk" else key:
		"skin": return keep(key, shader("res://shaders/skin.gdshader", {tex = load("res://art/characters/%s_skin.png" % c), norm = load("res://art/characters/%s_skin_n.png" % c), cold = COLD.get(c, 0.0)}))
		"hair": return keep(key, shader("res://shaders/hair.gdshader", {tex = load(T + "hair.png"), color = Color(HAIR[c])}))
		"haircap": return keep(key, shader("res://shaders/hair.gdshader", {tex = load(T + "hair.png"), color = Color(HAIR[c]).darkened(0.45), cut = -1.0}))
		"shade", "shade_body", "mistress_silk": return keep(key, shader("res://shaders/shade.gdshader", {noise = load(T + "noise.png"), rag = 0.12 if n == "skin" else (0.45 if c == "mistress" else 1.25), base = Color("#6f8496") if c == "mistress" else Color("#06080b"), edge = Color("#8fd4ff") if c == "mistress" else Color("#4f9fd0")}))
	if n == 'x' or n == '': print('пустой материал у ', c); return null
	var s := StandardMaterial3D.new(); s.roughness = 0.85; s.metallic_specular = 0.3
	match n:
		"leaves": return keep("leaves_rig", shader("res://shaders/foliage.gdshader", {tex = load(T + "ivy.png"), sway = 0.0, tint = 1.6}))
		"lashes": s.albedo_texture = load(T + "lashes.png"); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"eye":
			s.albedo_texture = load(T + "eye_%s.png" % EYES[c]); s.roughness = 0.06; s.metallic_specular = 0.6; s.albedo_color = Color(.85, .85, .85)
			if COLD.has(c) or c == "shade": s.emission_enabled = true; s.emission_texture = s.albedo_texture; s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; s.emission = Color.WHITE; s.emission_energy_multiplier = 3.0 if c == "shade" else 0.12
		"teeth": s.albedo_color = Color("#c9c0b0"); s.roughness = .3
		"tongue": s.albedo_color = Color("#8a4444"); s.roughness = .4
		"metal": s.albedo_color = Color("#9aa0a6"); s.metallic = .8; s.roughness = .35
		"gold": s.albedo_color = Color("#b48a3c"); s.metallic = .8; s.roughness = .35
		_:
			var p := n.split("_")
			if p.size() < 2: print("нет цвета: ", n, " у ", c); return null
			s.albedo_color = Color("#" + p[1])
			if p[0] == "glow": s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color("#" + p[1]) * 1.08; s.albedo_color.a = 1.0
			elif p[0] == "gem": s.roughness = .05; s.emission_enabled = true; s.emission = s.albedo_color; s.emission_energy_multiplier = .8
			else:
				s.albedo_texture = load(T + p[0] + ".png"); s.normal_enabled = true; s.normal_texture = load(T + p[0] + "_n.png"); s.normal_scale = .7; s.cull_mode = BaseMaterial3D.CULL_DISABLED
				if p[0] == "metal": s.metallic = .55; s.roughness = .38; s.metallic_specular = .55; s.cull_mode = BaseMaterial3D.CULL_BACK
				if p[0] in ["rock", "sandstone", "bark"]: s.cull_mode = BaseMaterial3D.CULL_BACK; s.albedo_color = s.albedo_color * {"rock": 2.1, "bark": 2.6, "sandstone": 1.15}[p[0]]; s.albedo_color.a = 1.0; s.normal_scale = 1.0
				if p[0] == "leather": s.roughness = .5; s.metallic_specular = .45
				if p[0] == "silk": s.roughness = .38; s.metallic_specular = .5
	return keep(key, s)
## Готовая сцена не ссылается на исходный GLB: в APK исходники не попадают
func own(n: Node, r: Node) -> void:
	for c in n.get_children(): c.scene_file_path = ""; c.owner = r; own(c, r)
func store(r: Node, n: String) -> void:
	own(r, r); var ps := PackedScene.new(); ps.pack(r); ResourceSaver.save(ps, "res://characters/%s.scn" % n, ResourceSaver.FLAG_COMPRESS)
func _go():
	await process_frame
	var lib := AnimationLibrary.new(); var an: Node = load("res://art/characters/anims.glb").instantiate(); var ap: AnimationPlayer = an.find_children("*", "AnimationPlayer")[0]
	for a in ap.get_animation_list():
		var x: Animation = ap.get_animation(a).duplicate(true); var nm := str(a).trim_suffix("-loop"); x.loop_mode = Animation.LOOP_LINEAR if nm in ["idle", "walk", "walk_m", "run", "sad_walk", "sneak", "talk1", "talk2", "angry", "guard", "kneel", "lie", "sit", "embrace", "crossed", "hover", "block", "fall", "stun", "hero"] else Animation.LOOP_NONE
		for i in range(x.get_track_count() - 1, -1, -1):
			var tp := x.track_get_path(i); x.track_set_path(i, NodePath("Skeleton3D:" + str(tp).get_slice(":", 1)))
		lib.add_animation(nm, x)
	ResourceSaver.save(lib, "res://art/characters/anims.res", ResourceSaver.FLAG_COMPRESS); lib = load("res://art/characters/anims.res")
	var only := OS.get_cmdline_user_args() # можно пересобрать только нужных: ... -- bran kai
	for f in DirAccess.get_files_at("res://art/characters"):
		if only.size() > 0 and not f.trim_suffix(".glb") in only: continue
		if not f.ends_with(".glb") or f in ["anims.glb", "wolf.glb"]: continue
		var c := f.trim_suffix(".glb"); var root3 := Node3D.new(); root3.name = c; var m: Node3D = load("res://art/characters/" + f).instantiate(); m.name = "Model"; root3.add_child(m); m.owner = root3; root3.set_editable_instance(m, true)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count(): mi.set_surface_override_material(k, mat(mi.mesh.surface_get_material(k).resource_name, c))
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var p := AnimationPlayer.new(); p.name = "Anim"; root3.add_child(p); p.owner = root3; p.root_node = p.get_path_to(sk.get_parent()) if false else NodePath("../" + str(root3.get_path_to(sk.get_parent()))); p.add_animation_library("", lib)
		store(root3, c)
	if only.size() > 0 and not "wolf" in only: print("собрано: ", only); quit(); return
	var wr := Node3D.new(); wr.name = "wolf"; var wm: Node3D = load("res://art/characters/wolf.glb").instantiate(); wm.name = "Model"; wm.scale = Vector3.ONE * 0.0155; wr.add_child(wm); wm.owner = wr; wr.set_editable_instance(wm, true)
	var fur := StandardMaterial3D.new(); fur.albedo_texture = load("res://art/characters/wolf_fur.png"); fur.roughness = .95; fur.normal_enabled = true; fur.normal_texture = load("res://art/textures/bark_n.png"); fur.normal_scale = .3; fur.uv1_scale = Vector3.ONE; fur.rim_enabled = true; fur.rim = .35
	var wmi: MeshInstance3D = wm.find_children("*", "MeshInstance3D", true, false)[0]; wmi.set_surface_override_material(0, keep("wolf_fur", fur)); wmi.set_surface_override_material(1, keep("wolf_hair", shader("res://shaders/hair.gdshader", {tex = load("res://art/textures/hair.png"), color = Color("#7d8184"), cut = 0.3}))); var wap: AnimationPlayer = wm.find_children("*", "AnimationPlayer")[0]
	var wl := AnimationLibrary.new()
	for a in wap.get_animation_list():
		var x: Animation = wap.get_animation(a).duplicate(true); x.loop_mode = Animation.LOOP_LINEAR; wl.add_animation({"Survey": "idle", "Walk": "walk", "Run": "run"}.get(str(a), str(a).to_lower()), x)
	ResourceSaver.save(wl, "res://art/characters/wolf_anims.res"); var wp := AnimationPlayer.new(); wp.name = "Anim"; wr.add_child(wp); wp.owner = wr; wp.root_node = NodePath("../Model"); wp.add_animation_library("", load("res://art/characters/wolf_anims.res"))
	store(wr, "wolf")
	print("персонажи собраны, материалов: ", mats.size()); quit()
