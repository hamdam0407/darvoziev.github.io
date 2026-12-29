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
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; process_physics_priority = -10; R = RiftRun.instance; Settings.quality = 2; Settings.apply(); wipe(A[1] != "camp"); await call("t_" + A[1]); printerr("ИТОГ: ошибок %d" % fails); get_tree().quit(1 if fails else 0)
func wipe(yes := true) -> void:
	if not yes: return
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
			var mk := "x%d" % e.get_instance_id(); set_meta(mk, 1); get_tree().create_timer(0.5).timeout.connect(func() -> void: remove_meta(mk))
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
	rich(l); done_all(); arm(id, l); Profile.hero = id; for q: String in RiftData.BOSS: Profile.seen["b_" + q] = 1
	if A.size() > 6: shots = A[6]; every = int(A[7]) if A.size() > 7 else 90
	var r := await play(m, tr); ok(not r.is_empty() and not r.has("lost"), "%s %s ур.%d: %s время %.0f, урон %s/%d, серия %s, смертей %d" % [m, id, l, r.get("rank", "НЕТ"), R.time, r.get("taken", -1), R.h().mhp if R.h() else 0, r.get("combo", 0), R.deaths])
	if shots != "": await frames(10); await snap(shots + "/result.png")
func t_hub() -> void:
	rich(14); done_all(13); arm("bran", 14); var d := A[2]; if A.size() > 4: Profile.hero = A[4]
	await R.enter_hub(); await T.frames(40); for p: String in (A[3].split(",") if A.size() > 3 else PackedStringArray(["home", "map", "heroes", "gear", "skills", "quests", "shop", "book", "settings"])):
		RiftMenu.instance.open(p); if p == "gear": RiftMenu.instance.pick = Profile.items.keys()[5]; RiftMenu.instance.open(p)
		await T.frames(30); await snap("%s/ui_%s.png" % [d, p])
## Виды мира глазами игрока: view <папка> <мир> [качество] [погода]
func t_view() -> void:
	RenderingServer.render_loop_enabled = false; Settings.auto = false; Settings.show_fps = false; Settings.quality = int(A[4]) if A.size() > 4 else 1; Settings.apply(); rich(14); done_all(); arm("bran", 14); Profile.pet = "none"; var w := A[3]; R.fast = true; R.stop(); R._reset_run(); R.mission = "city_1"; R.world = RiftData.world(w); await R.load_world(w, A[5] if A.size() > 5 else R.world.env[0], "start"); if w != "hub": R._decor()
	RiftMenu.instance.close(); RiftHud.instance.set_play(true); RiftHud.instance.root.visible = false; T.get_parent().hud.fade(0, 0); var h := R.h(); h.auto = true; var cam := R.main.rig; var ims: Array = []; var K: Array = [["start", "a"], ["a", "b"], ["b", "c"], ["c", "boss"]]; cam.begin(); var ms := 0.0
	for q: Array in K:
		if not Location.current.has_marker(q[0]): continue
		var p: Vector3 = Location.current.marker(q[0]).global_position; var t: Vector3 = Location.current.marker(q[1]).global_position if Location.current.has_marker(q[1]) else Vector3.ZERO; var d := t - p; d.y = 0; if d.length() < 1.0: d = Vector3.BACK
		d = d.normalized(); h.global_position = p; h.face_now(p + d * 5.0); cam.shot(p - d * 4.2 + Vector3(0.7, 2.1, 0), p + d * 6.0 + Vector3.UP * 1.3, 60.0); await T.frames(50); RenderingServer.render_loop_enabled = true; await T.frames(4); ims.append(get_viewport().get_texture().get_image()); RenderingServer.render_loop_enabled = false   # лишние кадры не рисуем: снимки идут с --fixed-fps
	var sz: Vector2i = ims[0].get_size(); var o := Image.create(sz.x * 2, sz.y * ceili(ims.size() / 2.0), false, ims[0].get_format()); for i in ims.size(): o.blit_rect(ims[i], Rect2i(Vector2i.ZERO, sz), Vector2i(i % 2, i / 2) * sz)
	o.save_png("%s/view_%s.png" % [A[2], w]); ok(true, "виды %s" % w)
