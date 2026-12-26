extends Node
## Режиссёр: исполняет сценарии, меняет локации, расставляет персонажей, проводит бои и ведёт к цели.
signal scene_done(id: String)
signal arrived(loc: String)
var main: Main
var busy := false
var traveling := false
var ally := ""
var auto_choice := Callable()      ## для автотеста: (scene, line, список) -> индекс
var env_over := ""
var _reveal := false
var _cam_auto := true
var _temp := false
var _skip_adv := false
var _last := ""
var _side := 1.0
var _gen := 0                      ## поколение: выход в меню обрывает сценарий
var _fight_on := false
var _puzzle: MirrorPuzzle
var _ended := false

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func stage_env() -> String: return env_over if env_over != "" else str(Game.cur().env)
func hud() -> HUD: return main.hud
func dlg() -> DialogueUI: return main.dlg
func rig() -> CameraRig: return main.rig
func loc() -> Location: return Location.current
func pl() -> Player: return loc().player if loc() else null
func fast() -> bool: return dlg().skipping or dlg().auto

# ------------------------------------------------ запуск и переходы
func new_game() -> void: _stop(); Game.reset(); Game.in_game = true; await travel("town", "start")
func resume(slot: int) -> void:
	_stop()
	if Game.load_slot(slot): Game.in_game = true; await travel(Game.location, Game.spawn)
func _stop() -> void: _gen += 1; busy = false; traveling = false; _fight_on = false; _ended = false; ally = ""; env_over = ""; get_tree().paused = false; Engine.time_scale = 1.0; dlg().close()
func to_menu() -> void:
	if Game.in_game: autosave()
	_stop(); Game.in_game = false; await main.show_menu()

func _nearest_spawn() -> String:
	var best := Game.spawn; var bd := 1e9; if loc() == null or pl() == null: return best
	for m: Node3D in loc().get_node("Markers").get_children():
		var d := m.global_position.distance_to(pl().global_position)
		if d < bd: bd = d; best = m.name
	return best
func autosave() -> bool:
	if not Game.in_game or loc() == null or _ended: return false
	if loc().id == Game.location and not busy and not traveling: Game.spawn = _nearest_spawn()
	return Game.save(0)

func travel(to: String, spawn := "start", quiet := false) -> void:
	if traveling: return
	var g := _gen; traveling = true
	if pl(): pl().lock(true)
	await hud().fade(1.0, 0.45)
	if g != _gen: return
	hud().loading(StoryData.PLACES[to]); if loc(): loc().free()
	_puzzle = null; Enemy.attackers = 0; var path := "res://scenes/locations/%s.tscn" % to
	for i in 2: await get_tree().process_frame # успеть показать надпись загрузки
	if g != _gen: return
	var ps: PackedScene = load(path) # не в потоке: фоновая загрузка одновременно с выгрузкой старой локации изредка роняла движок
	var l: Location = ps.instantiate(); main.world.add_child(l); l.begin(stage_env())
	var p := Player.new(); p.cam = rig(); var m := l.marker(spawn); p.position = m.global_position + Vector3.UP * 0.05; l.player = p; l.add_child(p); rig().target = p; p.died.connect(_on_died)
	p.visual.rotation.y = m.global_rotation.y; var pn := _near_portal(p.global_position)
	if pn: p.face_now(p.global_position * 2.0 - pn.global_position)
	Game.location = to; Game.spawn = spawn; Game.visited[to] = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	if g != _gen: return
	p.global_position = l.ground(m.global_position); refresh(true); rig().end(); Sound.music(l.music); traveling = false; hud().loading("")
	if quiet: p.lock(true); arrived.emit(to); return
	autosave(); hud().set_play(true); arrived.emit(to)
	var c := Game.cur()
	if c.kind == "auto" and c.loc == to and not busy: _reveal = true; run(c.scene); return
	if not busy: hud().place(l.title); hud().fade(0.0, 0.7)
