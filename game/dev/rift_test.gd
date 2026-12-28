extends Node
## Проверки «Хранителей Разлома». Запуск: -- --test rift <режим> ...
##  hub <папка>            — снимки всех экранов
##  run <задание> <герой> [ступень] [уровень] [папка] — бот проходит задание (со снимками, если есть папка)
##  all | trials | ui | econ | save | death
var A: PackedStringArray
var T: Node
var fails := 0
var R: RiftRun
var skill := 0.7
var shots := ""
var every := 0
var log_ := {}
func ok(c: bool, t: String) -> void: printerr("[OK] " if c else "[FAIL] ", t); fails += 0 if c else 1
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func snap(p: String) -> void: await T.snap(p)
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; process_physics_priority = -10; R = RiftRun.instance; Settings.quality = 2; Settings.apply(); wipe(); await call("t_" + A[1]); printerr("ИТОГ: ошибок %d" % fails); get_tree().quit(1 if fails else 0)
func wipe() -> void:
	for e: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH + e))
	Profile.fresh(); Profile.seen["intro"] = 1; Profile.roll_day()
func rich(l := 20) -> void:
	for id: String in RiftData.ORDER: if not Profile.heroes.has(id): Profile._add_hero(id)
	for id: String in RiftData.ORDER: Profile.heroes[id].lvl = l; Profile.heroes[id].pts = l; Profile.heroes[id].sk = [mini(5, 1 + l / 6), mini(5, 1 + l / 6), mini(5, 1 + l / 6), mini(5, 1 + l / 8)]
	Profile.gold = 90000; Profile.cry = 2000; for i in 14: Profile.add_item(RiftData.GEAR.keys()[i], i % 5)
func done_all(n := 99) -> void: var L := RiftData.main_list(); for i in mini(n, L.size()): Profile.miss[L[i]] = {rank = "A", tier = 0, n = 1}
func arm(id: String, l: int) -> void: # герой с разумным для уровня снаряжением
	var r := clampi(l / 6, 0, 4); for q: Array in [["weapon", "edge"], ["armor", "plate"], ["a1", "tear"], ["a2", "eye"]]: var u := Profile.add_item(q[1], r); Profile.items[u].l = mini(1 + l / 3, Profile.item_max(u)); Profile.equip(id, q[0], u)
	for k: String in ["might", "vigor", "focus"]: Profile.heroes[id].tree[k] = mini(3, l / 5)

# --- бот ---
var bot := false
var _p := 0
func _physics_process(d: float) -> void:
	if not bot or R == null or not R.in_run or R.busy or R.over: return
	var h := R.h(); if h == null or h.dead or h.locked: return
	h.auto = true; _p += 1; var pad := RiftHud.instance.pad; var e := h.foe_near(16.0); var go := Vector3.ZERO; h.want_block = false
	if e:
		var to := e.global_position - h.global_position; to.y = 0.0; var far: float = 7.0 if h.D.near.size() > 0 and h.hid != "eon" else 1.9; if to.length() > far: go = h.nav_dir(e.global_position)
		if e.st == Enemy.S.WIND and e.act_t > e._w - 0.16 and e.act_t < e._w and h.busy <= 0.3 and not has_meta("x%d" % e.get_instance_id()):
			set_meta("x%d" % e.get_instance_id(), 1); get_tree().create_timer(0.5).timeout.connect(func() -> void: remove_meta("x%d" % e.get_instance_id()))
			if randf() > skill: pass
			elif e.act == "nova": h.jump()
			elif to.length() < 3.0 and randf() < 0.4: h.want_block = true; h.blocking = true; h.block_t = 0.0
			else: h.dodge()
		elif to.length() < far + 1.0 or h.D.near.size() > 0:
			if _p % 11 == 0: h.press("L" if randf() < 0.68 else "H")
			if _p % 40 == 0: for i in [3, 0, 1, 2]: if h.cds[i] <= 0.0 and h.energy >= RiftData.SKILLS[h.D.skills[i]].e and h.strike <= 0.0: h.use(i); break
	elif R.goal_pos != Vector3.INF: go = h.nav_dir(R.goal_pos)
	for b: Breakable in get_tree().get_nodes_in_group("breakable"): if e == null and b.global_position.distance_to(h.global_position) < 2.1: h.face_now(b.global_position); if b.fixed or R.goal.contains("ваз"): go = Vector3.ZERO; if _p % 11 == 0: h.press("L")
	if is_instance_valid(h.near) and e == null and _p % 30 == 0: h.interact()
	var v := go.rotated(Vector3.UP, -h.cam.yaw); pad.stick = Vector2(v.x, v.z)
	if every > 0 and _p % every == 0 and shots != "": snap("%s/%s_%04d.png" % [shots, R.mission if R.mission != "" else R.trial, _p])