## Крупно: оружие и щит в разных позах с четырёх сторон: look <герой> <папка> [уровень]
func t_look() -> void:
	RenderingServer.render_loop_enabled = true; Settings.auto = false; Settings.show_fps = false; Settings.apply(); var l := int(A[4]) if A.size() > 4 else 20; rich(l); done_all(); var id := A[2]; if not RiftData.FOES.has(id): arm(id, l); Profile.hero = id
	R.fast = true; Profile.pet = "none"; R.stop(); R._reset_run(); R.world = RiftData.world("temple"); await R.load_world("temple", R.world.env[0], "boss"); RiftMenu.instance.close(); RiftHud.instance.set_play(true); RiftHud.instance.root.visible = false; T.get_parent().hud.fade(0, 0)
	var h: Actor = R.h(); if RiftData.FOES.has(id): h.visible = false; h = R.group([id], h.global_position)[0]; h.set_process(false)
	if h == R.h(): h.auto = true
	var c := h.global_position; var cam := R.main.rig; cam.begin(); var ims: Array = []
	for a: String in ["idle", "walk", "run", "block", "attack1", "attack2", "smash", "hit"]:
		if not h.visual.anim.has_animation(a): printerr("нет ", a); continue
		h.set_physics_process(false); h.global_position = c; h.face_now(c + Vector3(0, 0, 3))
		for k in 4:
			h.visual.play(a, 0.0, 1.0, true); h.visual.anim.seek(h.visual.length(a) * (0.45 if a not in ["idle", "block"] else 0.8), true); h.visual.anim.speed_scale = 0.0
			var d := Vector3(0, 0, 2.5).rotated(Vector3.UP, [0.5, 1.6, 3.4, -1.3][k]); cam.shot(c + d + Vector3(0, 1.4, 0), c + Vector3(0, 1.05, 0), 46.0); await T.frames(4); var im := get_viewport().get_texture().get_image(); ims.append(im.get_region(Rect2i(im.get_width() / 2 - im.get_height() / 2, 0, im.get_height(), im.get_height())))
	var w: int = ims[0].get_width(); var o := Image.create(w * 8, w * ceili(ims.size() / 8.0), false, ims[0].get_format())
	for i in ims.size(): o.blit_rect(ims[i], Rect2i(0, 0, w, w), Vector2i(i % 8, i / 8) * w)
	o.save_png("%s/look_%s.png" % [A[3], id]); ok(true, "снято %d" % ims.size())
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
## Экономика, развитие, ежедневное: проверяется каждая операция профиля
func t_econ() -> void:
	seed(1); var P := Profile; ok(P.gold == 200 and P.cry == 20 and P.heroes.keys() == ["bran"], "новый профиль: 200 золота, 20 кристаллов, Бран")
	ok(not P.pay(201) and P.gold == 200, "нельзя уйти в минус"); ok(P.pay(50, 5) and P.gold == 150 and P.cry == 15, "покупка списывает точную сумму"); P.gold = 100000; P.cry = 5000
	var u0: String = P.heroes.bran.gear.weapon; var a := P.hero_stats("bran"); var g := P.gold; var c := P.item_cost(u0); ok(P.item_up(u0) and P.gold == g - c and P.hero_stats("bran").atk > a.atk, "улучшение оружия усиливает атаку")
	while P.item_up(u0): pass
	ok(P.items[u0].l == P.item_max(u0) and not P.item_up(u0), "предел улучшения %d" % P.items[u0].l); ok(not P.item_sell(u0), "надетое не продаётся")
	var b := P.add_item("edge", 1); g = P.gold; c = P.item_price(b); ok(P.item_sell(b) and P.gold == g + c and not P.items.has(b), "продажа"); ok(not P.equip("bran", "armor", P.add_item("edge", 2)), "оружие не надевается вместо брони")
	var m: Array = []; for i in 3: m.append(P.add_item("tear", 2))
	var n := P.items.size(); ok(P.merge(m[0]) and P.items.size() == n - 2 and P.items.values()[-1].r == 3, "слияние трёх в более редкий"); ok(not P.merge(P.items.keys()[-1]), "слияние одного отклонено")
	for i in 5: P.add_xp("bran", 3000)
	ok(P.heroes.bran.lvl > 5 and P.heroes.bran.pts == P.heroes.bran.lvl - 1, "опыт: уровень %d, очков %d" % [P.heroes.bran.lvl, P.heroes.bran.pts]); a = P.hero_stats("bran")
	ok(not P.tree_up("bran", "crush", 3) or P.tree("bran", "might") > 0, "закрытый узел не качается"); for B: Array in RiftData.TREE: for q: Array in B[2]: var z := P.tree_up("bran", q[0], q[3]); ok(z and P.tree("bran", q[0]) == 1, "древо: " + q[1])
	ok(P.hero_stats("bran").hp > a.hp, "«Живучесть» увеличила здоровье"); var pts: int = P.heroes.bran.pts; ok(P.tree_reset("bran") and P.heroes.bran.pts == pts + 12 and P.heroes.bran.tree.is_empty(), "сброс древа вернул очки"); ok(P.skill_up("bran", 0) and P.heroes.bran.sk[0] == 2, "улучшение способности"); P.heroes.bran.lvl = 1; ok(not P.skill_up("bran", 0), "способность требует уровень"); P.heroes.bran.lvl = 60; P.heroes.bran.lvl = 49; P.add_xp("bran", 999999); ok(P.heroes.bran.lvl == 50, "потолок уровня 50")
	for id: String in RiftData.ORDER:
		if id == "bran": continue
		var uu: Dictionary = RiftData.HEROES[id].unlock; P.gold = 0; P.cry = 0; ok(not P.unlock(id) or P.can_free(id), "без условий закрыт: " + id)
		if P.heroes.has(id): continue
		if uu.has("gold") or uu.has("cry"): P.gold = uu.get("gold", 0); P.cry = uu.get("cry", 0); ok(P.unlock(id) and P.gold + P.cry == 0, "куплен %s: %s" % [id, P.unlock_text(id)]); P.heroes.erase(id)
		if uu.has("quest"): P.miss[uu.quest] = {rank = "A", tier = 0, n = 1}
		if uu.has("ach"): P.stats[RiftData.ACH[uu.ach][2]] = 999
		if uu.has("quest") or uu.has("ach"): ok(P.unlock(id), "открыт бесплатно: " + id)
		else: P.gold = 99999; P.cry = 999; P.unlock(id)
	P.gold = 50000; P.cry = 5000; for k in 3: var it := P.buy_chest(k); ok(it != "" and P.items.has(it) and (k < 2 or P.items[it].r >= 2), "сундук %d: редкость %d" % [k, P.items[it].r])
	ok(P.buy_chest(0) == "", "бесплатный сундук раз в день"); for i in 4: ok(P.buy_offer(i) != "" and P.buy_offer(i) == "", "товар дня %d" % i)
	for id: String in RiftData.PETS: ok(P.pets.has(id) or P.pet_buy(id), "питомец " + RiftData.PETS[id][0])
	P.test_day = 100; P.streak = {}; P.roll_day(); var got: Array = []
	for d in 9:
		P.test_day = 100 + d; P.roll_day(); g = P.gold + P.cry * 1000; ok(P.streak_ready() and P.streak_claim() and P.gold + P.cry * 1000 > g and not P.streak_claim(), "подарок, день %d (серия %d)" % [d + 1, P.streak.n]); got.append(P.streak.n)
	P.test_day = 120; ok(P.streak_index() == 0, "пропуск дней сбрасывает серию"); P.roll_day(); ok(not P.daily.free and P.daily.tasks.size() == 3, "новые сутки: новые задания и сундук")
	for i in 3: var t: Dictionary = P.daily.tasks[i]; var q: Array = RiftData.DAILY[t.id]; ok(not P.daily_claim(i), "невыполненное не выдаётся: " + q[0]); P.stat(q[1], q[2]); g = P.gold; ok(P.daily_claim(i) and P.gold == g + q[3] and not P.daily_claim(i), "задание дня: " + q[0])
	ok(P.daily.bonus, "бонус за три задания"); for x: String in RiftData.ACH: P.stats[RiftData.ACH[x][2]] = maxi(P.st(RiftData.ACH[x][2]), RiftData.ACH[x][3]); c = P.cry; ok(P.ach_claim(x) and P.cry == c + RiftData.ACH[x][4] and not P.ach_claim(x), "достижение: " + RiftData.ACH[x][0])
	P.test_day = -1; var cnt := [0, 0, 0, 0, 0]; for i in 4000: cnt[P.items[P.roll_item(0.4)].r] += 1
	print("золотой сундук, доли редкостей: ", cnt.map(func(x: int) -> float: return snappedf(x / 40.0, 0.1))); ok(absf((4000 - cnt[0]) / 40.0 - 50.0) < 3.0, "шанс редкой вещи совпадает с надписью")