func _near_portal(p: Vector3) -> Interactable:
	for n in get_tree().get_nodes_in_group("interact"): if n is Interactable and n.kind == "portal" and n.global_position.distance_to(p) < 7.0: return n
	return null
func fast_travel(to: String) -> void:
	if busy or traveling or not Game.visited.has(to): return
	if loc() and loc().nearest_enemy(pl().global_position, 14.0): hud().message("Рядом враги — сейчас не уйти"); return
	travel(to, "start")

## Расстановка персонажей и сюжетных объектов под текущий этап
func refresh(full := false) -> void:
	var l := loc(); if l == null: return
	for n: NPC in get_tree().get_nodes_in_group("npc"): n.queue_free(); n.remove_from_group("npc")
	for n in get_tree().get_nodes_in_group("interact"): if n is Interactable and n.story: n.remove_from_group("interact"); n.queue_free()
	for e in get_tree().get_nodes_in_group("enemy"): if full or e.dead: e.remove_from_group("enemy"); e.queue_free()
	_temp = false; var c := Game.cur(); var idx := Game.stage
	if l.env_name != stage_env() and l.env_override == "": l.begin(stage_env())
	if c.kind == "talk" and c.loc == l.id: _npc(c.who, c.at, c.scene, "idle")
	for q: Dictionary in StoryData.CAST:
		if q.loc != l.id or idx < StoryData.stage_index(q.from) or idx > StoryData.stage_index(q.to) or (c.get("who", "") == q.id): continue
		if q.has("cond") and not Game.check(q.cond): continue
		var n := _npc(q.id, q.at, q.scene, q.get("anim", "idle")); n.wander = q.get("wander", 0.0)
	if c.kind == "use" and c.loc == l.id: _point(c.at, c.label, c.scene)
	if c.kind == "collect": for q: Dictionary in c.points: if q.loc == l.id and not Game.flags.has("pt_" + q.scene): _point(q.at, q.label, q.scene)
	if l.id == "sanctum" and Game.flags.has("mirrors") and _puzzle == null: _puzzle = MirrorPuzzle.new(); l.add_child(_puzzle); _puzzle.setup(l, Game.flags.has("mirrors_done")); _puzzle.solved.connect(func() -> void: run("c5_mirrors_done"))
	if full and l.is_dark() and StoryData.ROAM.has(l.id) and Game.flags.has("light"):
		for q: Array in StoryData.ROAM[l.id]:
			var p := Vector3(q[1], 0, q[2]); if p.distance_to(Vector3(pl().global_position.x, 0, pl().global_position.z)) > 16.0: var e := l.spawn_enemy(q[0], p + Vector3.UP * 0.2); e.aggro = 9.0
	hud().refresh()
func _npc(id: String, at: String, sc: String, an: String) -> NPC:
	var m := loc().marker(at); var n := loc().spawn_npc(id, m.global_position, m.global_rotation.y); n.talk_scene = sc; n.idle_anim = an; n.visual.play(an, 0.0); return n
func _point(at: String, label: String, sc: String) -> void:
	var i := Interactable.new(); i.kind = "scene"; i.label = label; i.target = sc; i.story = true; i.reach = 0.5; loc().add_child(i); i.global_position = loc().marker(at).global_position + Vector3.UP * 0.9

func _process(_d: float) -> void:
	if busy or traveling or not Game.in_game or loc() == null or pl() == null or get_tree().paused: return
	var c := Game.cur()
	if c.kind == "reach" and c.loc == loc().id and not pl().dead:
		var p := loc().marker(c.at).global_position - pl().global_position; if absf(p.y) < 3.5 and Vector2(p.x, p.z).length() < 2.8: run(c.scene)

# ------------------------------------------------ цель и маршрут
func route(from: String, to: String) -> String:
	var q: Array = [from]; var prev := {from: ""}
	while q.size() > 0:
		var a: String = q.pop_front()
		if a == to: break
		for b: String in StoryData.LINKS[a]: if not prev.has(b): prev[b] = a; q.append(b)
	if not prev.has(to): return ""
	var s := to; while prev[s] != from and prev[s] != "": s = prev[s]
	return s
