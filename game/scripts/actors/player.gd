class_name Player
extends Actor
## Вера: управление от третьего лица, серия ударов, уклонение, Свет хранительницы.
signal died
var cam: CameraRig
var stamina := 100.0
var light_cd := 0.0
var busy := 0.0
var inv_t := 0.0
var combo := 0
var combo_t := 0.0
var queued := false
var strike := -1.0
var heavy := false
var dodge_v := Vector3.ZERO
var dead := false
var locked := false        # управление отключено (диалог, кат-сцена)
var combat_t := 0.0
var near: Node3D = null    # ближайший объект взаимодействия
var _scan := 0.0
var _lamp: OmniLight3D
var _hint_t := 0.0

func _ready() -> void:
	setup("vera"); collision_layer = 2; collision_mask = 1 | 8; add_to_group("player"); visual.play("idle", 0.0)
	_lamp = OmniLight3D.new(); _lamp.light_color = Color("#bfe0ff"); _lamp.light_energy = 0.0; _lamp.omni_range = 8.0; _lamp.omni_attenuation = 1.2; add_child(_lamp); _lamp.position = Vector3(0, 1.4, 0)
	set_lantern(Game.flags.get("lantern", false)); Game.state_changed.connect(func() -> void: set_lantern(Game.flags.get("lantern", false)))

var _lantern := false
func set_lantern(on: bool) -> void:
	var loc := Location.current; var want: bool = on and loc != null and loc.is_dark()
	if want == _lantern: return
	_lantern = want
	if want: visual.attach("lantern", "lantern", "pelvis", Vector3(-0.2, -0.12, 0.06), Vector3.ZERO, 0.8)
	else: visual.detach("lantern")

func in_combat() -> bool: return combat_t > 0.0

func _physics_process(d: float) -> void:
	light_cd = maxf(0.0, light_cd - d); inv_t -= d; combo_t -= d; busy -= d; combat_t -= d
	var loc := Location.current
	_lamp.light_energy = lerpf(_lamp.light_energy, 1.5 if _lantern else 0.0, 1.0 - exp(-3.0 * d))
	if dead: apply_move(Vector3.ZERO, d); return
	if combat_t <= 0.0 and Game.hp < Game.max_hp(): Game.hp = minf(Game.max_hp(), Game.hp + d * 4.0); Game.hp_changed.emit()
	stamina = minf(100.0, stamina + d * (34.0 if Game.has_skill("agile") else 24.0) * (1.0 if busy <= 0.0 else 0.25))
	if locked: _physics_process_locked(d); return
	var foe := loc.nearest_enemy(global_position, 13.0) if loc else null
	if foe: combat_t = maxf(combat_t, 2.5)
	visual.look.target = foe
	var iv := HUD.instance.stick if HUD.instance else Vector2.ZERO
	var kb_v := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if kb_v.length() > 0.1: iv = kb_v.limit_length() * (0.5 if Input.is_action_pressed("walk") else 1.0)
	var dir := Basis(Vector3.UP, cam.yaw) * Vector3(iv.x, 0, iv.y); var mag := minf(iv.length(), 1.0)
	# --- бой ---
	if strike > 0.0:
		strike -= d
		if strike <= 0.0: _strike()
	if busy > 0.0:
		var v := dodge_v if inv_t > 0.0 and dodge_v != Vector3.ZERO else Vector3.ZERO
		if v == Vector3.ZERO and foe and strike > 0.0:
			var to := foe.global_position - global_position; to.y = 0.0; face_dir(to, d, 18.0)
			if to.length() > 1.5: v = to.normalized() * 3.4
		apply_move(v, d); return
	dodge_v = Vector3.ZERO
	if queued and combo_t > 0.0: queued = false; attack(); return
	# --- движение ---
	var v := 0.0
	if mag > 0.12:
		v = lerpf(1.1, 4.5 if (loc == null or not loc.indoor) else 3.0, smoothstep(0.35, 0.95, mag)); face_dir(dir, d, 11.0); apply_move(dir.normalized() * v, d); locomotion(v); footsteps(d, v)
	else:
		apply_move(Vector3.ZERO, d)
		if foe and foe.global_position.distance_to(global_position) < 9.0: face_dir(foe.global_position - global_position, d, 6.0); visual.play("guard")
		else: visual.play("idle")
	_scan -= d
	if _scan <= 0.0: _scan = 0.12; _find_near()

func _find_near() -> void:
	near = null; var best := 2.3; var top := 99.0
	for n: Node3D in get_tree().get_nodes_in_group("interact") + get_tree().get_nodes_in_group("npc"):
		if not n.visible or not n.call("can_interact"): continue
		var r: float = n.get_meta("reach", 0.0); var p := n.global_position; var dd := Vector2(p.x - global_position.x, p.z - global_position.z).length() - r
		if absf(p.y - global_position.y) > 2.2: continue
		if dd > best: continue
		# сюжетные цели важнее осмотра; учитывается и направление взгляда
		var sc := dd - 0.5 * facing().dot((p - global_position).normalized())
		if n is Interactable: sc += -1.2 if n.story else (0.6 if n.kind == "examine" else 0.0)
		elif n.talk_scene == Game.cur().scene: sc -= 1.2
		if sc < top: top = sc; near = n

func interact() -> void:
	if locked or dead or busy > 0.0 or not is_instance_valid(near): return
	if in_combat() and Location.current.nearest_enemy(global_position, 13.0): HUD.instance.message("Сначала нужно справиться с врагами"); return
	var n := near; face_now(n.global_position)
	if n is NPC: n.interact()
	else: visual.play("interact", 0.15, 1.3, true); busy = 0.55; get_tree().create_timer(0.35).timeout.connect(func() -> void: if is_instance_valid(n): n.call("interact"))

