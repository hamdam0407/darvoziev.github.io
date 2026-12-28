class_name RiftRun
extends Node
## Ведущий режима «Хранители Разлома»: Перекрёсток, задания по шагам, испытания, боссы, награды, сцены.
signal finished(res: Dictionary)
static var instance: RiftRun
static var _bark_t := 0.0
var main: Main
var active := false        ## режим Разлома открыт
var in_run := false
var hub := false
var mission := ""
var trial := ""
var tier := 0
var world := {}
var lvl := 1
var goal := ""
var goal_pos := Vector3.INF
var boss: Foe
var time := 0.0
var wave := 0
var left := 0.0
var deaths := 0
var kills := 0
var res := {}
var found := 0
var gen := 0
var busy := false          ## идёт сцена
var fast := false          ## проверки: без сцен и ожиданий
var over := false
var step := 0
var projections: Array = []
var pet: RiftAlly
var _env_i := 0
var _alive: Array = []
var _timer := false
var _core: RiftAlly
var _key: OmniLight3D       ## мягкий свет со стороны камеры: в тёмных мирах фигуры не сливаются с фоном

func _enter_tree() -> void: instance = self
func _ready() -> void: process_mode = Node.PROCESS_MODE_PAUSABLE
func loc() -> Location: return Location.current
func h() -> Hero: return loc().player as Hero if loc() else null
func hud() -> RiftHud: return RiftHud.instance
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func wait(t: float) -> void: await get_tree().create_timer(t, false).timeout
func _process(d: float) -> void:
	_bark_t -= d
	if is_instance_valid(_key) and is_instance_valid(main.rig.target): var c := get_viewport().get_camera_3d(); var t := main.rig.target.global_position; if c: var v := c.global_position - t; v.y = 0.0; _key.global_position = t + v.normalized() * 2.6 + Vector3.UP * 2.5
	if in_run and not busy and not over: time += d; if _timer: left -= d

# ------------------------------------------------ загрузка мира
func stop() -> void: gen += 1; in_run = false; busy = false; over = true; boss = null; _timer = false; _core = null; get_tree().paused = false; Engine.time_scale = 1.0; main.dlg.close(); projections.clear(); goal = ""; goal_pos = Vector3.INF; RiftSkills.slowed = 0.0
func load_world(wid: String, env: String, sp := "start") -> void:
	var g := gen; await main.hud.fade(1.0, 0.35 if not fast else 0.0)
	if g != gen: return
	main.hud.loading(RiftData.world(wid).n); if loc(): loc().free()
	Enemy.attackers = 0; Foe.habit = {L = 0.0, H = 0.0, shot = 0.0}
	for i in 2: await get_tree().process_frame
	if g != gen: return
	var l: Location = (load("res://scenes/locations/w_%s.tscn" % wid) as PackedScene).instantiate(); main.world.add_child(l); l.begin(env); var p := Hero.new(); p.hid = Profile.hero; p.cam = main.rig; var m := l.marker(sp); p.position = m.global_position + Vector3.UP * 0.05; l.player = p; l.add_child(p); main.rig.target = p; p.died.connect(_died); p.visual.rotation.y = m.global_rotation.y
	await frames(3)
	if g != gen: return
	_key = OmniLight3D.new(); _key.light_color = Color("#ffe9d6"); _key.light_energy = 1.1 if Weather.P.get(env, {}).get("dark", false) or l.indoor else 0.45; _key.omni_range = 7.5; _key.omni_attenuation = 0.8; _key.light_specular = 0.25; _key.shadow_enabled = false; l.add_child(_key)
	p.global_position = pt(sp); main.rig.end(); if wid != "hub" or in_run: _spawn_pet()
	main.hud.loading("")
func _spawn_pet() -> void: if Profile.pets.has(Profile.pet): pet = RiftAlly.new(); pet.kind = Profile.pet; pet.pet = true; pet.h = h(); loc().add_child(pet); pet.global_position = h().global_position - h().facing()
## Точка метки, сдвинутая на проходимое место
func pt(n: String) -> Vector3: return snap(loc().marker(n).global_position)
func snap(p: Vector3) -> Vector3: var q := NavigationServer3D.map_get_closest_point(loc().get_world_3d().navigation_map, p); return loc().ground(q if q != Vector3.ZERO and q.distance_to(p) < 9.0 else p)
func ring(p: Vector3, r: float, i: int, n: int) -> Vector3: var a := i * TAU / maxi(1, n) + 0.6; return snap(p + Vector3(sin(a), 0, cos(a)) * r)