func t_save() -> void:
	seed(2); rich(17); done_all(9); arm("yara", 17); Profile.hero = "yara"; Profile.lore["city1"] = 1; Profile.pets["pet_cub"] = 1; Profile.pet = "pet_cub"; Profile.trials = {surv = 7}; Profile.stat("kills", 321); var f := func() -> String: return JSON.stringify(dump(), "", true)
	var a: String = f.call(); ok(Profile.save(), "запись"); Profile.fresh(); ok(f.call() != a, "профиль сброшен в памяти"); Profile.load_all(); ok(f.call() == a, "после загрузки всё совпадает до символа"); ok(typeof(Profile.heroes.yara.lvl) == TYPE_INT, "целые числа остались целыми"); Profile.gold += 5; Profile.save()
	var x := FileAccess.open(Profile.PATH, FileAccess.WRITE); x.store_string("{\"gold\": 1, оборв"); x.close(); Profile.load_all(); ok(f.call() == a, "повреждённый файл: поднялась резервная копия"); Profile.save(); Profile.load_all(); ok(f.call() == a, "и снова сохраняется")
	for e: String in ["", ".bak"]: var y := FileAccess.open(Profile.PATH + e, FileAccess.WRITE); y.store_string("мусор"); y.close()
	Profile.load_all(); ok(Profile.gold == 200 and Profile.heroes.size() == 1, "оба файла испорчены: новый профиль без сбоя"); ok(FileAccess.file_exists("user://rift.json"), "файл на месте")
func buttons(n: Node, o: Array = []) -> Array:
	if n is BaseButton and n.is_visible_in_tree() and not n.is_queued_for_deletion(): o.append(n)
	for c in n.get_children(): buttons(c, o)
	return o
func dump() -> Dictionary:
	var d := {}; for k: String in Profile._fields(): d[k] = Profile.get(k)
	return d
func sig() -> String: var M := RiftMenu.instance; return JSON.stringify([dump(), M.mode, M.page, M.sel, M.slot, M.pick, M.wsel, M.tsel, M.sub, M.visible, R.in_run, R.mission, R.trial, R.gen, M.root.get_child_count(), Settings.quality, inst_to_dict(Settings)], "", true)
## Нажать каждую кнопку на каждом экране Перекрёстка и убедиться, что она что-то делает
func t_ui() -> void:
	seed(4); rich(14); for i in 3: Profile.add_item("tear", 0)
	done_all(int(A[3]) if A.size() > 3 else 13); Profile.gold = 90000; R.fast = true; var notes := [0]; Profile.note.connect(func(_a: String, _b: String, _c: Color) -> void: notes[0] += 1); await R.enter_hub(); await frames(5); var M := RiftMenu.instance; var tot := 0; var dead: Array = []; var base := {}; for k: String in Profile._fields(): base[k] = Profile.get(k).duplicate(true) if Profile.get(k) is Dictionary else Profile.get(k)
	for S: Array in {home = [["home", ""]], map = [["map", ""]], heroes = [["heroes", ""], ["heroes", "sk"], ["heroes", "st"], ["heroes", "bond"]], gear = [["gear", ""]], skills = [["skills", ""]], rest = [["quests", ""], ["settings", ""], ["book", "ach"], ["book", "lore"], ["book", "best"], ["book", "stat"]], shop = [["shop", ""]]}[A[2]]:
		var i := 0; var n := 1
		while i < n:
			for k: String in base: Profile.set(k, base[k].duplicate(true) if base[k] is Dictionary else base[k])
			if not R.hub: await R.enter_hub(); await frames(3)
			M.sel = "bran"; M.pick = Profile.items.keys()[-1] if S[0] == "gear" else ""; M.slot = "a1" if S[0] == "gear" else "weapon"; M.wsel = "city"; M.tsel = 0; M.sub = S[1]; M.open(S[0]); await frames(2); var L := buttons(M.root); n = L.size(); if i >= n: break
			var b: Button = L[i]; var tx := b.text.replace("\n", " · "); i += 1; tot += 1; if b.disabled: continue
			var a := sig(); var nn: int = notes[0]; b.pressed.emit(); if b.toggle_mode: b.button_pressed = not b.button_pressed
			await frames(3); if sig() == a and notes[0] == nn: dead.append("%s/%s «%s»" % [S[0], S[1], tx])
	ok(tot > 0, "экран %s: нажато кнопок %d" % [A[2], tot]); print("без видимого действия: ", dead)