func objective() -> Dictionary:
	var c := Game.cur(); var out := {text = c.text, pos = null}; if loc() == null or c.loc == "": return out
	var goals: Array = []
	if c.kind == "collect":
		var left := 0; for q: Dictionary in c.points: if not Game.flags.has("pt_" + q.scene): left += 1; goals.append([q.loc, q.at])
		out.text = "%s (%d/%d)" % [c.text, c.points.size() - left, c.points.size()]
	else: goals.append([c.loc, c.get("at", "")])
	var bd := 1e9
	for g: Array in goals:
		var p := Vector3.INF
		if g[0] == loc().id: if g[1] != "": p = loc().marker(g[1]).global_position
		if g[0] != loc().id:
			var r := route(loc().id, g[0]); var po := loc().portal_to(r) if r != "" else null; if po: p = po.global_position
			if goals.size() > 1 and p != Vector3.INF and out.pos != null: continue
		if p != Vector3.INF: var d := p.distance_to(pl().global_position); if d < bd or (g[0] == loc().id and bd > 1e8): bd = d; out.pos = p + Vector3.UP * 1.9
	return out

# ------------------------------------------------ события мира
func rest() -> void:
	Game.hp = Game.max_hp(); Game.hp_changed.emit(); await hud().fade(1.0, 0.6)
	var ok := autosave(); await get_tree().create_timer(0.5).timeout
	hud().fade(0.0, 0.8); hud().message("Вы отдохнули. Игра сохранена" if ok else "Не удалось сохранить игру")
func item_taken(id: String) -> void:
	if id == "page":
		Game.quest_start("pages"); Game.quest_step("pages"); hud().examine("Страница дневника Морены", PAGES[(Game.count("page") - 1) % PAGES.size()])
		if Game.count("page") >= 5: Game.quest_done("pages")
	elif id == "gear": Game.quest_step("clock")
	elif id == "amber": Game.quest_step("amber")
	elif id == "herb": Game.quest_step("herbs")
	autosave()
const PAGES := [
	"«1612, август. Агния кашляет кровью. Светлана носит воду мёртвым — говорит, живым уже некому. Завтра мы сойдём под гору».",
	"«Источник не злой. Он — как зеркало в пустой комнате: показывает то, что принесли. Мы принесли страх».",
	"«Северин больше не согревает руки у огня. Он говорит, что счастлив. Я слышу, как он считает удары моего сердца — и боится сбиться».",
	"«Жить, а не ждать. Вот всё, о чём я его прошу. Он сидит у окна часами, будто смерть приедет почтовой каретой».",
	"«Я спущусь одна. Не умирать — сказать: хватит. Уговор держится, пока мы верим, что должны».",
	"«Если кто-нибудь найдёт эти листы: скажите Северину, что я не жалею. Скажите сёстрам, что я не злюсь».",
	"«Здесь темно и тихо. Я пою, чтобы помнить имя. Сегодня забыла вторую строку».",
	"«Они приходят на мой голос. Туман, который хочет стать людьми. Я говорю им: домой. Они не знают, где это».",
	"«Морена. Морена. Морена. Меня зовут…» Дальше чернила расплылись.",
	"«Агния сожгла свой портрет, Светлана забыла моё лицо. Только он помнит. Бедный мой. Лучше бы забыл».",
	"«Тот, кто прочтёт: дверь не надо держать. Её можно отпустить»."]
func enemy_down(e: Enemy) -> void:
	if Game.check("active.patrol") and loc().id == "forest":
		Game.quest_step("patrol"); var n := int(Game.quests.patrol.stage)
		if n >= 6 and not Game.flags.has("patrol_ready"): Game.flags["patrol_ready"] = true; hud().message("Лес затих. Можно доложить Громову")
	if e.kind == "caller" and randf() < 0.5: loc().drop("herb", e.global_position)