# ------------------------------------------------ Перекрёсток
func enter_hub(page := "") -> void:
	stop(); active = true; hub = true; mission = ""; trial = ""; Profile.roll_day(); Profile.sync_story(); hud().set_play(false); main.menu.close(); Sound.music("r_hub"); await load_world("hub", "r_hub", "hero"); if loc() == null or loc().id != "w_hub": return
	var p := h(); p.lock(true); p.global_position = loc().marker("hero").global_position; var n := loc().spawn_npc("neira", loc().marker("neira").global_position); n.face_now(p.global_position + Vector3(0, 0, 2)); show_hero(); RiftMenu.instance.open(page if page != "" else "home"); main.hud.fade(0.0, 0.8)
	if not Profile.seen.has("intro"): Profile.seen["intro"] = 1; Profile.save(); RiftMenu.instance.visible = false; await scene("r_intro"); main.rig.begin(); show_hero(); RiftMenu.instance.open("home")
## Герой на витрине Перекрёстка (id — кого показать, можно ещё не открытого)
func show_hero(id := "", anim := "") -> void:
	if not hub or h() == null: return
	var p := h(); var who := id if id != "" else Profile.hero
	if p.visual.id != who or anim == "dress": var y := p.visual.rotation.y; p.remove_child(p.visual); p.visual.queue_free(); p.visual = CharacterVisual.make(who); p.add_child(p.visual); p.visual.rotation.y = y; Hero.dress(p.visual, who, false)
	p.hid = who; p.D = RiftData.HEROES[who]; var c := loc().marker("cam").global_position; var at := p.global_position + Vector3.UP * 1.0; var dir := (c - at); dir.y = 0.0; dir = dir.normalized(); var side := dir.cross(Vector3.UP).normalized(); main.rig.shot(at + dir * 3.6 + Vector3.UP * 0.35, at - side * 0.0, 44.0, 0.0); p.visual.rotation.y = atan2(dir.x, dir.z) - 0.25
	p.visual.play("victory" if anim == "win" else "hero", 0.2, 1.0, anim == "win")
	if anim == "win": p.visual.anim.animation_finished.connect(func(_a: String) -> void: if is_instance_valid(p) and hub: p.visual.play("hero", 0.3), CONNECT_ONE_SHOT)
	for q: Node in get_tree().get_nodes_in_group("hub_pet"): q.queue_free()
	var a := RiftAlly.new(); a.kind = Profile.pet; a.pet = true; a.h = p; a.add_to_group("hub_pet"); loc().add_child(a); a.global_position = p.global_position + side * 1.0; a.set_physics_process(true)

## Выход в главное меню
func leave() -> void: stop(); active = false; hub = false; Profile.save(); hud().set_play(false); RiftMenu.instance.close(); await main.hud.fade(1.0, 0.4); main.show_menu()

# ------------------------------------------------ сцены
const FACE := {proc = "b_city", king = "b_king", root = "b_root", zero = "b_zero", icel = "b_ice", laval = "b_lava", sun = "b_sun"}
func actor_of(who: String) -> CharacterVisual:
	var id: String = FACE.get(who, who); if h() and h().hid == who: return h().visual
	if is_instance_valid(boss) and boss.k.get("who", "") == who: return boss.visual
	for n: NPC in get_tree().get_nodes_in_group("npc"): if n.char_id == id: return n.visual
	for q in projections.size(): if is_instance_valid(projections[q]) and projections[q].id == id: return projections[q]
	if not ResourceLoader.exists("res://characters/%s.scn" % id): return null
	# говорящего нет рядом — появляется его проекция
	var v := CharacterVisual.make(id); loc().add_child(v); var p := h(); var i := projections.size(); v.global_position = snap(p.global_position + p.facing() * 2.6 + p.facing().cross(Vector3.UP) * (0.9 * i)); v.rotation.y = atan2(p.global_position.x - v.global_position.x, p.global_position.z - v.global_position.z); v.scale = Vector3.ONE * (1.0 if not id.begins_with("b_") else 1.25); var c := Color("#5ab0ff") if who == "neira" else Color("#ff4ab8"); v.ghost(0.12); RFX.overlay(v, Color(c.r * 0.22, c.g * 0.22, c.b * 0.22, 0.6)); var r := RFX.quad("rune", Color(c, 0.8), Vector2.ONE * 2.0); v.add_child(r); r.position.y = 0.05; v.play("hero" if v.anim.has_animation("hero") else "idle"); projections.append(v); FX.particles(v.global_position + Vector3.UP, "glow", c, 20, 0.8, 1.6, 0.15); return v
