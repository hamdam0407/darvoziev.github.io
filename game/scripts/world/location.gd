class_name Location
extends Node3D
## Корень игровой локации. Сцены лежат в scenes/locations и редактируются в редакторе Godot.
static var current: Location
@export var id := ""
@export var title := ""
@export var indoor := false
@export var surface := "stone"
@export var ambient := Color("#8a90a0")
@export var ambient_energy := 0.5
@export var fog := Color("#20242c")
@export var fog_density := 0.0
@export var music := "town"
@export var env_override := ""
@export var paved: Array[Rect2] = []   ## участки с твёрдым покрытием (звук шагов)
var player: Player
var weather: Weather
var env_name := ""

func _enter_tree() -> void: current = self
func _exit_tree() -> void: if current == self: current = null

func begin(env: String) -> void:
	env_name = env_override if env_override != "" else env
	if weather: weather.free()
	weather = Weather.new(); add_child(weather); weather.setup(env_name, indoor)
	if indoor: weather.env.environment = Weather.indoor_env(ambient, ambient_energy, fog, fog_density)
	Batcher.run(self); Looks.run(self); Looks.grade(self); _ranges()
	if not Settings.changed.is_connected(_requality): Settings.changed.connect(_requality)
	var budget := 0
	for l in find_children("Light*", "OmniLight3D", true, false):
		l.visible = indoor or is_dark() or env_name in ["dusk_rain", "dusk"]
		if l.has_meta("fl"): continue
		if indoor: l.light_energy *= 0.5; l.light_color = l.light_color.lerp(Color("#ffe6cc"), 0.45)
		if l.get_parent().scene_file_path.contains("campfire") or l.get_parent().scene_file_path.contains("fireplace"): l.set_meta("fl", true); _flicker(l); FX.flame(l.get_parent(), l.get_parent().scene_file_path.contains("fireplace"))
		l.set_meta("fl", true)
		if Settings.quality == 2 and indoor and budget < 2 and l.light_energy > 2.5: l.shadow_enabled = true; budget += 1
	Sound.ambience(_amb())
func _ranges() -> void:
	var far := Settings.far()
	for n in find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("glow"): continue
		var mm: MultiMesh = n.multimesh; mm.visible_instance_count = int(mm.instance_count * (Settings.density() if n.has_meta("thin") else 1.0)); n.visibility_range_end = (far if not n.has_meta("thin") else far * 0.38)
func _requality() -> void:
	_ranges(); if has_node("Batched"): Batcher.ranges(self)
	if weather: weather.requality()
	if has_node("Mirror"): get_node("Mirror").apply()
func is_dark() -> bool: return id in ["sanctum", "forest", "camp", "town", "manor"] and Weather.P.get(env_name, {}).get("dark", false) or id == "sanctum" or (id.begins_with("w_") and Weather.P.get(env_name, {}).get("dark", false))
func _amb() -> Dictionary:
	var e: Dictionary = Weather.P.get(env_name, {}); var r: float = e.get("rain", 0.0); var a := {}
	if indoor:
		if id == "sanctum": return {cave = -8.0}
		if Weather.P.get(Director.stage_env(), {}).get("rain", 0.0) > 0.0: a["rain_in"] = -13.0
		a["room"] = -20.0; if id in ["home", "manor_hall", "cafe"]: a["fire"] = -18.0
		return a
	if r > 0.0: a["rain"] = -9.0 - (1.0 - r) * 8.0
	a["wind"] = -20.0 + 10.0 * float(e.get("wind", 0.3))
	if id in ["forest", "camp"]: a["forest_night" if e.get("dark", false) else "forest"] = -13.0
	return a
func _flicker(l: OmniLight3D) -> void:
	var e := l.light_energy; var t := create_tween().set_loops(); for i in 5: t.tween_property(l, "light_energy", e * randf_range(0.75, 1.15), randf_range(0.07, 0.2))

func marker(n: String) -> Node3D:
	var m := get_node_or_null("Markers/" + n); return m if m else get_node("Markers/start")
func has_marker(n: String) -> bool: return has_node("Markers/" + n)
func surface_at(p: Vector3) -> String:
	if not indoor and float(Weather.P.get(env_name, {}).get("ground", 0.0)) > 0.0: return "snow"
	for r in paved: if r.has_point(Vector2(p.x, p.z)): return "stone"
	return surface

func enemies() -> Array: return get_tree().get_nodes_in_group("enemy").filter(func(e: Enemy) -> bool: return not e.dead)
func nearest_enemy(p: Vector3, r: float) -> Enemy:
	var best: Enemy = null
	for e: Enemy in enemies(): var q := e.global_position.distance_to(p); if q < r and (e.st != Enemy.S.IDLE or q < e.aggro): r = q; best = e
	return best
func spawn_enemy(kind: String, p: Vector3, alert := false) -> Enemy:
	var e := Enemy.new(); e.kind = kind; e.position = ground(p); add_child(e); e.defeated.connect(Director.enemy_down); if alert: e.aggro = 60.0
	return e
func npc(cid: String) -> NPC:
	for n: NPC in get_tree().get_nodes_in_group("npc"): if n.char_id == cid and not n.is_queued_for_deletion(): return n
	return null
func spawn_npc(cid: String, p: Vector3, yaw := 0.0) -> NPC:
	var n := NPC.new(); n.setup(cid); n.title = StoryData.NAMES.get(cid, cid); n.position = ground(p); n.visual.rotation.y = yaw; add_child(n); return n
func ground(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * (1.2 if indoor else 14.0), p + Vector3.DOWN * 20.0, 1); var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position + Vector3.UP * 0.03 if h and absf(h.position.y - p.y) < 6.0 else p
func drop(item: String, p: Vector3) -> void: var i := Interactable.new(); i.kind = "item"; i.target = item; i.label = "Взять: %s" % StoryData.ITEMS[item].name; i.prop = "herb" if item == "herb" else ""; add_child(i); i.global_position = p + Vector3.UP * 0.3
func portal_to(loc: String) -> Node3D:
	for n: Interactable in get_tree().get_nodes_in_group("interact"): if n.kind == "portal" and n.target == loc: return n
	return null