func until(c: Callable, lim: float) -> void:
	var t := 0.0
	while not c.call() and t < lim: await get_tree().process_frame; t += 1.0 / 60.0
func press(t: String) -> bool:
	for b: Button in buttons(get_tree().root): if b.text.contains(t): b.pressed.emit(); return true
	printerr("  нет кнопки: ", t, " режим ", RiftMenu.instance.mode, " есть: ", buttons(get_tree().root).map(func(b: Button) -> String: return b.text.left(14))); return false
## Пауза, смерть, подъём, перезапуск, возврат, выход в меню и обратно — на настоящих кнопках
func t_flow() -> void:
	seed(6); rich(10); done_all(8); Profile.hero = "bran"; arm("bran", 10); var M := RiftMenu.instance; R.start("king_2"); await until(func() -> bool: return RiftHud.instance.pad.visible and R.in_run and R.h() != null and not R.h().locked, 12.0); ok(R.in_run and not M.visible, "задание началось")
	R.main._back(); await frames(3); ok(get_tree().paused and M.mode == "pause", "«Назад» ставит паузу"); var t := R.time; await frames(20); ok(R.time == t, "время стоит"); press("Настройки"); await frames(2); press("Назад"); await frames(2); press("Продолжить"); await frames(3); ok(not get_tree().paused and not M.visible, "продолжение")
	R.h().hurt(99999.0, Vector3.FORWARD); await until(func() -> bool: return M.mode == "lost", 6.0); ok(M.mode == "lost", "поражение: окно"); if M.mode == "lost": press("Подняться"); await frames(5); ok(not R.h().dead and R.h().hp > 0.0 and R.deaths == 1 and not M.visible, "герой поднялся, здоровье %d" % R.h().hp)
	R.fail("Проверка"); await until(func() -> bool: return M.mode == "lost", 4.0); ok(M.mode == "lost", "провал цели: окно"); var g := R.gen; press("Начать заново"); await until(func() -> bool: return R.gen != g and R.in_run and R.h() != null and not R.h().locked and RiftHud.instance.pad.visible, 12.0); ok(R.in_run and R.deaths == 0 and R.time < 3.0, "перезапуск")
	R.main._back(); await frames(3); press("На Перекрёсток"); await until(func() -> bool: return R.hub and M.visible, 10.0); ok(M.mode == "hub", "вернулись на Перекрёсток"); press("Миры"); await frames(3); ok(M.page == "map", "карта"); R.main._back(); await frames(3); ok(M.page == "home", "«Назад» с карты"); press("Выход"); await until(func() -> bool: return R.main.menu.visible and not R.active and buttons(R.main.menu).size() > 0, 10.0); ok(R.main.menu.visible and not R.active, "главное меню"); press("Хранители"); await until(func() -> bool: return R.hub and M.visible, 10.0); ok(M.visible, "снова Перекрёсток")
## Поход с нуля: camp <с какого> <сколько> <мастерство бота> [герой]; между заданиями тратит награды как обычный игрок
func t_camp() -> void:
	seed(int(A[2]) + 7); skill = float(A[4]); Profile.load_all(); Profile.seen["intro"] = 1; if A.size() > 5 and Profile.heroes.has(A[5]): Profile.hero = A[5]
	for i in int(A[3]):
		var m := Profile.next_main(); if m == "": break
		var H: Dictionary = Profile.heroes[Profile.hero]; var l0: int = H.lvl; var r := await play(m, 0, 420.0); if r.is_empty() or r.has("lost"): r = await play(m, 0, 420.0)
		ok(not r.is_empty() and not r.has("lost"), "%s %s ур.%d (враги %d) ранг %s время %.0f урон %.0f%% смертей %d → ур.%d, золото %d, ◆%d, сила %d" % [m, Profile.hero, l0, Profile.foe_level(m), r.get("rank", "-"), R.time, float(r.get("taken", 0)) / R.h().mhp * 100.0, R.deaths, H.lvl, Profile.gold, Profile.cry, Profile.power(Profile.hero)])
		if not Profile.done(m): break
		spend(); Profile.save()
func spend() -> void:
	var id := Profile.hero; var H: Dictionary = Profile.heroes[id]
	for a: String in RiftData.ACH: Profile.ach_claim(a)
	for q: String in ["weapon", "armor", "a1", "a2"]:
		var b := ""; var v := -1.0
		for u: String in Profile.items: if RiftData.GEAR[Profile.items[u].id].s == Profile.slot_type(q) and (Profile.owner_of(u) == "" or H.gear.get(q, "") == u): var x: float = RiftData.RMUL[Profile.items[u].r] * (1.0 + 0.12 * Profile.items[u].l); if x > v: v = x; b = u
		if b != "": Profile.equip(id, q, b)
	for k: String in ["might", "vigor", "crush", "wall", "focus", "flow"]: while Profile.tree_up(id, k, 3): pass
	for n in 6:
		for i in 4: if H.sk[i] < 5 and H.lvl >= H.sk[i] * 4 and Profile.gold >= Profile.skill_cost(H.sk[i])[0] and Profile.cry >= Profile.skill_cost(H.sk[i])[1]: Profile.skill_up(id, i)
		for q: String in ["weapon", "armor"]: if H.gear.has(q) and Profile.items[H.gear[q]].l < Profile.item_max(H.gear[q]) and Profile.gold >= Profile.item_cost(H.gear[q]): Profile.item_up(H.gear[q])