func scene(id: String) -> void:
	var ops: Array = Dialogue.scenes().get(id, []); if ops.is_empty() or fast or h() == null: return
	var g := gen; busy = true; hud().set_play(false); h().lock(true); var d := main.dlg; d.begin(); var i := 0
	for e: Foe in loc().enemies(): e.visual.play("idle")
	for op: Dictionary in ops:
		if g != gen: return
		if op.op != "say" or d.skipping: continue
		var v := actor_of(op.who)
		if v: _frame(v, i); v.emotion(op.emo); v.talking = true
		if v and v.id != h().hid and v.anim.has_animation("talk1") and not (is_instance_valid(boss) and boss.visual == v): v.play("talk1" if i % 2 == 0 else "talk2", 0.4)
		if v and is_instance_valid(boss) and boss.visual == v: v.play("angry", 0.3)
		await d.say(op.who, op.text)
		if g != gen: return
		if is_instance_valid(v): v.talking = false; v.emotion("")
		i += 1
	d.finish()
	for i_ in projections.size(): if is_instance_valid(projections[i_]): projections[i_].queue_free()
	projections.clear(); busy = false; if hub: return
	main.rig.end(); h().lock(false); hud().set_play(true)
func _frame(v: CharacterVisual, i: int) -> void:
	var s := v.global_basis.get_scale().x; var e := v.eye_pos(); var f := v.global_basis.z.normalized(); var side := f.cross(Vector3.UP) * (0.55 if i % 2 == 0 else -0.5)
	match i % 3:
		0: main.rig.shot(e + f * 2.1 * s + side * s + Vector3.DOWN * 0.05, e - Vector3.UP * 0.18 * s, 36.0, 0.0, side * -0.03)
		1: main.rig.shot(e + f * 1.35 * s + side * 0.7 * s, e - Vector3.UP * 0.06, 34.0, 0.0, f * -0.03)
		_: main.rig.shot(e + f * 3.6 * s + side * 1.6 * s - Vector3.UP * 0.6 * s, e - Vector3.UP * 0.45 * s, 40.0, 0.0, Vector3(0, 0.02, 0))
static func bark(who: String, i: int) -> void:
	if instance == null or instance.busy or instance.fast or (_bark_t > 0.0 and i != 1) or Sound.speaking(): return
	var n := 0
	for op: Dictionary in Dialogue.scenes().get("barks", []):
		if op.op != "say" or op.who != who: continue
		if n == i: _bark_t = 14.0; Sound.speak(who, op.text); instance.hud().subtitle(op.who, op.text); return
		n += 1

# ------------------------------------------------ противники
func spawn(id: String, p: Vector3, lv: int, tr: int, champ: bool, clone := false) -> Foe:
	var e := Foe.new(); e.id = id; e.lvl = lv; e.tier = tr; e.champ = champ; e.clone = clone; e.position = snap(p); loc().add_child(e); e.defeated.connect(_down); return e
func group(ids: Array, p: Vector3, champ := false) -> Array:
	var a: Array = []; for i in ids.size(): var e := spawn(ids[i], ring(p, 2.2 + 0.5 * ids.size(), i, ids.size()), lvl, tier, champ and i == 0); a.append(e)
	return a
func _down(e: Enemy) -> void:
	var f := e as Foe; if f.clone: return
	kills += 1; Profile.stat("kills"); var p := f.global_position; var n := (2 + int(lvl / 5)) * (4 if f.champ else 1); Loot.drop(p, "coin", 4 if not f.bossy else 14, maxi(1, int(n * RiftData.DIFF[tier][2] / 2.0)) * (3 if f.bossy else 1)); if randf() < 0.22: Loot.drop(p, "heart", 1)
	Loot.drop(p, "energy", 1); var pl := h()
	if pl and pl.tr_("mend") > 0: pl.heal(pl.mhp * 0.03 * pl.tr_("mend"))
	if f.bossy: Profile.stat("boss_kills"); var key := "b_" + f.id; if not Profile.seen.has(key): Profile.seen[key] = 1; Profile.stat("bosses")
	if left > 0.0 and trial == "time": hud().refresh()
func boss_phase(b: Foe) -> void: hud().message("%s: фаза %d" % [b.k.n, b.phase + 1], 2.2); main.rig.shake(0.3); Settings.buzz(80); if not loc().indoor and world.env.size() > 1: _env_i = (_env_i + 1) % world.env.size(); loc().weather.shift(world.env[_env_i], 3.0)
func all_dead(a: Array) -> bool:
	for i in a.size(): if is_instance_valid(a[i]) and not a[i].dead: return false
	return true