func mirror_turned() -> void: if _puzzle: _puzzle.update()
func _on_died() -> void:
	if _fight_on: return
	var g := _gen; await get_tree().create_timer(1.6).timeout
	if g != _gen: return
	await hud().death()
	if g != _gen: return
	Game.hp = Game.max_hp(); travel(Game.location, Game.spawn)

# ------------------------------------------------ исполнение сценария
func run(id: String, npc: NPC = null) -> void:
	if busy or traveling or loc() == null: return
	if not Dialogue.scenes().has(id): push_error("Нет сцены " + id); return
	var g := _gen; busy = true; _skip_adv = false; _cam_auto = true; _last = ""; var c := Game.cur(); var st := Game.stage; var point := false
	if c.kind == "collect": for q: Dictionary in c.points: if q.scene == id: point = true
	var story: bool = point or id == c.get("scene", "")
	pl().lock(true); hud().set_play(false); dlg().begin()
	if story: for e in get_tree().get_nodes_in_group("enemy"): e.remove_from_group("enemy"); e.queue_free()
	for n: NPC in get_tree().get_nodes_in_group("npc"): n.scripted = true; n.move_to = Vector3.INF; n.visual.play(n.idle_anim)
	if npc: _pair(pl(), npc)
	await _exec(id, g)
	if g != _gen: return
	if point:
		Game.flags["pt_" + id] = true; Game.progress += 1; var all := true
		for q: Dictionary in c.points: if not Game.flags.has("pt_" + q.scene): all = false
		if all:
			await _exec(c.scene, g)
			if g != _gen: return
			if Game.stage == st: Game.advance()
	elif story and Game.stage == st and not _skip_adv: Game.advance()
	dlg().finish()
	if _ended: return
	if Game.stage != st or _temp or point:
		await hud().fade(1.0, 0.35)
		if g != _gen: return
		refresh(false); rig().end()
	else:
		for n: NPC in get_tree().get_nodes_in_group("npc"): n.scripted = false; n.visual.emotion(""); n.visual.look.target = null; n.visual.talking = false
		rig().end()
	pl().visual.emotion(""); pl().visual.talking = false; pl().visual.look.target = null; pl().visual.visible = true; Sound.hush(); Sound.music(loc().music); busy = false; _reveal = false
	var nx := Game.cur(); scene_done.emit(id)
	if Game.stage != st and nx.kind == "auto" and nx.loc == loc().id: _reveal = true; run(nx.scene); return
	pl().lock(false); hud().set_play(true); hud().fade(0.0, 0.5); autosave()

func _exec(id: String, g: int) -> void:
	var s: Array = Dialogue.scenes()[id]; var pc := 0
	while pc < s.size():
		if g != _gen: return
		var o: Dictionary = s[pc]; pc += 1
		match str(o.op):
			"say": await _say(o)
			"choice":
				var list: Array = o.list.filter(func(q: Dictionary) -> bool: return q.cond == "" or Game.check(q.cond)); var i := 0
				await _show()
				if auto_choice.is_valid(): i = auto_choice.call(id, o.list[0].line, list)
				else: hud().no_title(); i = await dlg().choose(list.map(func(q: Dictionary) -> String: return q.text))
				if g != _gen: return
				var ch: Dictionary = list[i]; for f: String in ch.fx: await _cmd(f.split(" ", false), g)
				if ch.to != "": pc = _label(s, ch.to, id)
			"cmd":
				var a: Array = o.args
				if a[0] == "goto": pc = _label(s, a[1], id)
				elif a[0] == "if":
					var raw: String = o.raw; if Game.check(raw.substr(3).get_slice("->", 0)): pc = _label(s, raw.get_slice("->", 1).strip_edges(), id)
				elif a[0] == "end": return
				elif a[0] == "call": await _exec(a[1], g)
				else: await _cmd(a, g)
func _label(s: Array, n: String, id: String) -> int:
	for i in s.size(): if s[i].op == "label" and s[i].name == n: return i + 1
	push_error("Сцена %s: нет метки %s" % [id, n]); return s.size()