func play(m: String, tr := 0, lim := 600.0) -> Dictionary:
	R.fast = true; bot = true; R.finished.connect(_fin, CONNECT_ONE_SHOT); _res = {}; _p = 0
	if RiftData.TRIALS.has(m): R.start_trial(m, tr)
	else: R.start(m, tr)
	var t := 0.0; var lp := Vector3.ZERO; var st := 0.0
	while _res.is_empty() and t < lim and int(log_.get(m, 0)) < 12:
		await get_tree().physics_frame
		t += 1.0 / 60.0; if R.over and R.res.is_empty() and RiftMenu.instance.mode == "lost": _res = {rank = "-", lost = true, time = R.time}
		st += 1.0 / 60.0
		if st > 12.0:
			st = 0.0; var p := R.h().global_position if R.h() else lp; if p.distance_to(lp) < 0.15 and not R._timer and not R.h().foe_near(5.0): printerr("  застрял ", m, " ", p, " цель ", R.goal, " ", R.goal_pos); R.h().global_position = R.snap(R.goal_pos if R.goal_pos != Vector3.INF else p + Vector3(2, 0, 2)); log_[m] = int(log_.get(m, 0)) + 1
			lp = R.h().global_position if R.h() else p
	bot = false; RiftHud.instance.pad.stick = Vector2.ZERO; if R.finished.is_connected(_fin): R.finished.disconnect(_fin)
	return _res
var _res := {}
func _fin(r: Dictionary) -> void: _res = r
func t_run() -> void:
	seed(3); var m := A[2]; var id := A[3]; var tr := int(A[4]) if A.size() > 4 else 0; var l := int(A[5]) if A.size() > 5 else Profile.foe_level(m) if m in RiftData.MISS else 10
	rich(l); done_all(); arm(id, l); Profile.hero = id; if A.size() > 6: shots = A[6]; every = int(A[7]) if A.size() > 7 else 90
	var r := await play(m, tr); ok(not r.is_empty() and not r.has("lost"), "%s %s ур.%d: %s время %.0f, урон %s/%d, серия %s, смертей %d" % [m, id, l, r.get("rank", "НЕТ"), R.time, r.get("taken", -1), R.h().mhp if R.h() else 0, r.get("combo", 0), R.deaths])
	if shots != "": await frames(10); await snap(shots + "/result.png")
func t_hub() -> void:
	rich(14); done_all(13); arm("bran", 14); var d := A[2]; if A.size() > 4: Profile.hero = A[4]
	await R.enter_hub(); await T.frames(40); for p: String in (A[3].split(",") if A.size() > 3 else PackedStringArray(["home", "map", "heroes", "gear", "skills", "quests", "shop", "book", "settings"])):
		RiftMenu.instance.open(p); if p == "gear": RiftMenu.instance.pick = Profile.items.keys()[5]; RiftMenu.instance.open(p)
		await T.frames(30); await snap("%s/ui_%s.png" % [d, p])
## Снимки приёмов героя сбоку: moves <герой> <папка>
func t_moves() -> void:
	seed(5); rich(20); done_all(); var id := A[2]; arm(id, 20); Profile.hero = id; R.fast = true; Profile.pet = "none"; Loot.bag = {coin = 0, gem = 0}; R.stop(); R._reset_run(); R.world = RiftData.world(A[4] if A.size() > 4 else "temple"); await R.load_world(R.world.id, R.world.env[0], "boss"); RiftMenu.instance.close(); RiftHud.instance.set_play(true); RiftHud.instance.root.visible = false; T.get_parent().hud.fade(0, 0)
	var h := R.h(); h.auto = true; var c := h.global_position; var F: Array = []; var n := 0; var cam := R.main.rig
	for q: Array in [Array(A[5].split(","))] if A.size() > 5 else [["L", "LL", "LLL", "LLH", "LLLH", "H", "HH", "LHL", "HLH", "block", "jump", "dodge", "0", "1", "2", "3"]]:
		for w: String in q:
			for f: Variant in F: if is_instance_valid(f): f.queue_free()
			F = []; h.global_position = c; h.busy = 0.0; h.combo_t = 0.0; h.chain = ""; h.li = 0; h.inv_t = 0.0; h.air = false; h.energy = 999.0; h.stamina = 100.0; h.cds = [0.0, 0.0, 0.0, 0.0]; h.want_block = false; h.haste = 0.0
			for i in 3: var e := R.spawn("guardian", c + Vector3([-1.2, 1.4, 0.2][i], 0, [1.9, 2.4, 3.4][i] * (1.0 if h.D.near.is_empty() or w.is_valid_int() else 2.6)), 20, 0, false); e.hp = 1e6; e.max_hp = 1e6; e.stun = 99.0; F.append(e)
			await T.frames(26); h.face_now(c + Vector3(0, 0, 3)); cam.begin(); var p := c + Vector3(4.6, 2.0, -1.2) if not w.is_valid_int() else c + Vector3(6.5, 3.6, -4.2); cam.shot(p, c + Vector3(0, 1.0, 1.4), 50.0)
			if w.is_valid_int(): h.use(int(w)); await T.frames([26, 26, 30, 42][int(w)] + (22 if RiftData.SKILLS[h.D.skills[int(w)]].t in ["tele", "summon", "rain", "beam", "hole"] else 0))
			elif w == "block": h.want_block = true; await T.frames(16)
			elif w == "jump": h.jump(); await T.frames(20); h.press("L"); await T.frames(5)
			elif w == "dodge": h.dodge(); await T.frames(10)
			else:
				for i in w.length():
					h.press(w[i]); if i < w.length() - 1: while h.busy > 0.0: await T.frames(1)
				while h.strike > 0.0: await T.frames(1)
				await T.frames(3)
			await snap("%s/%s_%02d_%s.png" % [A[3], id, n, w]); n += 1