func until_dead(a: Array, g: int) -> bool:
	while not all_dead(a):
		await get_tree().physics_frame
		if g != gen or over: return false
		_nearest(a)
	return true
func near(p: Vector3, r: float, g: int) -> bool:
	goal_pos = p
	while h() == null or Vector2(h().global_position.x - p.x, h().global_position.z - p.z).length() > r:
		await get_tree().physics_frame
		if g != gen or over: return false
	return true
func next_weather() -> void: if not loc().indoor and world.env.size() > 1: _env_i = (_env_i + 1) % world.env.size(); loc().weather.shift(world.env[_env_i], 14.0)

# ------------------------------------------------ задание
func _reset_run() -> void: in_run = true; hub = false; over = false; time = 0.0; kills = 0; deaths = 0; found = 0; step = 0; wave = 0; left = 0.0; _env_i = 0; Loot.bag = {coin = 0, gem = 0}; res = {}
func start(m: String, tr := 0) -> void:
	stop(); active = true; _reset_run(); mission = m; trial = ""; tier = tr; var M: Dictionary = RiftData.MISS[m]; var k: String = M.get("k", "main"); world = RiftData.world(RiftData.world_of(m)); lvl = Profile.foe_level(m, tier); var g := gen; RiftMenu.instance.close(); var first := not Profile.done(m)
	var ei: int = RiftData.main_list().find(m) % world.env.size() if k == "main" else randi() % world.env.size(); _env_i = maxi(0, ei); await load_world(world.id, world.env[_env_i]); if g != gen: return
	Sound.music(world.mus); _decor(); hud().set_play(true); main.hud.fade(0.0, 0.7); hud().place(M.n, world.n + (" · " + RiftData.DIFF[tier][0] if tier > 0 else "")); goal = M.get("g", "Войди в воспоминание")
	if k == "secret":
		h().global_position = snap(pt("sec") + Vector3(1.5, 0, 1.5)); main.rig.snap(); await _secret_fight(g)
		if g != gen or over: return
	else:
		if first: await wait(0.8 if not fast else 0.0); if g != gen: return
		if first: await scene(m); if g != gen: return
		if first and m == "city_1" and not fast: hud().tutorial()
		else: bark(h().hid, 0)
		for s: Array in M.s:
			step += 1; if step > 1: next_weather()
			var good: bool = await call("_s_" + s[0], s, g); if not good or g != gen or over: return
			Sound.sfx("quest", -6.0); hud().refresh()
	await _win(g)
func _win(g: int) -> void:
	goal = ""; goal_pos = Vector3.INF; bark(h().hid, 2); await wait(1.8 if not fast else 0.1); if g != gen: return
	var first := mission != "" and not Profile.done(mission); boss = null
	if first and mission != "final": await scene(mission + "_end"); if g != gen: return
	if mission == "final" and first: await scene("final_end"); if g != gen: return
	if mission == "final" and Profile.secrets() >= 8 and not Profile.seen.has("true_end"): Profile.seen["true_end"] = 1; await scene("final_true"); if g != gen: return
	h().visual.play("victory", 0.3, 1.0, true); _results(true)
func _s_kill(s: Array, g: int) -> bool:
	var p := pt(s[1]); goal = "%s" % RiftData.MISS[mission].g; if not await near(p, 12.0, g): return false
	var ids: Array = s.slice(2); if tier >= 1: ids.append(ids[0])
	var a := group(ids, p, tier >= 1 or step > 1); for e: Foe in a: e._wake()
	Sound.music("battle_r"); if not await until_dead(a, g): return false
	# подкрепления: одно, а в заданиях без босса два, последнее ведёт чемпион
	var more := 0 if mission == "city_1" and step == 1 else (1 if RiftData.MISS[mission].s[-1][0] == "boss" else 2)
	for w in more:
		hud().message("Подкрепление!" if w == 0 else "Последняя волна!", 1.6); a = group(ids.slice(0, 2) + [world.foes[(step + lvl + w) % 3]], p, w == 1)
		for e: Foe in a: e._wake()
		if not await until_dead(a, g): return false
	Sound.music(world.mus); return true