func actor(id: String) -> Actor: return pl() if id in ["vera", "think"] else loc().npc(id)
func _wait(t: float) -> void:
	var g := _gen
	while t > 0.0 and not fast() and g == _gen: await get_tree().process_frame; t -= get_process_delta_time()
func _show() -> void: if _reveal: _reveal = false; hud().fade(0.0, 0.8)
func _pair(a: Actor, b: Actor) -> void:
	if a == null or b == null or a == b: return
	for q: Array in [[a, b], [b, a]]:
		var x: Actor = q[0]; var y: Actor = q[1]; x.visual.look.target = y; var v := y.global_position - x.global_position; v.y = 0.0
		if absf(x.facing().signed_angle_to(v, Vector3.UP)) > 0.7 and x.move_to == Vector3.INF and not x.visual.current() in ["lie", "sit", "kneel", "embrace"]: _turn(x, y.global_position)
func _turn(a: Actor, p: Vector3) -> void:
	var v := p - a.global_position; var r := a.visual.rotation.y; var t := r + wrapf(atan2(v.x, v.z) - a.rotation.y - r, -PI, PI)
	if fast(): a.visual.rotation.y = t
	else: a.create_tween().tween_property(a.visual, "rotation:y", t, 0.4).set_trans(Tween.TRANS_SINE)
func _partner(who: String) -> Actor:
	var me := actor(who); var best: Actor = null; var bd := 9.0
	if _last != "" and _last != who and actor(_last): return actor(_last)
	if me != pl() and me != null: return pl()
	for n: NPC in get_tree().get_nodes_in_group("npc"): if n.visible: var d := n.global_position.distance_to(pl().global_position); if d < bd: bd = d; best = n
	return best
func _say(o: Dictionary) -> void:
	var who: String = o.who; var a := actor(who) if who != "note" else null
	if a and who != "think":
		var b := _partner(who); _pair(a, b)
		if _cam_auto and not fast(): _talk_cam(a, b, who != _last)
		a.visual.emotion(o.emo); a.visual.talking = true
		if a.visual.current() == "idle" and str(o.text).length() > 45: a.visual.play(["talk1", "talk2"].pick_random(), 0.35)
		_last = who
	elif a: a.visual.emotion(o.emo)
	await _show(); await dlg().say(who, o.text)
	if a and is_instance_valid(a): a.visual.talking = false; if a.visual.current() in ["talk1", "talk2"]: a.visual.play("idle", 0.4)

# --- камера диалогов
func _talk_cam(a: Actor, b: Actor, fresh: bool) -> void:
	if not fresh and randf() < 0.5: return
	if fresh: _side = -_side if randf() < 0.3 else _side
	var h := a.eye_pos(); var f := a.facing()
	if b: f = b.eye_pos() - h; f.y = 0.0; f = f.normalized()
	var s := f.cross(Vector3.UP) * _side; var d := h.distance_to(b.eye_pos()) if b else 9.0
	if b and randf() < 0.55 and d < 4.0 and d > 0.9: rig().shot(b.eye_pos() - f * -0.62 + s * 0.44 + Vector3.UP * 0.06, h + Vector3.DOWN * 0.06, 36.0, 0.0, s * 0.02)
	else: rig().shot(h + f * 1.35 + s * 0.55 + Vector3.UP * 0.03, h - s * 0.12 + Vector3.DOWN * 0.07, 36.0, 0.0, s * -0.025)
func _pos_of(n: String) -> Vector3:
	var a := actor(n) if n == "vera" or StoryData.NAMES.has(n) or n == "wolf" else null; if a and not loc().has_marker(n): return a.global_position
	return loc().marker(n).global_position if loc().has_marker(n) else (a.global_position if a else pl().global_position)