func armed() -> bool: return Game.count("dagger") > 0
func attack() -> void:
	if locked or dead: return
	if not armed(): HUD.instance.message("У Веры пока нет оружия"); return
	if busy > 0.0:
		if inv_t <= 0.0: queued = true; combo_t = maxf(combo_t, 0.6)
		return
	if stamina < 8.0: return
	combo = (combo + 1) % 3 if combo_t > 0.0 else 0
	heavy = combo == 2; stamina -= 14.0 if heavy else 8.0
	var a: String = ["attack1", "attack2", "attack3"][combo]; var sp := 1.15 if not Game.has_skill("agile") else 1.3
	visual.attach("weapon", "dagger", "hand_r", Vector3(-0.02, -0.07, 0.05), Vector3(180, 0, 60), 1.15); visual.play(a, 0.06, sp, true)
	busy = visual.length(a) / sp * 0.82; strike = visual.length(a) / sp * (0.5 if not heavy else 0.46); combo_t = busy + 0.45; combat_t = 4.0
	Sound.at("swing", self, -3.0, 0.85 if heavy else 1.0)

func _strike() -> void:
	var hit := false
	for e: Enemy in Location.current.enemies():
		var to := e.global_position - global_position; to.y = 0.0
		if to.length() < (2.3 if heavy else 1.95) + e.radius and facing().dot(to.normalized()) > 0.25:
			var crit := randf() < (0.22 if Game.has_skill("crit") else 0.07); e.hurt(Game.damage() * (1.8 if heavy else 1.0) * (2.0 if crit else 1.0), facing(), heavy, crit); hit = true
			if Game.has_skill("drain"): Game.heal(2.0)
	if hit: Sound.at("hit", self); cam.shake(0.10 if heavy else 0.05); Settings.buzz(18); Engine.time_scale = 0.35; get_tree().create_timer(0.045, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)

func dodge() -> void:
	if locked or dead or inv_t > 0.0 or stamina < 20.0: return
	stamina -= 20.0; var iv := HUD.instance.stick; var kv := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if kv.length() > 0.1: iv = kv
	var dir := Basis(Vector3.UP, cam.yaw) * Vector3(iv.x, 0, iv.y) if iv.length() > 0.2 else -facing()
	dir = dir.normalized(); if iv.length() > 0.2: visual.rotation.y = atan2(dir.x, dir.z)
	dodge_v = dir * 7.4; busy = 0.42; inv_t = 0.40 if not Game.has_skill("shadow") else 0.55; strike = -1.0; queued = false; visual.play("dodge", 0.05, 1.15, true); Sound.at("dodge", self, -4.0)

func light() -> void:
	if locked or dead or busy > 0.0 or light_cd > 0.0: return
	if not Game.flags.get("light", false): HUD.instance.message("Свет хранительницы ещё не пробудился"); return
	light_cd = 9.0 if not Game.has_skill("light3") else 6.0; busy = 0.75; inv_t = 0.5; dodge_v = Vector3.ZERO; visual.play("cast", 0.08, 1.2, true); Sound.at("light", self); combat_t = 4.0
	get_tree().create_timer(0.38).timeout.connect(_burst)
func _burst() -> void:
	if not is_inside_tree(): return
	var r := 5.0 if not Game.has_skill("light2") else 6.8
	FX.burst(global_position + Vector3.UP, r, Color("#9fe0ff")); cam.shake(0.16); Settings.buzz(40)
	for e: Enemy in Location.current.enemies():
		var to := e.global_position - global_position
		if to.length() < r: e.hurt(Game.light_power(), to.normalized(), true, false, true)

func hurt(v: float, dir: Vector3) -> void:
	if dead or inv_t > 0.0 or locked: return
	if Game.has_skill("ward"): v *= 0.8
	Game.hp -= v; Game.hp_changed.emit(); combat_t = 5.0; inv_t = 0.45; kb = dir * 5.0; cam.shake(0.14); Settings.buzz(60); Sound.at("hurt", self); HUD.instance.flash_hurt()
	if Game.hp <= 0.0:
		dead = true; Game.hp = 0.0; visual.play("death", 0.1, 1.0, true); visual.emotion("pain"); died.emit()
	elif busy <= 0.0 or strike > 0.0: visual.play("hit", 0.05, 1.2, true); busy = 0.3; strike = -1.0; dodge_v = Vector3.ZERO; queued = false

func revive() -> void: dead = false; busy = 0.0; Game.hp = Game.max_hp(); Game.hp_changed.emit(); visual.play("idle", 0.0, 1.0, true); visual.emotion(""); inv_t = 2.0
func lock(on: bool) -> void:
	locked = on; busy = 0.0; strike = -1.0; queued = false; move_to = Vector3.INF
	if on: visual.play("idle"); visual.detach("weapon")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("attack"): attack()
	elif e.is_action_pressed("dodge"): dodge()
	elif e.is_action_pressed("light"): light()
	elif e.is_action_pressed("interact"): interact()
## Управление отключено: герой стоит или идёт туда, куда ведёт сцена
func _physics_process_locked(d: float) -> void:
	if move_to != Vector3.INF:
		var flat := move_to - global_position; flat.y = 0.0
		if flat.length() < 0.3: move_to = Vector3.INF
		else: var dr := nav_dir(move_to); face_dir(dr, d); apply_move(dr * speed, d); locomotion(speed); footsteps(d, speed)
		return
	apply_move(Vector3.ZERO, d); return