func _s_collect(s: Array, g: int) -> bool:
	var n: int = s[1]; var got := [0]; var L: Array = []; goal = "%s: 0/%d" % [s[2], n]
	for i in n: var u := RiftUse.new(); u.kind = "item"; u.auto = true; u.prop = s[3]; loc().add_child(u); u.global_position = pt("col%d" % (i % 8 + 1)); L.append(u); u.used.connect(func(_x: RiftUse) -> void: got[0] += 1; goal = "%s: %d/%d" % [s[2], got[0], n]; hud().refresh(); _ambush(got[0], n))
	while got[0] < n:
		await get_tree().physics_frame
		if g != gen or over: return false
		_nearest(L)
	return true
func _nearest(L: Array) -> void:
	var q := 1e9; for i in L.size(): if is_instance_valid(L[i]) and not L[i].is_queued_for_deletion() and not (L[i] is Foe and L[i].dead) and h() and L[i].global_position.distance_to(h().global_position) < q: q = L[i].global_position.distance_to(h().global_position); goal_pos = L[i].global_position
func _ambush(i: int, n: int) -> void:
	if i % 2 == 0 and i < n: var F: Array = world.foes; for e: Foe in group([F[0], F[mini(i / 2, 2)], F[0]] if tier == 0 else [F[0], F[1], F[2]], h().global_position + h().facing() * 3.0): e._wake()
func _s_break(s: Array, g: int) -> bool:
	var n: int = s[1]; var got := [0]; goal = "%s: 0/%d" % [s[2], n]; var L: Array = []
	for i in n: var b := Breakable.new(); b.prop = "generator"; b.fixed = true; b.hp = h().S.atk * 7.0 * RiftData.DIFF[tier][1]; loc().add_child(b); b.global_position = pt("gen%d" % (i + 1)); L.append(b); b.broken.connect(func() -> void: got[0] += 1; goal = "%s: %d/%d" % [s[2], got[0], n]; hud().refresh())
	var F: Array = world.foes; var sp := {}
	while got[0] < n:
		await get_tree().physics_frame
		if g != gen or over: return false
		_nearest(L); for i in n: if not sp.has(i) and is_instance_valid(L[i]) and h().global_position.distance_to(L[i].global_position) < 10.0: sp[i] = 1; for e: Foe in group([F[i % F.size()], F[0]] if tier == 0 else [F[i % F.size()], F[0], F[1]], L[i].global_position): e._wake()
	return true
func _s_smash(s: Array, g: int) -> bool:
	var n: int = s[1]; var base := Profile.st("breaks"); goal = "%s: 0/%d" % [s[2], n]; var am := 0
	while Profile.st("breaks") - base < n:
		await get_tree().physics_frame
		if g != gen or over: return false
		var c := Profile.st("breaks") - base; if c / 3 > am: am = c / 3; _ambush(2, 9)
		goal = "%s: %d/%d" % [s[2], c, n]; var L := get_tree().get_nodes_in_group("breakable"); _nearest(L); if L.size() < 2: _breakables(8)
	return true
func _s_defend(s: Array, g: int) -> bool:
	var p := pt("c"); goal = "Доберись: " + str(s[2]); _core = RiftAlly.new(); _core.kind = "core"; _core.prop = {"Костёр беженцев": "brazier", "Сигнальный костёр": "brazier", "Пульт жизнеобеспечения": "console", "Переправа": "obelisk", "Глушитель": "generator"}.get(s[2], "pillar_hub"); _core.mhp = (420.0 + lvl * 70.0) * RiftData.DIFF[tier][1]; _core.hp = _core.mhp; loc().add_child(_core); _core.global_position = p
	if not await near(p, 9.0, g): return false
	var c := _core; c.lost.connect(func() -> void: if g == gen and not over: fail("%s: цель разрушена" % s[2]))
	left = float(s[1]); _timer = true; goal = "Защищай: " + str(s[2]); goal_pos = p; Sound.music("battle_r"); var t := 0.0; var F: Array = world.foes; var i := 0
	while left > 0.0:
		await get_tree().physics_frame
		if g != gen or over: return false
		t -= get_physics_process_delta_time(); if t <= 0.0 and loc().enemies().size() < 5 + tier: t = 5.5 - tier; i += 1; var a := randf() * TAU; for e: Foe in group([F[i % F.size()], F[0]] if i % 3 else [F[i % F.size()]], snap(p + Vector3(sin(a), 0, cos(a)) * 9.0), i % 5 == 4): e._wake()
	_timer = false; for e: Foe in loc().enemies(): e.take(99999.0, Vector3.UP, 1.0, true, false, "light", "", true)
	c.remove_from_group("rift_taunt"); _core = null; Sound.music(world.mus); return true
func _s_reach(s: Array, g: int) -> bool:
	goal = "Иди к метке"
	if h().global_position.distance_to(pt(s[1])) > 12.0: return await near(pt(s[1]), 11.0, g)
	return true