func _cam(a: Array) -> void:
	match str(a[1]):
		"auto": _cam_auto = true
		"close":
			var x := actor(a[2]); if x == null: return
			_cam_auto = true; var h := x.eye_pos(); var f := x.facing(); var s := f.cross(Vector3.UP); rig().shot(h + f * (1.15 if a[2] != "wolf" else 2.0) + s * 0.4, h - s * 0.08 + Vector3.DOWN * 0.05, 36.0, 0.0, -f * 0.03)
		"two":
			_cam_auto = false; var x := actor(a[2]); var y := actor(a[3]); if x == null or y == null: return
			var m := (x.eye_pos() + y.eye_pos()) / 2.0; var f := y.global_position - x.global_position; f.y = 0.0; var s := f.normalized().cross(Vector3.UP); rig().shot(m + s * (2.0 + f.length() * 0.7) + Vector3.DOWN * 0.12, m + Vector3.DOWN * 0.2, 42.0, 0.0, f.normalized() * 0.09)
		"over":
			_cam_auto = false; var x := actor(a[2]); var t := _pos_of(a[3]) + Vector3.UP * 1.5; var f := t - x.eye_pos(); f.y = 0.0; if f.length() < 1.0: f = x.facing()
			f = f.normalized(); rig().shot(x.eye_pos() - f * 1.3 + f.cross(Vector3.UP) * 0.5 + Vector3.UP * 0.1, x.eye_pos() + f * 3.0, 45.0, 0.0, f * 0.05)
		"wide":
			_cam_auto = false; var c := _pos_of(a[2]) + Vector3.UP * 1.2; var an := deg_to_rad(float(a[5])); var d := Vector3(sin(an), 0, cos(an)); rig().shot(c + d * float(a[3]) + Vector3.UP * (float(a[4]) - 1.2), c, 48.0, 0.0, d.cross(Vector3.UP) * float(a[6] if a.size() > 6 else 0.0))
	await _show()

func _walk(a: Actor, p: Vector3, spd: float, wait: bool, mk: Node3D) -> void:
	var g := _gen; var fin := func() -> void: if is_instance_valid(a): a.move_to = Vector3.INF; a.visual.play("idle")
	if fast(): a.global_position = loc().ground(p); a.visual.rotation.y = mk.global_rotation.y; return
	a.walk_to(p, Callable(), spd); var t := 0.0
	if not wait: return
	while a.move_to != Vector3.INF and t < 7.0 and g == _gen and not fast(): await get_tree().physics_frame; t += get_physics_process_delta_time()
	if g != _gen or not is_instance_valid(a): return
	if a.move_to != Vector3.INF: a.global_position = loc().ground(p)
	fin.call(); _turn(a, a.global_position + mk.global_basis.z)