## Снимки атак босса: boss <босс> <папка>
func t_boss() -> void:
	seed(8); rich(20); done_all(); var b := A[2]; var B: Dictionary = RiftData.BOSS[b]; Profile.hero = {b_city = "yara", b_king = "orvin", b_root = "kai", b_zero = "vera", b_ice = "bran", b_lava = "ilmar", b_sun = "astra", b_city2 = "eon", nulla = "eon"}[b]; arm(Profile.hero, 20); R.fast = true; Loot.bag = {coin = 0, gem = 0}; R.stop(); R._reset_run(); R.mission = "city_3"; R.world = RiftData.world("hub")
	for w: Dictionary in RiftData.WORLDS: if w.boss == b or (b == "b_city2" and w.id == "station"): R.world = w
	await R.load_world(R.world.id, R.world.env[-1], "boss" if R.world.id != "hub" else "start"); RiftMenu.instance.close(); RiftHud.instance.set_play(true); T.get_parent().hud.fade(0, 0); var h := R.h(); h.S.def = 9999.0; h.mhp = 1e6; h.hp = 1e6
	var e := R.spawn(b, h.global_position + Vector3(0, 0, 4.5), 20, 0, false); R.boss = e; RiftHud.instance.boss = e; e.max_hp = 1e6; e.hp = 1e6; e._wake(); await T.frames(20); var n := 0; var acts: Array = []; for f: Array in B.ph: for a: String in f: if a not in acts: acts.append(a)
	for a: String in acts:
		e.phase = n / 3; for i in 200: if e.st in [Enemy.S.WIND, Enemy.S.RECOVER]: await T.frames(1)
		if e.global_position.distance_to(h.global_position) > 6.0: e.global_position = R.snap(h.global_position + Vector3(0, 0, 4.0))
		R.main.rig.yaw = atan2(h.global_position.x - e.global_position.x, h.global_position.z - e.global_position.z) + 0.5; h.auto = true; e._start(a); await T.frames(int(maxf(e._w, 0.2) * 60.0) - 6); await snap("%s/%s_%02d_%s.png" % [A[3], b, n, a]); await T.frames(12); await snap("%s/%s_%02d_%s2.png" % [A[3], b, n, a]); n += 1; e.cd = 99.0; await T.frames(20)
## Снимки сцен: scenes <папка> <сцена,сцена...> [мир]
func t_scenes() -> void:
	rich(8); done_all(99); Profile.pet = "none"; var D := R.main.dlg
	for id: String in A[3].split(","):
		Profile.hero = "bran"; R.stop(); R._reset_run(); R.fast = true; R.world = RiftData.world(A[4] if A.size() > 4 else ("city" if id == "r_intro" else id.get_slice("_", 0))); await R.load_world(R.world.id, R.world.env[0], "start"); R.fast = false; RiftMenu.instance.close(); T.get_parent().hud.fade(0, 0); await T.frames(5)
		R.scene(id); var n := 0
		while D._root.visible and n < 14:
			var l := D._text.text; await T.frames(28); await snap("%s/%s_%02d.png" % [A[2], id, n]); n += 1; D._tap = true; await T.frames(3); D._tap = true; var k := 0
			while D._root.visible and D._text.text == l and k < 60: k += 1; await T.frames(1)
		ok(n > 0, "сцена %s: реплик %d" % [id, n]); D.close(); await T.frames(4)
## Нагрузка в мирах: бой с шестью врагами, взгляд по кругу
## Из чего складываются отрисовки: parts <мир>
func t_parts() -> void:
	rich(20); done_all(); RenderingServer.render_loop_enabled = true; Settings.quality = 1; Settings.apply(); var w := A[2]; R.fast = true; R.stop(); R._reset_run(); R.mission = "city_1"; R.world = RiftData.world(w); await R.load_world(w, R.world.env[0], "boss"); R._decor(); RiftMenu.instance.close(); RiftHud.instance.set_play(true); T.get_parent().hud.fade(0, 0)
	var ids: Array = R.world.foes; R.group([ids[0], ids[1], ids[2], ids[0], ids[1], ids[2]], R.h().global_position + Vector3(0, 0, 4)); await T.frames(5); get_tree().paused = true; var l := Location.current
	var cnt := func() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var best := 0; var by := 0.0
	for i in 8: R.main.rig.global_rotation.y = i * TAU / 8; await T.frames(3); if cnt.call() > best: best = cnt.call(); by = i * TAU / 8
	R.main.rig.global_rotation.y = by; await T.frames(3); var last: int = cnt.call(); printerr("[OK] всего ", last)
	if l.has_node("Mirror"): l.get_node("Mirror").render_target_update_mode = SubViewport.UPDATE_DISABLED; await T.frames(3); printerr("[OK]   отражение: ", last - cnt.call()); last = cnt.call()
	var G := {"тени солнца": [l.weather.sun], "бьющееся": get_tree().get_nodes_in_group("breakable"), "сундуки и порталы": l.get_children().filter(func(n: Node) -> bool: return n is RiftUse), "враги": l.enemies(), "герой": [R.h()], "показатели боя": [RiftHud.instance, T.get_parent().hud], "склеенное": [l.get_node("Batched")], "растительность": l.find_children("*", "MultiMeshInstance3D", true, false), "лампы": l.find_children("*", "OmniLight3D", true, false)}
	for k: String in G:
		for n in G[k]:
			if k == "тени солнца": n.shadow_enabled = false
			else: n.visible = false
		await T.frames(3); var c: int = cnt.call(); printerr("[OK]   %s: %d (штук %d)" % [k, last - c, G[k].size()]); last = c
	printerr("[OK]   остальное: ", last)