func _s_boss(_s: Array, g: int) -> bool:
	var id: String = RiftData.MISS[mission].get("boss", world.boss); var p := pt("boss") if world.id != "hub" else snap(Vector3(0, 0, -3)); return await _boss_fight(id, p, g, not Profile.done(mission))
func _boss_fight(id: String, p: Vector3, g: int, intro: bool) -> bool:
	boss = spawn(id, p, lvl + (1 if trial == "" else 0), tier, false); boss.aggro = 60.0; boss.face_now(h().global_position); Sound.music("boss_r" if id != "nulla" else "r_final"); main.rig.far = 1.5
	if intro and not fast: await _boss_intro(g); if g != gen: return false
	goal = "Победи: " + str(boss.k.n); hud().boss = boss; boss._wake(); if not await until_dead([boss], g): return false
	hud().boss = null; main.rig.far = 0.0; for e: Foe in loc().enemies(): e.take(99999.0, Vector3.UP, 1.0, true, false, "light", "", true)
	Engine.time_scale = 0.3 if not fast else 1.0; await get_tree().create_timer(1.1 if not fast else 0.05, true, false, true).timeout; Engine.time_scale = 1.0; if g != gen: return false
	Loot.drop(boss.global_position, "gem", 3 + tier * 2); Sound.music(world.mus); return true
func _boss_intro(g: int) -> void:
	busy = true; h().lock(true); hud().set_play(false); var v := boss.visual; var s := float(boss.k.sc); var f := boss.facing(); var o := boss.global_position; main.rig.shot(o + f * 5.5 + Vector3.UP * 0.5, o + Vector3.UP * 1.3 * s, 46.0); main.rig.shot(o + f * 2.8 + Vector3.UP * 1.9 * s, o + Vector3.UP * 1.5 * s, 38.0, 2.6); v.play("angry", 0.2, 1.0, true); Sound.at("roar", boss, 2.0, 0.9); main.hud.title(boss.k.t, boss.k.n); await wait(3.2); busy = false
	if g == gen: main.hud.no_title(); main.rig.end(); h().lock(false); hud().set_play(true)

# ------------------------------------------------ окружение задания
func _decor() -> void:
	_breakables(16)
	for i in 3: var u := RiftUse.new(); u.kind = "chest"; loc().add_child(u); u.global_position = pt("chest%d" % (i + 1)); u.rotation.y = loc().marker("chest%d" % (i + 1)).global_rotation.y; u.used.connect(_chest.bind(i))
	if not RiftData.LORE.has(world.id): return
	for i in 3: var k := "%s%d" % [world.id, i]; if not Profile.lore.has(k): var u := RiftUse.new(); u.kind = "lore"; loc().add_child(u); u.global_position = pt("lore%d" % (i + 1)); u.used.connect(func(x: RiftUse) -> void: Profile.lore[k] = 1; found += 1; Profile.earn(40, 2); Profile.stat("lore"); hud().read(RiftData.LORE[world.id][i]); x.queue_free())
	var sk: String = "sec_" + world.id; if not Profile.done(sk) and RiftData.MISS[mission].get("k", "main") != "secret": var u := RiftUse.new(); u.kind = "secret"; loc().add_child(u); u.global_position = pt("sec"); u.used.connect(func(x: RiftUse) -> void: x.visible = false; _secret_open(x))
func _breakables(n: int) -> void:
	var K: Array = {city = ["crate_s", "barrel", "crate_s"], king = ["barrel", "crate_s", "bpot"], wood = ["shroom_a", "gcrystal", "barrel"], lab = ["crate_s", "barrel", "crate_s"], ice = ["gcrystal", "barrel", "crate_s"], lava = ["gcrystal", "urn", "bpot"], temple = ["urn", "bpot", "urn"], station = ["crate_s", "barrel", "crate_s"]}.get(world.id, ["gcrystal"]); var ix := range(1, 25); ix.shuffle(); var S := {barrel = 1.0, crate_s = 1.3, shroom_a = 0.45, gcrystal = 0.8, urn = 1.1, bpot = 1.0}
	for i in n: var b := Breakable.new(); b.prop = K[i % K.size()]; b.sc = S.get(b.prop, 1.0); b.boomy = b.prop == "barrel" and i % 2 == 0 or b.prop == "gcrystal" and world.id == "lava"; if loc().has_marker("brk%d" % ix[i]): loc().add_child(b); b.global_position = pt("brk%d" % ix[i]); b.rotation.y = randf() * TAU