func _cmd(a: Array, g: int) -> void:
	var n: String = a[1] if a.size() > 1 else ""
	match str(a[0]):
		"set": Game.flags[n] = float(a[2]) if a.size() > 2 else true; Game.state_changed.emit()
		"unset": Game.flags.erase(n)
		"rel": Game.add_rel(n, int(a[2]))
		"give": Game.give(n, int(a[2]) if a.size() > 2 else 1)
		"take": Game.take(n, int(a[2]) if a.size() > 2 else 1)
		"xp": Game.add_xp(int(n))
		"heal": Game.heal(999.0)
		"quest":
			if n == "start": Game.quest_start(a[2])
			elif n == "done": Game.quest_done(a[2])
			else: Game.quest_step(a[2])
		"stage": Game.goto_stage(n); _skip_adv = true
		"cam": await _cam(a)
		"anim": var x := actor(n); if x: x.visual.play(a[2], 0.3, 1.0, true)
		"emote": var x := actor(n); if x: x.visual.emotion(a[2])
		"face": var x := actor(n); var y := actor(a[2]); if x and y: _turn(x, y.global_position); x.visual.look.target = y
		"place":
			_temp = true; var m := loc().marker(a[2]); var x := actor(n)
			if x == null: x = loc().spawn_npc(n, m.global_position, m.global_rotation.y); (x as NPC).scripted = true; (x as NPC).talk_scene = ""
			else: x.global_position = loc().ground(m.global_position); x.visual.rotation.y = m.global_rotation.y; x.move_to = Vector3.INF; x.visual.play("idle"); x.visible = true
			if a.size() > 4 and a[3] == "face": var y := actor(a[4]); if y: x.face_now(y.global_position)
		"hide": var x := loc().npc(n); if x: x.remove_from_group("npc"); x.queue_free(); _temp = true
		"move": var x := actor(n); var m := loc().marker(a[2]); if x: _temp = true; await _walk(x, m.global_position, 1.7, a.has("wait"), m)
		"fade": _reveal = false; var t := float(a[2]) if a.size() > 2 else 0.6; await hud().fade(1.0 if n == "out" else 0.0, 0.0 if fast() else t)
		"wait": await _show(); await _wait(float(n))
		"music": Sound.music(n)
		"sfx": Sound.sfx(n)
		"shake": rig().shake(float(n)); Settings.buzz(120)
		"burst": var x := actor(n); if x: FX.burst(x.global_position + Vector3.UP, 6.0, Color("#9fe0ff"))
		"env": env_over = n; loc().begin(n)
		"title": var q := " ".join(a.slice(1)).split("|"); if not fast(): hud().title(q[0], q[1])
		"card": if not fast(): await hud().card(" ".join(a.slice(1)))
		"fight": await _fight(a.slice(1), g)
		"ending": await _ending(n, g)
		_: push_error("Неизвестная команда сценария: " + " ".join(a))