## Автокачество: модель телефона, где каждая ступень даёт свой прирост кадров
func t_auto() -> void:
	var P := get_node("/root/Perf"); Settings.quality = 1; Settings.fps = 60; Settings.auto = true
	for q: Array in [["быстрый", [60, 60, 60, 60, 60], 0], ["средний", [38, 47, 54, 60, 60], 1], ["слабый", [22, 27, 33, 40, 48], 4], ["на грани", [40, 60, 60, 60, 60], 1]]:
		P.reset(); Settings.set_step(0); var ch := 0; var low := 0.0; var was := 0
		for i in 400: # десять минут
			var f: float = q[1][Settings.step]; P.feed(f, 1.5); if f < 40.0: low += 1.5
			if Settings.step != was: ch += 1; was = Settings.step
		ok(Settings.step == q[2] or (q[0] == "на грани" and Settings.step < 2), "%s телефон: ступень %d, переключений за 10 мин %d, ниже 40 кадров %.0f с" % [q[0], Settings.step, ch, low]); ok(ch <= 14 and low < 25.0, "  без метаний")
	P.reset(); Settings.set_step(0); for i in 10: P.feed(30.0, 1.5)
	ok(Settings.step == 4, "нагрев: дошли до ступени 4"); for i in 200: P.feed(60.0, 1.5)
	ok(Settings.step == 0, "остыл: качество вернулось"); Settings.fps = 30; for i in 20: P.feed(30.0, 1.5)
	ok(Settings.step == 0, "предел 30 кадров не считается просадкой")
	Settings.fps = 60; R.fast = true; R.start("city_1"); await frames(30); var l := Location.current; var a := l.weather.sun.directional_shadow_max_distance; Settings.set_step(3); ok(l.weather.sun.directional_shadow_max_distance < a and get_viewport().scaling_3d_scale < 0.6, "ступень действует сразу, без перезагрузки"); Settings.auto = false; Settings.apply(); ok(Settings.step == 0 and is_equal_approx(l.weather.sun.directional_shadow_max_distance, a), "выключено — полное качество")
## Сюжетные локации, два вида на каждую: old <папка> <локация,...>
func t_old() -> void:
	RenderingServer.render_loop_enabled = true; Settings.quality = 1; Settings.auto = false; Settings.show_fps = false; Settings.apply(); R.fast = true; R.stop(); R._reset_run(); R.mission = "city_1"; R.world = RiftData.world("hub"); await R.load_world("hub", R.world.env[0], "start"); RiftMenu.instance.close(); RiftHud.instance.visible = false; T.get_parent().hud.fade(0, 0); R.main.rig.set_process(false); R.main.rig.set_physics_process(false); var cam: Camera3D = R.main.rig.cam
	for w: String in A[3].split(","):
		Location.current.free(); var l: Location = load("res://scenes/locations/%s.tscn" % w).instantiate(); R.main.world.add_child(l); l.begin(A[4] if A.size() > 4 else "dusk"); await frames(5); var M := l.get_node("Markers").get_children(); var ims: Array = []
		for k in 2: var m: Marker3D = M[k * (M.size() - 1)]; cam.global_transform = Transform3D(Basis(Vector3.UP, m.global_rotation.y + PI), m.global_position + Vector3.UP * 1.7); await frames(4); ims.append(get_viewport().get_texture().get_image())
		var z: Vector2i = ims[0].get_size(); var o := Image.create(z.x * 2, z.y, false, ims[0].get_format()); o.blit_rect(ims[0], Rect2i(Vector2i.ZERO, z), Vector2i.ZERO); o.blit_rect(ims[1], Rect2i(Vector2i.ZERO, z), Vector2i(z.x, 0)); o.save_png("%s/old_%s.png" % [A[2], w]); ok(true, w)