func _chest(u: RiftUse, i: int) -> void:
	found += 1; Loot.drop(u.global_position + u.global_basis.z * 0.4, "coin", 8, 4 + int(lvl * 1.2)); var key := "ch_%s%d" % [world.id, i]
	if not Profile.seen.has(key): Profile.seen[key] = 1; Loot.drop(u.global_position, "gem", 3); hud().item(Profile.roll_item(0.6 + tier * 0.6))
	elif randf() < 0.3 + 0.1 * tier: hud().item(Profile.roll_item(tier * 0.8))
func _secret_open(u: RiftUse) -> void: Profile.seen["gate_" + world.id] = 1; Profile.save(); u.queue_free(); await _secret_fight(gen, true)
func _secret_fight(g: int, side := false) -> void:
	var key: String = "sec_" + world.id; var first := not Profile.done(key); await scene(key); if g != gen or over: return
	hud().message("Отголоски Нулевой", 2.0); var a := group(["shade", world.foes[0], "shade"], h().global_position + h().facing() * 3.5, true); for e: Foe in a: e._wake()
	# вторая волна: эхо самой Нулевой
	while not all_dead(a):
		await get_tree().physics_frame
		if g != gen or over: return
	hud().message("Эхо Нулевой", 2.0); Sound.at("roar", h(), 0.0, 1.2); var q := snap(h().global_position + h().facing() * 4.5); a = [spawn("nulla", q, lvl, 0, false, true)] + group(["shade", world.foes[1]], q)
	for e: Foe in a: e.aggro = 40.0; e._wake()
	if side:
		while not all_dead(a):
			await get_tree().physics_frame
			if g != gen or over: return
	elif not await until_dead(a, g): return
	if first: Profile.miss[key] = {rank = "S", tier = 0, n = 1}; Profile.stat("secrets"); Profile.earn(150, 12); Profile.save(); found += 1; Profile.note.emit("Воспоминание Нулевой: %d из 8" % Profile.secrets(), "✧", Color("#ff7ac8"))

# ------------------------------------------------ испытания
func start_trial(kind: String, tr := 0) -> void:
	stop(); active = true; _reset_run(); mission = ""; trial = kind; tier = tr; var g := gen; var open: Array = RiftData.WORLDS.filter(func(w: Dictionary) -> bool: return Profile.world_open(w.id) and w.id not in ["lab"]); world = open.pick_random(); lvl = maxi(1, int(Profile.heroes[Profile.hero].lvl) - 1); RiftMenu.instance.close(); await load_world(world.id, world.env.pick_random(), "boss"); if g != gen: return
	_breakables(10); hud().set_play(true); main.hud.fade(0.0, 0.7); hud().place(RiftData.TRIALS[kind][0], world.n); Sound.music("battle_r"); await wait(1.5 if not fast else 0.0); var c := pt("boss"); var F: Array = []; for w: Dictionary in open: F.append_array(w.foes)
	match kind:
		"surv", "time":
			if kind == "time": left = 120.0; _timer = true
			while g == gen and not over:
				wave += 1; goal = "Волна %d" % wave if kind == "surv" else "Побеждено: %d" % kills; Profile.best("best_wave", wave if kind == "surv" else 0); hud().refresh(); var ids: Array = []
				for i in (mini(6, 2 + wave / 2) if kind == "surv" else 4): ids.append(F.pick_random())
				var a := group(ids, c, wave % 5 == 0); if kind == "surv": lvl += 1 if wave % 2 == 0 else 0
				for e: Foe in a: e._wake()
				while not all_dead(a):
					await get_tree().physics_frame
					if g != gen or over: return
					goal_pos = Vector3.INF; if kind == "time": goal = "Побеждено: %d" % kills
					if kind == "time" and left <= 0.0: _timer = false; h().visual.play("victory", 0.3); _results(true); return
				if kind == "surv": h().heal(h().mhp * 0.1); if wave % 5 == 0: Loot.drop(c, "gem", 2); _breakables(6)
		"rush":
			var B: Array = RiftData.BOSS.keys().filter(func(b: String) -> bool: return Profile.seen.has("b_" + b))
			for b: String in B:
				wave += 1; hud().message("Босс %d из %d" % [wave, B.size()], 2.0); if not await _boss_fight(b, c, g, false): return
				h().heal(h().mhp * 0.25)
			if g == gen: _results(wave > 0)

# ------------------------------------------------ итоги
func fail(why: String) -> void:
	if over: return
	over = true; hud().set_play(false); h().lock(true); Sound.sfx("fail"); await wait(0.6); RiftMenu.instance.lost(why, false)
