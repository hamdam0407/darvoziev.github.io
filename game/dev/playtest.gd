extends Node
## Автотест. godot --path game -- --test <режим> ...
##  shot loc env out x y z tx ty tz [fov]   — снимок места
##  views loc env dir                        — снимки от каждого маркера за спиной игрока
##  play <концовка> [stage]                  — прохождение всего сюжета ботом
##  saves | touch | perf loc env
var A: PackedStringArray
var fails := 0
func ok(c: bool, t: String) -> void:
	printerr("[OK] " if c else "[FAIL] ", t); if not c: fails += 1
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; RenderingServer.render_loop_enabled = false; A = OS.get_cmdline_user_args(); A = A.slice(A.find("--test") + 1); await get_tree().process_frame; if A.size() > 0 and A[0] == "rift": var rt: Node = (load("res://dev/rift_test.gd") as GDScript).new(); rt.A = A; rt.T = self; add_child(rt); return
	if A.size() > 0: await call("t_" + A[0]); print("ИТОГ: ошибок ", fails); get_tree().quit(1 if fails else 0)
func frames(n: int) -> void: for i in n: await get_tree().process_frame
# отрисовка включается только на последние кадры перед снимком; требует --fixed-fps 60 (уберите, если появятся GPU-частицы)
func snap(p: String) -> void: RenderingServer.render_loop_enabled = true; await frames(4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(p); RenderingServer.render_loop_enabled = false
func goto_(l: String, env: String, sp := "start") -> void: Game.in_game = true; Game.stage = StoryData.stage_index("end"); Director.env_over = env; await Director.travel(l, sp, true)
func t_shot() -> void:
	Game.reset(); await goto_(A[1], A[2]); var f := func(i: int) -> float: return float(A[i])
	Director.main.hud.fade(0, 0); Director.pl().visual.visible = false; Director.rig().begin(); var c := Director.rig().cam; c.global_position = Vector3(f.call(4), f.call(5), f.call(6)); c.look_at(Vector3(f.call(7), f.call(8), f.call(9))); c.fov = f.call(10) if A.size() > 10 else 55.0; await frames(12); await snap(A[3])
func t_views() -> void:
	Game.reset(); await goto_(A[1], A[2]); Director.main.hud.fade(0, 0); var ms := Director.loc().get_node("Markers").get_children(); var only := A[4].split(",") if A.size() > 4 else PackedStringArray()
	for m: Node3D in ms:
		if only.size() > 0 and not m.name in only: continue
		Director.pl().global_position = Director.loc().ground(m.global_position); Director.pl().visual.rotation.y = m.global_rotation.y; Director.rig().end(); await frames(8); await snap("%s/%s_%s.png" % [A[3], A[1], m.name])
func t_perf() -> void:
	RenderingServer.render_loop_enabled = true
	Settings.quality = int(A[3]) if A.size() > 3 else 1; Settings.apply(); Game.reset(); await goto_(A[1], A[2]); Director.main.hud.fade(0, 0); Director.rig().end(); var md := 0; var mt := 0
	for i in 8: Director.rig().yaw = i * TAU / 8; await frames(3); md = maxi(md, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); mt = maxi(mt, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("ПРОИЗВ %s/%s q%d: вызовов %d, треугольников %d, видеопамять %d МБ, текстуры %d МБ" % [A[1], A[2], Settings.quality, md, mt, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576])

# ------------------------------------------------ прохождение ботом
var plan := {}
var god := true
var min_hp := 1.0
var deaths := 0
var log_: Array = []
func pick(sc: String, _ln: int, list: Array) -> int:
	for i in list.size():
		var fx := ";".join(PackedStringArray(list[i].fx))
		for w: String in plan.want: if w in fx.replace(" ", "_"): return i
	for i in list.size(): for w: String in ["quest_start"]: if w in str(list[i].fx).replace(" ", "_"): return i
	if sc.begins_with("amb_"): for i in list.size(): if list[i].to in ["help", "yes", "clock", "find", "q"]: return i
	return 0
const PLANS := {
	dawn = {want = ["set_with_ilmar", "set_diary_both", "set_chose_ball", "set_love_ilmar", "set_spared_kassia", "set_final_ilmar", "set_persuaded", "set_severin_ally", "set_end_dawn", "take_herb", "set_gromov_helps"]},
	frost = {want = ["set_with_ilmar", "set_diary_ilmar", "set_chose_ball", "set_love_ilmar", "set_judged_kassia", "set_final_ilmar", "set_end_frost", "set_rita_blood", "set_severin_locked"]},
	ash = {want = ["set_with_dan", "set_diary_dan", "set_chose_fire", "set_love_dan", "set_spared_kassia", "set_final_dan", "set_end_ash", "set_gave_light"]},
	keeper = {want = ["set_with_dan", "set_chose_fire", "set_friend_dan", "set_final_dan", "set_end_keeper"]},
	night = {want = ["set_with_ilmar", "set_chose_ball", "set_friend_ilmar", "set_final_ilmar", "set_end_night"]}}
func path_ok(a: Vector3, b: Vector3) -> bool:
	var map := Director.loc().get_world_3d().navigation_map; var pth := NavigationServer3D.map_get_path(map, a, b, true); if pth.size() < 1: return false
	var e := pth[-1]; return Vector2(e.x - b.x, e.z - b.z).length() < 1.6
func steer(to: Vector3) -> void:
	var p := Director.pl(); var d := p.nav_dir(to); var l := Basis(Vector3.UP, -Director.rig().yaw) * d; Director.hud().pad.stick = Vector2(l.x, l.z)
## Идёт к точке настоящим управлением; true, если дошёл
func walk(to: Vector3, near: float, tmax := 70.0) -> bool:
	var t := 0.0
	while t < tmax:
		if Director.busy or Director.traveling: Director.hud().pad.stick = Vector2.ZERO; return true
		var p := Director.pl(); fight_step(p); if p == null: await frames(2); continue
		var q := to - p.global_position; if Vector2(q.x, q.z).length() < near: Director.hud().pad.stick = Vector2.ZERO; return true
		if Director.loc().nearest_enemy(p.global_position, 6.0) == null: steer(to)
		await get_tree().physics_frame; t += 1.0 / 60.0
	var q := Director.pl(); print("   тупик: стик ", Director.hud().pad.stick, " busy ", q.busy, " стена ", q.is_on_wall(), " враг ", Director.loc().nearest_enemy(q.global_position, 15.0), " след ", q.nav.get_next_path_position(), " конец ", q.nav.get_final_position()); for k in q.get_slide_collision_count(): print("     ", q.get_slide_collision(k).get_collider().get_parent().name, "/", q.get_slide_collision(k).get_collider().name, " ", q.get_slide_collision(k).get_normal())
	Director.hud().pad.stick = Vector2.ZERO; return false
func fight_step(p: Player) -> void:
	if p == null: return
	if god: Game.hp = maxf(Game.hp, Game.max_hp() * 0.9)
	min_hp = minf(min_hp, Game.hp / Game.max_hp()); if p.dead and not get_meta("d", false): deaths += 1
	set_meta("d", p.dead)
	if p.locked or p.dead: return
	var e := Director.loc().nearest_enemy(p.global_position, 15.0); if e == null: return
	if not god and Game.hp < Game.max_hp() * 0.4: if not Game.use_item("tea"): Game.use_item("herb")
	var dd := e.global_position.distance_to(p.global_position); var threat := false
	for f: Enemy in Director.loc().enemies(): if f.st == Enemy.S.WIND and f.t < 0.2 and f.t > -0.05 and f.global_position.distance_to(p.global_position) < 3.0: threat = true
	if threat and not god and randf() < 0.10: p.dodge()
	elif p.light_cd <= 0.0 and dd < 4.0 and Game.flags.has("light"): p.light()
	elif dd < 2.0:
		Director.hud().pad.stick = Vector2.ZERO
		if randf() < 0.25: p.attack()
	else: steer(e.global_position)
func _physics_process(_d: float) -> void: if Director._fight_on and Director.pl(): fight_step(Director.pl())
func settle(tmax := 240.0) -> bool:
	var t := 0.0; while (Director.busy or Director.traveling or Director.loc() == null) and t < tmax and Game.in_game: await get_tree().physics_frame; t += 1.0 / 60.0
	return t < tmax
func use_near(want: Node3D) -> void:
	for i in 40:
		if Director.busy: return
		Director.pl()._find_near(); if Director.pl().near == want: Director.pl().interact(); await frames(45); return
		await get_tree().physics_frame
	print("   не взаимодействует: ", want, " рядом ", Director.pl().near, " поз ", Director.pl().global_position, " цель ", want.global_position)
func go_loc(to: String) -> bool:
	var guard := 0
	while Director.loc() and Director.loc().id != to and guard < 8:
		guard += 1; var nx := Director.route(Director.loc().id, to); var po := Director.loc().portal_to(nx); if po == null: ok(false, "нет перехода %s→%s" % [Director.loc().id, nx]); return false
		var from := Director.loc().id; if not await walk(po.global_position, 1.9): ok(false, "не дошёл до перехода %s→%s, стоит %s" % [from, nx, Director.pl().global_position]); Director.pl().global_position = Director.loc().ground(po.global_position) + Vector3(0, 0.1, 0); await frames(10)
		await use_near(po); await settle(); if Director.loc().id == from: ok(false, "переход %s→%s не сработал" % [from, nx]); await Director.travel(nx, from)
		await settle()
	return Director.loc() != null and Director.loc().id == to
func t_play() -> void:
	seed(7); plan = PLANS[A[1]]; god = not A.has("real"); Director.dlg().auto = true; Director.auto_choice = pick; Director.new_game(); await frames(5); await settle(); var last := -1; var same := 0
	if A[1] == "dawn" or A.has("pages"): for i in 5: Game.give("page")
	if A[1] == "dawn": Game.give("herb", 3)
	if A.size() > 2 and StoryData.stage_index(A[2]) > 0: Game.stage = StoryData.stage_index(A[2]); Game.flags["light"] = true; Game.give("dagger"); Game.level = 6; Director.travel(Game.cur().loc, "start"); await frames(5); await settle()
	while Game.in_game and Game.cur().id != "end":
		var c := Game.cur(); if Game.stage == last: same += 1
		else: same = 0; print("· %s [%s] хп %d мин %d%% смертей %d, время %d с" % [c.id, c.text, Game.hp, min_hp * 100, deaths, Game.play_time]); min_hp = 1.0
		last = Game.stage; if same > 8: ok(false, "застрял на этапе " + c.id); return
		if c.kind == "collect":
			for q: Dictionary in c.points:
				if Game.flags.has("pt_" + q.scene): continue
				await go_loc(q.loc); await settle()
				for n in get_tree().get_nodes_in_group("interact"): if n is Interactable and n.story and n.target == q.scene: await approach(n); await settle(); break
			continue
		if not await go_loc(c.loc): continue
		await settle(); if Game.stage != last: continue
		match str(c.kind):
			"talk": var n := Director.loc().npc(c.who); if n: await approach(n)
			"use": for n in get_tree().get_nodes_in_group("interact"): if n is Interactable and n.story: await approach(n); break
			"reach": var m := Director.loc().marker(c.at); if not await walk(m.global_position, 1.0): ok(false, "не дошёл до %s (%s), стоит %s" % [c.at, c.loc, Director.pl().global_position]); Director.pl().global_position = m.global_position
			"mirrors": await mirrors()
		await frames(4); await settle()
	var t := 0.0; while Game.in_game and t < 200.0: await get_tree().process_frame; t += 1.0 / 60.0
	ok(Game.endings.has(A[1]), "концовка «%s» получена; смертей %d; отношения %s" % [A[1], deaths, str(Game.rel)])
func approach(n: Node3D) -> void:
	if not await walk(n.global_position, 1.3): ok(false, "не дошёл до %s в %s, стоит %s" % [n.name, Director.loc().id, Director.pl().global_position]); Director.pl().global_position = Director.loc().ground(n.global_position + Vector3(0.8, 0, 0.8)); await frames(5)
	await use_near(n)
func mirrors() -> void:
	for id: String in MirrorPuzzle.ORDER:
		var z := Director._puzzle; var n: Node3D = z.mir[id]; var k := 0
		while not z.aligned(id) and k < 9: k += 1; await approach(n); await settle()
		ok(z.aligned(id), "зеркало %s за %d поворотов" % [id, k])
## stuck loc x y z tx tz — почему застрял: путь навигации и столкновения
func t_stuck() -> void:
	Game.reset(); await goto_(A[1], "day"); var p := Director.pl(); Director.hud().set_play(true); p.locked = false; await frames(3); p.global_position = Vector3(float(A[2]), float(A[3]), float(A[4])); var to := Director.loc().ground(Vector3(float(A[5]), 0, float(A[6])))
	for i in 240:
		steer(to); await get_tree().physics_frame
		if i % 60 == 59:
			print(p.global_position, " стик ", Director.hud().pad.stick, " след ", p.nav.get_next_path_position(), " конец ", p.nav.get_final_position(), " стена ", p.is_on_wall(), " пол ", p.is_on_floor())
			for k in p.get_slide_collision_count(): var c := p.get_slide_collision(k); print("   ", (c.get_collider() as Node).name, " ", c.get_normal())
## scene id loc env dir [every] [маркер] — кадры каждой реплики сцены
var _shots := 0
func t_scene() -> void:
	seed(3); Game.reset(); Game.in_game = true; Game.stage = maxi(0, StoryData.stage_index(A[1])); if A[1].begins_with("amb"): Game.stage = StoryData.stage_index("end")
	Game.flags = {light = true, lantern = true}; Game.give("dagger"); plan = PLANS[A[6]] if A.size() > 6 else PLANS.dawn; Director.env_over = A[3]; await Director.travel(A[2], A[5] if A.size() > 5 else "start", true); Director.auto_choice = pick; Director.traveling = false; Director._reveal = true
	var d := Director.dlg(); god = true; Director.run(A[1]); var last := ""; var cards := 0
	while Director.busy or Director.traveling:
		await get_tree().process_frame; cards += 1
		if cards > 9000: break
		if Director._fight_on: continue
		if d._root.visible and d._box.visible and d._text.text != last and d._text.visible_characters > 4 or (d._text.visible_characters == -1 and d._text.text != last):
			last = d._text.text; d._text.visible_characters = -1; for i in 20: await get_tree().process_frame
			d._text.visible_characters = -1; await snap("%s/%s_%02d.png" % [A[4], A[1], _shots]); _shots += 1; d._tap = true
		elif d._next.visible: d._tap = true
	print("кадров ", _shots)

# ------------------------------------------------ настоящие касания: touch <каталог>
func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = get_viewport().get_screen_transform() * p; Input.parse_input_event(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = get_viewport().get_screen_transform() * p; e.relative = rel; Input.parse_input_event(e)
func tap_at(p: Vector2) -> void: finger(0, p, true); await frames(3); finger(0, p, false); await frames(3)
func find_btn(t: String) -> Button:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and t in b.text: return b
	return null
func press(t: String, last := false) -> bool:
	var b := find_btn(t); if last: for x: Button in get_tree().root.find_children("*", "Button", true, false): if x.is_visible_in_tree() and not x.disabled and t in x.text: b = x
	if b == null: ok(false, "нет кнопки «%s»" % t); return false
	var r := b.get_global_rect(); var s := get_viewport().get_visible_rect(); if not s.encloses(r.grow(-2)): ok(false, "кнопка «%s» выходит за экран %s" % [t, r])
	await tap_at(r.get_center()); return true
func t_touch() -> void:
	var S := A[1] if A.size() > 1 else ""; var pic := func(n: String) -> void: if S != "": await frames(20); await snap("%s/%s.png" % [S, n])
	for f in DirAccess.get_files_at("user://"): if f.begins_with("save_"): DirAccess.remove_absolute("user://" + f)
	await Director.to_menu(); while Director.traveling or Director.loc() == null: await get_tree().process_frame
	await frames(90); var M: GameMenu = Director.main.menu; M.open_main(); await frames(5); await pic.call("01_menu")
	await press("Настройки"); await pic.call("02_settings"); for q in [["Низкая", 0], ["Высокая", 2], ["Средняя", 1]]: await press(q[0]); ok(Settings.quality == q[1], "графика «%s» включилась" % q[0])
	await press("Концовки"); ok(M.tab == "endings", "страница концовок"); await pic.call("03_endings"); await press("Об игре"); ok(M.tab == "about", "страница об игре"); await pic.call("04_about"); await press("Новая игра"); await frames(30); ok(Game.in_game, "новая игра началась касанием")
	var g := 0; var ch := false; var d := Director.dlg()
	while (Director.busy or Director.traveling or Game.stage == 0) and g < 6000:
		g += 1; await get_tree().process_frame
		if d._list.get_child_count() > 0 and d._pick < 0:
			await frames(40); if not ch: await pic.call("05_choice"); ch = true
			var b: Button = d._list.get_child(0); await tap_at(b.get_global_rect().get_center())
		elif d._skip.is_visible_in_tree() and g % 30 == 0: await tap_at(d._skip.get_global_rect().get_center())
		elif g % 45 == 0: await tap_at(Vector2(800, 360))
	ok(ch, "выбор ответа касанием"); ok(not Director.busy, "вступление пройдено касаниями"); await frames(60)
	var p := Director.pl(); var P := Director.hud().pad; var p0 := p.global_position; var y0: float = Director.rig().yaw; var j := P._home; var z := get_viewport().get_visible_rect().size
	finger(0, j, true); await frames(2); drag(0, j + Vector2(0, -80), Vector2(0, -80)); finger(1, Vector2(z.x * .62, z.y * .4), true); await frames(20)
	for i in 20: drag(1, Vector2(z.x * .62 + i * 8, z.y * .4), Vector2(8, 0)); await frames(2)
	await pic.call("06_play"); await frames(60); finger(1, Vector2(z.x * .62 + 160, z.y * .4), false); finger(0, j, false); await frames(5)
	ok(p.global_position.distance_to(p0) > 1.5, "джойстик двигает героиню: %.1f м" % p.global_position.distance_to(p0)); ok(absf(Director.rig().yaw - y0) > 0.15, "второй палец крутит камеру: %.2f рад" % absf(Director.rig().yaw - y0)); ok(P.stick == Vector2.ZERO, "джойстик отпущен")
	Game.give("letter"); Game.give("tea", 2); Game.give("herb"); Game.points = 2; Game.quest_start("clock")
	await tap_at(P.btn.map.pos); ok(M.tab == "map" and get_tree().paused, "кнопка карты"); await pic.call("07_map"); await press("Продолжить"); ok(not get_tree().paused, "возврат из паузы")
	await tap_at(P.btn.bag.pos); ok(M.tab == "bag", "кнопка сумки"); await pic.call("08_bag"); await press("Задания"); await pic.call("09_quests"); await press("Навыки"); await pic.call("10_skills"); await press("Герои"); await pic.call("11_people")
	Game.rel.ilmar = 17; Game.flags.proba = true; await press("Сохранить"); ok(M.tab == "save", "вкладка сохранения"); await press("Ячейка 2"); await pic.call("12_save"); ok(not Game.peek(2).is_empty(), "сохранение в ячейку 2")
	var st := Game.stage; var inv: Dictionary = Game.inv.duplicate(); var pos := p.global_position
	await press(GameMenu.TABS[-1][1], true); await press("Да"); await frames(60); while Director.traveling: await get_tree().process_frame
	await frames(60); ok(M.mode == "main" and not Game.in_game, "выход в главное меню"); await press("Загрузить"); await pic.call("13_load"); await press("Ячейка 2"); await frames(60); while Director.traveling or Director.busy: await get_tree().process_frame
	ok(Game.stage == st and int(Game.rel.ilmar) == 17 and Game.flags.get("proba", false) == true, "загрузка вернула этап, отношения и флаги"); ok(str(Game.inv) == str(inv) or Game.inv.size() == inv.size(), "инвентарь восстановлен"); ok(Director.pl().global_position.distance_to(pos) < 40, "место восстановлено")
	Game.flags.dagger = true; Game.flags.light = true; Game.give("dagger"); Game.hp = 60; Director.env_over = ""; await Director.travel("forest", "start"); while Director.traveling or Director.busy: await get_tree().process_frame
	p = Director.pl(); var e: Enemy = Director.loc().spawn_enemy("shade", p.global_position + Vector3(0, 0, -2.2), true); P = Director.hud().pad; await frames(40); ok(P.btn.attack.show, "кнопка атаки видна в бою"); var h0 := e.hp; Game.hp = 60
	for i in 8:
		await tap_at(P.btn.attack.pos); if is_instance_valid(e): printerr("   удар: анимация ", p.visual.current(), " до врага ", snappedf(e.global_position.distance_to(p.global_position), .1), " hp ", e.hp, " занята ", p.busy, " locked ", p.locked, " стамина ", p.stamina, " пульт ", P.on, " ", P.btn.attack.pos, " пауза ", get_tree().paused, " busy ", Director.busy)
		await frames(24); if i == 1: await pic.call("14_fight")
	ok(not is_instance_valid(e) or e.hp < h0, "удар касанием наносит урон"); await tap_at(P.btn.dodge.pos); await frames(40); var h1 := Game.hp; if P.btn.heal.show: await tap_at(P.btn.heal.pos); await frames(10); ok(Game.hp > h1, "кнопка лечения")
	await tap_at(P.btn.pause.pos); ok(get_tree().paused, "кнопка паузы")
	DirAccess.remove_absolute("user://save_1.json"); var ff := FileAccess.open("user://save_1.json", FileAccess.WRITE); ff.store_string("{битый файл"); ff.close(); ok(Game.peek(1).is_empty() and not Game.load_slot(1), "повреждённое сохранение не роняет игру")
## tour <сид> [сколько] — стресс: случайные переходы и этапы подряд
func t_tour() -> void:
	seed(int(A[1])); Game.reset(); Game.in_game = true; Director.auto_choice = pick; plan = PLANS.dawn; Director.dlg().auto = true; var L := ["town", "forest", "camp", "manor", "home", "school", "cafe", "workshop", "manor_hall", "sanctum"]; var m0 := 0.0
	for i in int(A[2]) if A.size() > 2 else 60:
		Game.stage = StoryData.stage_index("end") if i % 3 else randi() % StoryData.STAGES.size(); Director.env_over = ["", "night", "snow_day", "dusk_rain"].pick_random(); var to: String = L.pick_random(); printerr(i, " ", to)
		if Director.busy: Director._stop(); Game.in_game = true
		await Director.travel(to, "start"); await frames(randi() % 40)
		if i == 10: m0 = OS.get_static_memory_usage() / 1e6
	print("память после 10 переходов %.0f МБ, в конце %.0f МБ, узлов %d, сирот %d" % [m0, OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
## reach — доступен ли каждый предмет, переход и персонаж от точки входа
func t_reach() -> void:
	var cnt := {}
	for L: String in ["town", "forest", "camp", "manor", "home", "school", "cafe", "workshop", "manor_hall", "sanctum"]:
		Game.reset(); await goto_(L, "day"); await get_tree().create_timer(1.0).timeout; var s := Director.loc().ground(Director.loc().marker("start").global_position); var bad := []
		for n in get_tree().get_nodes_in_group("interact"):
			if n is Interactable and n.kind == "item": cnt[n.target] = int(cnt.get(n.target, 0)) + 1
			var q := Director.loc().ground(n.global_position); if not path_ok(s, q) and not path_ok(s, n.global_position): bad.append("%s %s" % [n.name, n.global_position])
		var at := {}
		for c: Dictionary in StoryData.CAST: if c.loc == L: at[c.at] = 1
		for c: Dictionary in StoryData.STAGES: if c.loc == L and str(c.get("at", "")) != "": at[c.at] = 1
		for m: String in at: if not path_ok(s, Director.loc().ground(Director.loc().marker(m).global_position)): bad.append("метка " + m)
		ok(bad.is_empty(), "%s: всё достижимо %s" % [L, bad])
	print("предметы: ", cnt)
## scenes <вариант ответа> <из> <всего> — выполнить все сцены, выбирая ответ с этим номером
func t_scenes() -> void:
	var where := {}; for c: Dictionary in StoryData.STAGES: if c.has("scene"): where[c.scene] = [c.loc, c.id]
	for c: Dictionary in StoryData.STAGES: if c.has("points"): for q: Dictionary in c.points: where[q.scene] = [q.loc, c.id, q.at]
	for c: Dictionary in StoryData.CAST: if c.scene != "" and not where.has(c.scene): where[c.scene] = [c.loc, c.from]
	var opt := int(A[1]); Director.dlg().auto = true; Director.auto_choice = func(_s: String, _l: int, li: Array) -> int: return mini(opt, li.size() - 1)
	var i := -1
	for sc: String in where:
		i += 1; if i % int(A[3]) != int(A[2]) or sc in ["", "c5_final"] or (A.size() > 4 and sc != A[4]): continue
		Game.reset(); Game.in_game = true; Game.stage = StoryData.stage_index("end"); Game.flags = {light = true, lantern = true}; Game.level = 8; Game.give("dagger"); Game.give("herb", 3); Game.give("coffee"); Game.quest_start("coffee"); Game.quest_start("herbs"); Game.quest_start("clock")
		await Director.travel(where[sc][0], "start", true); Director.traveling = false; if where[sc].size() > 2 and where[sc][2]: Director.pl().global_position = Director.loc().ground(Director.loc().marker(where[sc][2]).global_position)
		Director.run(sc); var t := 0.0
		while Director.busy and t < 150.0: await get_tree().physics_frame; t += 1.0 / 60.0
		if Director.busy: for e: Enemy in Director.loc().enemies(): print("   враг ", e.kind, " ", e.global_position, " сост ", e.st, " хп ", e.hp, " героиня ", Director.pl().global_position, " путь ", path_ok(Director.pl().global_position, e.global_position), " конец ", Director.pl().nav.get_final_position(), " стик ", Director.hud().pad.stick, " locked ", Director.pl().locked, " мёртва ", Director.pl().dead, " бой ", Director._fight_on, " свет ", Director.pl().light_cd, " стамина ", Director.pl().stamina, " busy ", Director.pl().busy, " жетоны ", Enemy.attackers, " cd ", e.cd, " виден ", Director.loc().nearest_enemy(Director.pl().global_position, 15.0))
		ok(not Director.busy, "сцена %s, ответ %d (%.0f с)" % [sc, opt, t]); if Director.busy: Director._stop()
## grid loc x0 x1 z0 z1 — карта проходимости: # — достижимо от входа
func t_grid() -> void:
	Game.reset(); await goto_(A[1], "day"); await get_tree().create_timer(1.0).timeout; var s := Director.loc().ground(Director.loc().marker("start").global_position)
	for z in range(int(A[4]), int(A[5]) + 1, 1):
		var l := ""; for x in range(int(A[2]), int(A[3]) + 1): var q := Director.loc().ground(Vector3(x, 3, z)); var pth := NavigationServer3D.map_get_path(Director.loc().get_world_3d().navigation_map, s, q, true); var e := pth[-1] if pth.size() else Vector3.ZERO; l += "#" if Vector2(e.x - q.x, e.z - q.z).length() < 0.5 else "."
		print("z %d %s" % [z, l])