## Сравнение «до и после» облегчения: opt <папка> <миры> — те же ракурсы, счёт отрисовок и разница картинок
func t_opt() -> void:
	RenderingServer.render_loop_enabled = true; Settings.quality = 1; Settings.auto = false; Settings.apply(); var cam: Camera3D = R.main.rig.cam; var vp := get_viewport()
	for w: String in A[3].split(","):
		var P: Array = []; var res: Array = [[], [], []]; var ims: Array = [[], [], []]; var ms := 0
		for pass_ in 3: # 0 как было, 1 склейка с заслонками, 2 она же без заслонок
			Batcher.on = pass_ > 0; vp.use_occlusion_culling = pass_ == 1; R.fast = true; R.stop(); R._reset_run(); R.mission = "city_1"; var old := FileAccess.file_exists("res://scenes/locations/%s.tscn" % w) or ResourceLoader.exists("res://scenes/locations/%s.tscn" % w); R.world = RiftData.world("city" if old else w); await R.load_world("city" if old else w, "dusk" if old else R.world.env[0], "start")
			if old: Location.current.free(); var nl: Location = load("res://scenes/locations/%s.tscn" % w).instantiate(); R.main.world.add_child(nl); nl.begin("dusk"); await frames(5)
			RiftMenu.instance.close(); RiftHud.instance.visible = false; T.get_parent().hud.fade(0, 0); if pass_ == 1: ms = Batcher.stats.ms
			var l := Location.current
			if not old: R.h().visible = false
			get_tree().paused = true; for q in l.find_children("*", "CPUParticles3D", true, false): q.visible = false
			if P.is_empty(): for m: Marker3D in l.get_node("Markers").get_children(): P.append(m.global_position + Vector3.UP * 1.7)
			P = P.slice(0, int(A[4]) if A.size() > 4 else 4); R.main.rig.set_process(false); R.main.rig.set_physics_process(false)
			for p: Vector3 in P: for y in 4:
				cam.global_transform = Transform3D(Basis(Vector3.UP, y * TAU / 4 + 0.4), p); await frames(3); res[pass_].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); ims[pass_].append(vp.get_texture().get_image())
			get_tree().paused = false; R.main.rig.set_process(true); R.main.rig.set_physics_process(true)
		var D: Array = [0.0, 0.0]; var at: Array = [0, 0]
		for i in ims[0].size(): for k in 2:
			var a: Image = ims[k * 2][i].duplicate(); var b: Image = ims[1][i].duplicate(); var e: Dictionary = a.compute_image_metrics(b, false); if e.mean > D[k]: D[k] = e.mean; at[k] = i
		var av := func(q: Array) -> int: return q.reduce(func(x: int, y: int) -> int: return x + y, 0) / q.size()
		printerr("[OK] %s: отрисовок в среднем %d → %d (без заслонок %d), худший кадр %d → %d; кусков %d → %d за %d мс; отличие от прежнего %.2f, от вида без заслонок %.2f" % [w, av.call(res[0]), av.call(res[1]), av.call(res[2]), res[0].max(), res[1].max(), Batcher.stats["было"], Batcher.stats["стало"], ms, D[0], D[1]])
		for k in 2: var im: Image = ims[k * 2][at[k]]; var j := Image.create(im.get_width() * 2, im.get_height(), false, im.get_format()); j.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO); j.blit_rect(ims[1][at[k]], Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width(), 0)); j.save_png("%s/%s_%s.png" % [A[2], w, ["was", "occ"][k]])