func _died() -> void:
	var g := gen; Sound.sfx("fail", -2.0); await wait(1.7 if not fast else 0.1)
	if g != gen: return
	if trial != "": _results(trial == "surv" and wave > 1); return
	if fast: revive(); return
	hud().set_play(false); RiftMenu.instance.lost("Герой пал", true)
func revive() -> void: deaths += 1; h().revive(); hud().set_play(true); for e: Foe in loc().enemies(): var v := e.global_position - h().global_position; if v.length() < 5.0: e.kb = v.normalized() * 9.0; e.stagger(1.0)
func _results(win: bool) -> void:
	if over and trial == "": return
	over = true; _timer = false; hud().set_play(false); h().lock(true); var hid := h().hid; var D: Array = RiftData.DIFF[tier]; var first := false; var g := 0; var c := 0; var xp := 0; var rank := "C"; var it := ""; var P := h(); Profile.best("best_combo", P.best_hits)
	if trial == "":
		var M: Dictionary = RiftData.MISS[mission]; var par := 40.0
		for s: Array in M.get("s", []): par += {"kill": 60.0, "boss": 100.0, "collect": 75.0, "break": 75.0, "defend": 65.0, "smash": 75.0}.get(s[0], 20.0)
		var sc := 100.0 - clampf((time - par) / par * 40.0, 0.0, 35.0) - clampf(P.taken / P.mhp * 45.0, 0.0, 60.0) - deaths * 25.0 + clampf(P.best_hits * 0.25, 0.0, 8.0) + found * 2.0; rank = "S" if sc >= 90 else ("A" if sc >= 70 else ("B" if sc >= 48 else "C")); var rm: float = {S = 1.6, A = 1.3, B = 1.1, C = 0.9}[rank]; first = not Profile.done(mission); var bs: bool = M.has("s") and M.s[-1][0] == "boss"; g = int((90 + lvl * 16) * D[2] * rm * (1.6 if bs else 1.0)); xp = int((70 + lvl * 26) * D[2] * (1.5 if bs else 1.0) * (1.4 if first else 1.0)); var old: Dictionary = Profile.miss.get(mission, {rank = "", tier = -1, n = 0})
		if first: c += 8 + (12 if bs else 0)
		if tier > int(old.tier): c += 6 + tier * 6 if tier > 0 else 0
		if rank == "S" and old.rank != "S": c += 5; Profile.stat("sranks")
		var R := ["", "C", "B", "A", "S"]; Profile.miss[mission] = {rank = rank if R.find(rank) > R.find(old.rank) else old.rank, tier = maxi(tier, int(old.tier)), n = int(old.n) + 1}; Profile.stat("missions"); if bs or randf() < 0.5 + 0.15 * tier: it = Profile.roll_item((1.0 if bs else 0.0) + tier * 1.2 + (0.6 if rank == "S" else 0.0))
	else:
		match trial:
			"surv": g = wave * (30 + lvl * 3); c = wave / 5 * 4; xp = wave * 45; rank = "S" if wave >= 15 else ("A" if wave >= 10 else ("B" if wave >= 5 else "C"))
			"time": g = kills * 28; c = kills / 12 * 2; xp = kills * 30; rank = "S" if kills >= 40 else ("A" if kills >= 25 else ("B" if kills >= 12 else "C"))
			"rush": g = wave * 160; c = wave * 3; xp = wave * 140; rank = "S" if deaths == 0 and win else "B"
		g = int(g * D[2]); xp = int(xp * D[2]); Profile.trials[trial] = maxi(int(Profile.trials.get(trial, 0)), kills if trial == "time" else wave); if wave >= 5 or kills >= 20: it = Profile.roll_item(tier + wave * 0.08)
	var pk := 1.15 if Profile.pet == "pet_owl" else 1.0; g = int(g * pk * (1.0 + P.S.gold / 100.0)); xp = int(xp * pk); Profile.earn(g, c); var up := Profile.add_xp(hid, xp); Profile.heroes[hid].runs += 1; Profile.add_bond(hid, 2 if rank in ["S", "A"] else 1); Profile.save()
	res = {win = win, rank = rank, gold = g, coin = Loot.bag.coin, cry = c + int(Loot.bag.gem), xp = xp, up = up, item = it, time = time, kills = kills, combo = P.best_hits, taken = int(P.taken), first = first, mission = mission, trial = trial, wave = wave, found = found}; in_run = false; Sound.sfx("win"); finished.emit(res); RiftMenu.instance.results(res)