# ------------------------------------------------ бой
func _fight(a: Array, g: int) -> void:
	var kinds: Array = []; var at := ""; var i := 0; ally = ""
	while i < a.size():
		if a[i] == "at": at = a[i + 1]; i += 2
		elif a[i] == "ally": ally = a[i + 1]; i += 2
		else: kinds.append(a[i]); i += 1
	_reveal = false; _fight_on = true; _temp = true; dlg().finish(); var p := pl(); var m := loc().marker(at if at != "" else "start"); var start := p.global_position; var prev := loc().music; Game.hp = maxf(Game.hp, Game.max_hp() * 0.7); Game.hp_changed.emit()
	var boss := ""; for k: String in kinds: if Enemy.KINDS[k].get("boss", false): boss = k; var bn := loc().npc(k); if bn: bn.remove_from_group("npc"); bn.queue_free()
	Sound.music("boss" if boss != "" else "battle", 0.8)
	while true:
		Enemy.attackers = 0; var c := m.global_position; if c.distance_to(p.global_position) > 12.0: c = p.global_position
		for j in kinds.size():
			var an := TAU * j / kinds.size() + 0.6; var r := 5.0 if not loc().indoor else 2.6; var e := loc().spawn_enemy(kinds[j], _free_spot(c, c + Vector3(sin(an), 0, cos(an)) * r), true); e.face_now(p.global_position)
		if ally != "": var n := loc().npc(ally); if n == null: n = loc().spawn_npc(ally, p.global_position + Vector3(1.2, 0, 0.6)); n.talk_scene = ""
		if ally != "": var n := loc().npc(ally); n.scripted = false; n.fighter = Companion.new(n, ally)
		rig().end(); p.lock(false); hud().set_play(true); if hud().dark(): hud().fade(0.0, 0.4)
		hud().boss(boss)
		while not p.dead and loc().enemies().size() > 0:
			await get_tree().physics_frame
			if g != _gen: return
			if boss != "" and loc().enemies().filter(func(e: Enemy) -> bool: return e.kind == boss).is_empty(): for e: Enemy in loc().enemies(): e.hurt(9999.0, Vector3.UP)
		if not p.dead: break
		await get_tree().create_timer(1.4).timeout
		if g != _gen: return
		await hud().death()
		if g != _gen: return
		for e in get_tree().get_nodes_in_group("enemy"): e.remove_from_group("enemy"); e.queue_free()
		p.global_position = start; p.revive(); hud().fade(0.0, 0.5)
	hud().boss(""); if not fast(): Engine.time_scale = 0.4
	await get_tree().create_timer(0.5 if fast() else 1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	if g != _gen: return
	p.lock(true); hud().set_play(false); await hud().fade(1.0, 0.0 if fast() else 0.35)
	for e in get_tree().get_nodes_in_group("enemy"): e.remove_from_group("enemy"); e.queue_free()
	if ally != "": var n := loc().npc(ally); if n: n.fighter = null; n.scripted = true; n.visual.play("idle"); n.global_position = loc().ground(p.global_position + p.facing() * 1.7); n.face_now(p.global_position); p.face_now(n.global_position)
	_fight_on = false; Sound.music(prev); dlg().begin(); _cam_auto = true; _last = ""; rig().end(); rig().begin(); _reveal = true; hud().fade(0.0, 0.5)
func _free_spot(from: Vector3, to: Vector3) -> Vector3:
	var map := loc().get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0: var q := NavigationServer3D.map_get_closest_point(map, to); if q.distance_to(to) < 6.0: return q
	return from

# ------------------------------------------------ финал
func _ending(id: String, g: int) -> void:
	Game.unlock_ending(id); _ended = true; var e: Dictionary = StoryData.ENDINGS[id]; Game.goto_stage("end"); Game.save(0); dlg().finish(); hud().set_play(false); Sound.music("ending" if id != "night" else "sanctum")
	env_over = e.env; await travel("town", "park", true)
	if g != _gen: return
	pl().lock(true); pl().visual.visible = false; for n: NPC in get_tree().get_nodes_in_group("npc"): n.visible = false
	rig().shot(Vector3(26, 13, 34), Vector3(0, 3, -10), 50.0, 0.0, Vector3(-0.5, 0.02, -0.12)); pl().visual.visible = false; await hud().fade(0.0, 0.1 if fast() else 2.5)
	if g != _gen: return
	await hud().ending(e.name, e.text, epilogue(id))
	if g != _gen: return
	Game.in_game = false; to_menu()
func epilogue(id: String) -> Array:
	var f := Game.flags; var out: Array = []
	if f.has("love_ilmar") and id != "frost": out.append("Ильмар открыл мастерскую для всех. На двери табличка: «Чиню время. Недорого»." if id == "dawn" else "Ильмар больше не заводит часы. Он ждёт — и впервые это слово не звучит как приговор.")
	if f.has("love_dan") and id != "ash": out.append("Дан построил дом на границе леса и города. Дверь выходит на обе стороны." if id == "dawn" else "Дан каждое полнолуние приходит к старой шахте. Лес расступается перед ним.")
	if f.has("gave_light"): out.append("Рита поёт детям колыбельную, которой её никто не учил.")
	elif f.has("rita_blood"): out.append("Рита больше не мёрзнет. По вечерам она слышит, как падает снег, и записывает это в летопись.")
	else: out.append("Рита дописала учебник. Глава о 1612 годе заняла половину книги.")
	if f.has("severin_ally"): out.append("Северин Аргаст впервые за четыре века вышел в город днём. Купил хлеба. Не знал, что с ним делать, и отдал детям." if id == "dawn" else "Северин снял траур и распустил двор. Особняк теперь — библиотека.")
	elif f.has("severin_locked"): out.append("В зале Инея по-прежнему горит одна свеча. Тот, кто сидит у окна, учится не ждать.")
	if f.has("spared_kassia"): out.append("Кассия уехала первой же маршруткой. Прислала открытку с морем. Без подписи, но с угрозой.")
	if Game.check("quest.patrol"): out.append("Лейтенант Громов сдал папку «Лес» в архив с пометкой: «Маяк работает».")
	if Game.check("quest.amber"): out.append("На празднике урожая Агата надела бусы дочери. Все бусины были на месте.")
	if Game.check("quest.clock"): out.append("Часы, стоявшие с 1897 года, ни разу не отстали.")
	return out