func t_perf() -> void:
	rich(20); done_all(); RenderingServer.render_loop_enabled = true; Settings.quality = int(A[3]) if A.size() > 3 else 1; Settings.apply()
	for w: String in A[2].split(","):
		R.fast = true; R.stop(); R._reset_run(); R.mission = "city_1"; R.world = RiftData.world(w); await R.load_world(w, R.world.env[0], "boss" if w != "hub" else "start"); R._decor() if w != "hub" else null; RiftMenu.instance.close(); RiftHud.instance.set_play(true); T.get_parent().hud.fade(0, 0)
		var ids: Array = R.world.foes; for e: Foe in R.group([ids[0], ids[1], ids[2], ids[0], ids[1], ids[2]], R.h().global_position + Vector3(0, 0, 4)): e._wake()
		R.h().mhp = 1e6; R.h().hp = 1e6; var md := 0; var mt := 0
		for i in 8: R.main.rig.yaw = i * TAU / 8; await T.frames(3); md = maxi(md, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); mt = maxi(mt, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		printerr("[OK] нагрузка %s q%d: вызовов %d, треугольников %d тыс., видеопамять %d МБ" % [w, Settings.quality, md, mt / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
## Ничего не вылезает за экран и не обрезает текст: fit <папка>
func over(n: Node, sz: Vector2, o: Array) -> void:
	if n is ScrollContainer: return
	if n is Control and n.is_visible_in_tree() and n.size.x > 1:
		var r: Rect2 = n.get_global_rect(); if r.position.x < -1 or r.position.y < -1 or r.end.x > sz.x + 1 or r.end.y > sz.y + 1: o.append("%s «%s» %s" % [n.get_class(), str(n.get("text")).left(24).replace("\n", " ") if n.get("text") != null else "", r])
	for c in n.get_children(): over(c, sz, o)
func t_fit() -> void:
	rich(14); done_all(13); arm("bran", 14); Profile.gold = 1234567; await R.enter_hub(); await T.frames(20); var sz := get_viewport().get_visible_rect().size; var M := RiftMenu.instance; var bad := 0
	for q: Array in [["home", ""], ["map", ""], ["heroes", ""], ["heroes", "sk"], ["heroes", "st"], ["heroes", "bond"], ["gear", ""], ["skills", ""], ["quests", ""], ["shop", ""], ["book", "ach"], ["book", "lore"], ["settings", ""]]:
		M.sub = q[1]; M.sel = "ilmar"; M.pick = Profile.items.keys()[3]; M.open(q[0]); await T.frames(4); var o: Array = []; over(M.root, sz, o); bad += o.size(); ok(o.is_empty(), "%dx%d %s/%s помещается %s" % [sz.x, sz.y, q[0], q[1], str(o.slice(0, 3))]); if q[0] in ["home", "map", "shop", "gear", "skills", "heroes"] and q[1] == "": await snap("%s/fit_%d_%s.png" % [A[2], int(sz.x), q[0]])
	R.fast = true; R.start("king_2"); await T.frames(60); R.mission = "king_2"; M.results({rank = "S", mission = "king_2", trial = "", gold = 1200, coin = 90, cry = 25, xp = 900, up = 2, item = Profile.items.keys()[4], first = true, kills = 20, time = 99.0, combo = 66, taken = 50, wave = 0, bond = 2, deaths = 0, found = 3, hero = "bran", lvl = 14}); await T.frames(4); var o2: Array = []; over(M.root, sz, o2); ok(o2.is_empty(), "итоги " + str(o2.slice(0, 3))); M.close(); R.busy = false; R.over = false; M.pause(); await T.frames(4); o2 = []; over(M.root, sz, o2); ok(o2.is_empty() and M.visible, "пауза " + str(o2.slice(0, 3)))
## Всё управление настоящими касаниями: touch <папка>
func t_touch() -> void:
	rich(16); done_all(13); arm("bran", 16); Profile.hero = "bran"; await R.enter_hub(); await T.frames(30); var M := RiftMenu.instance
	await T.press("Герои"); ok(M.page == "heroes", "касание: Герои"); await T.press("Кай"); ok(M.sel == "kai", "выбран Кай"); await T.press("Выбрать"); ok(Profile.hero == "kai", "Кай в отряде"); await T.press("Бран"); await T.press("Выбрать"); await T.press("‹"); ok(M.page == "home", "стрелка назад"); await T.press("Лавка"); var n := Profile.items.size(); await T.press("Открыть"); ok(Profile.items.size() == n + 1, "сундук открыт касанием"); await T.press("Забрать"); await T.press("‹"); await T.press("Миры"); await T.press("Павшее королевство"); ok(M.wsel == "king", "мир на карте"); R.fast = true; await T.press(RiftData.MISS.king_1.n); await until(func() -> bool: return R.in_run and RiftHud.instance.pad.visible and R.h() != null and not R.h().locked, 12.0); await T.frames(20); ok(R.mission == "king_1", "задание запущено касанием")
	var h := R.h(); var P := RiftHud.instance.pad; var z := get_viewport().get_visible_rect().size; h.S.def = 9999.0; var p0 := h.global_position; var y0: float = R.main.rig.yaw
	T.finger(0, P._home, true); await T.frames(2); T.drag(0, P._home + Vector2(0, -80), Vector2(0, -80)); await T.frames(50); ok(h.global_position.distance_to(p0) > 2.0, "джойстик: %.1f м" % h.global_position.distance_to(p0)); T.finger(1, Vector2(z.x * 0.55, z.y * 0.4), true); for i in 15: T.drag(1, Vector2(z.x * 0.55 + i * 8, z.y * 0.4), Vector2(8, 0)); await T.frames(1)
	T.finger(1, Vector2(z.x * 0.6, z.y * 0.4), false); T.finger(0, P._home, false); await T.frames(3); ok(absf(R.main.rig.yaw - y0) > 0.15, "камера вторым пальцем"); var e := R.spawn("knight", h.global_position + h.facing() * 1.8, 16, 0, false); e.max_hp = 1e5; e.hp = 1e5; e.stun = 99.0; await T.frames(8); var hp := e.hp
	await T.tap_at(P.btn.attack.pos); await T.frames(24); ok(e.hp < hp, "удар"); hp = e.hp; await T.frames(30); await T.tap_at(P.btn.heavy.pos); await T.frames(45); ok(e.hp < hp, "сильный удар"); await T.frames(40); T.finger(0, P.btn.block.pos, true); await T.frames(10); ok(h.blocking, "блок удержанием"); T.finger(0, P.btn.block.pos, false); await T.frames(8); ok(not h.blocking, "блок снят"); await T.tap_at(P.btn.jump.pos); await T.frames(4); ok(h.air, "прыжок"); await T.frames(60); await T.tap_at(P.btn.dodge.pos); ok(h.dodge_t < 1.0 and h.dodge_v != Vector3.ZERO, "уклонение"); await T.frames(40)
	for i in 4: h.energy = 999.0; h.cds[i] = 0.0; h.busy = 0.0; await T.tap_at(P.btn["s%d" % i].pos); await T.frames(20); ok(h.cds[i] > 0.0, "способность %d: %s" % [i + 1, RiftData.SKILLS[h.D.skills[i]].n]); await T.frames(70)
	await snap(A[2] + "/touch.png"); await T.tap_at(P.btn.pause.pos); await T.frames(4); ok(get_tree().paused, "пауза касанием"); await T.press("Продолжить"); ok(not get_tree().paused, "продолжить")
## Первый запуск глазами нового игрока: вступление, сцены, обучение, бой, итоги, следующее задание — без ускорений
func t_first() -> void:
	seed(9); R.main.dlg.auto = A.size() > 4; Profile.seen.erase("intro"); var M := RiftMenu.instance; var D := R.main.dlg; R.fast = false; get_tree().process_frame.connect(func() -> void: if D._root.visible and Engine.get_process_frames() % 50 == 0: D._tap = true); R.main.show_menu(); await until(func() -> bool: return buttons(R.main.menu).size() > 0, 15.0); await frames(60); press("Хранители"); await until(func() -> bool: return D._root.visible, 15.0); ok(D._root.visible, "вступление идёт"); await until(func() -> bool: return M.visible and M.mode == "hub" and not D._root.visible, 90.0); ok(M.visible, "после вступления открыт Перекрёсток")
	for m: String in ["city_1", "city_2", "city_3"]:
		if M.mode == "hub": press("В бой")
		else: press("Дальше")
		await until(func() -> bool: return R.mission == m and R.in_run, 10.0); bot = true; _p = 0; var t := 0.0; every = int(A[3]) if A.size() > 3 else 0; shots = A[2] if A.size() > 2 else ""
		while M.mode != "result" and t < 500.0:
			t += 1.0 / 60.0; await get_tree().physics_frame
			if M.mode == "lost": await frames(30); press("Подняться")
			if get_tree().paused and M.mode == "": await frames(20); press("Закрыть")
		bot = false; ok(M.mode == "result" and Profile.done(m), "%s пройдено со сценами: ранг %s, %.0f с, уровень %d, золото %d" % [m, Profile.miss.get(m, {}).get("rank", "-"), R.time, Profile.heroes.bran.lvl, Profile.gold]); await frames(20)
