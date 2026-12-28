extends Node
## Профиль «Хранителей Разлома»: герои, снаряжение, валюта, задания, достижения. Файл user://rift.json (с резервной копией).
signal changed
signal note(text: String, icon: String, col: Color)
const PATH := "user://rift.json"
const MAX_LVL := 50
var gold := 0
var cry := 0
var hero := "bran"
var heroes := {}      # id -> {lvl, xp, sk:[4], tree:{}, pts, gear:{weapon,armor,a1,a2}, bond, runs, combos:[]}
var items := {}       # uid -> {id, r, l}
var pet := "pet_wisp"
var pets := {"pet_wisp": 1}
var miss := {}        # задание -> {rank, tier, n}
var trials := {}
var stats := {}
var ach := {}         # полученные награды
var daily := {}
var streak := {}
var shop := {}
var lore := {}
var seen := {}
var uid := 1
var test_day := -1    # для проверок смены суток

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; load_all()
func fresh() -> void:
	gold = 200; cry = 20; hero = "bran"; heroes = {}; items = {}; pet = "pet_wisp"; pets = {"pet_wisp": 1}; miss = {}; trials = {}; stats = {}; ach = {}; daily = {}; streak = {}; shop = {}; lore = {}; seen = {}; uid = 1
	_add_hero("bran"); equip("bran", "weapon", add_item("edge", 0)); equip("bran", "armor", add_item("plate", 0))
func _fields() -> Array: return ["gold", "cry", "hero", "heroes", "items", "pet", "pets", "miss", "trials", "stats", "ach", "daily", "streak", "shop", "lore", "seen", "uid"]

# --- сохранение: временный файл + резервная копия ---
func save() -> bool:
	var d := {version = 1}
	for k: String in _fields(): d[k] = get(k)
	var t := PATH + ".tmp"
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(d)); f.close()
	var g := func(p: String) -> String: return ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(PATH): DirAccess.copy_absolute(g.call(PATH), g.call(PATH + ".bak"))
	return DirAccess.rename_absolute(g.call(t), g.call(PATH)) == OK
func _read(p: String) -> Dictionary: var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null; return j if j is Dictionary and j.has("heroes") and j.has("gold") else {}
func load_all() -> void:
	fresh(); var d := _read(PATH)
	if d.is_empty(): d = _read(PATH + ".bak")
	if d.is_empty(): return
	d = _ints(d)
	for k: String in _fields(): if d.has(k) and typeof(d[k]) == typeof(get(k)): set(k, d[k])
	if not heroes.has(hero): hero = "bran"
	if not heroes.has("bran"): _add_hero("bran")
## JSON хранит только дробные числа — целые возвращаем обратно
func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)): return int(v)
	if v is Dictionary: for k: Variant in v: v[k] = _ints(v[k])
	if v is Array: for i in v.size(): v[i] = _ints(v[i])
	return v

# --- валюта и статистика ---
func pay(g: int, c := 0) -> bool:
	if gold < g or cry < c: note.emit("Не хватает " + ("золота" if gold < g else "кристаллов"), "✖", UI.BLOOD); Sound.sfx("deny", -4.0); return false
	gold -= g; cry -= c; Sound.sfx("coins", -4.0); changed.emit(); save(); return true
func earn(g: int, c := 0) -> void: gold += g; cry += c; stat("gold_all", g); changed.emit()
func st(k: String) -> int: return int(stats.get(k, 0))
func stat(k: String, n := 1) -> void:
	stats[k] = st(k) + n
	if daily.has("tasks"): for t: Dictionary in daily.tasks: if RiftData.DAILY[t.id][1] == k and not t.got: t.n = mini(t.n + n, RiftData.DAILY[t.id][2])
	_check_ach(k)
func best(k: String, v: int) -> void: if v > st(k): stats[k] = v; _check_ach(k)
func _check_ach(k: String) -> void:
	for a: String in RiftData.ACH: if RiftData.ACH[a][2] == k and st(k) >= int(RiftData.ACH[a][3]) and not seen.has("a_" + a): seen["a_" + a] = 1; note.emit("Достижение: " + RiftData.ACH[a][0], "★", UI.GOLD); Sound.sfx("quest_done", -6.0)
func ach_done(a: String) -> bool: return st(RiftData.ACH[a][2]) >= int(RiftData.ACH[a][3])
func ach_claim(a: String) -> bool:
	if not ach_done(a) or ach.has(a): return false
	ach[a] = 1; earn(0, RiftData.ACH[a][4]); note.emit("+%d ◆ за достижение" % RiftData.ACH[a][4], "★", UI.GOLD); save(); return true

# --- герои ---
func _add_hero(id: String) -> void: heroes[id] = {lvl = 1, xp = 0, sk = [1, 1, 1, 1], tree = {}, pts = 0, gear = {}, bond = 0, runs = 0, combos = []}
func sync_story() -> void:
	# история «Иней и пепел» пройдена хотя бы раз
	if Game.endings.size() > 0 and st("story") == 0: stat("story")
func can_free(id: String) -> bool:
	var u: Dictionary = RiftData.HEROES[id].unlock
	return u.has("start") or (u.has("quest") and miss.has(u.quest)) or (u.has("ach") and ach_done(u.ach))
func unlock(id: String) -> bool:
	if heroes.has(id): return false
	var u: Dictionary = RiftData.HEROES[id].unlock
	if not can_free(id) and not pay(u.get("gold", 0), u.get("cry", 0)): return false
	_add_hero(id); hero = id; best("heroes", heroes.size()); note.emit("Новый герой: " + RiftData.HEROES[id].name, "✦", RiftData.RCOL[RiftData.HEROES[id].rar]); Sound.sfx("level"); save(); changed.emit(); return true
func unlock_text(id: String) -> String:
	var u: Dictionary = RiftData.HEROES[id].unlock; var a: Array = []
	if u.has("quest"): a.append("задание «%s»" % RiftData.MISS[u.quest].n)
	if u.has("ach"): a.append("достижение «%s»" % RiftData.ACH[u.ach][0])
	if u.has("gold"): a.append("%d золота" % u.gold)
	if u.has("cry"): a.append("%d ◆" % u.cry)
	return " или ".join(a)
func need_xp(l: int) -> int: return int(60.0 * pow(l, 1.38)) + 40
func add_xp(id: String, v: int) -> int:
	var h: Dictionary = heroes[id]; h.xp += v; var up := 0
	while h.lvl < MAX_LVL and h.xp >= need_xp(h.lvl): h.xp -= need_xp(h.lvl); h.lvl += 1; h.pts += 1; up += 1
	if h.lvl >= MAX_LVL: h.xp = 0
	return up
func asc(id: String) -> int: return clampi(int(heroes[id].lvl) / 10, 0, 4)  ## ступень возвышения: меняет внешность
func bond_lvl(id: String) -> int: var b: int = heroes[id].bond; return 5 if b >= 30 else (4 if b >= 18 else (3 if b >= 10 else (2 if b >= 4 else 1)))
func add_bond(id: String, n: int) -> void:
	var a := bond_lvl(id); heroes[id].bond += n; if bond_lvl(id) > a: note.emit("Узы с героем %s: ступень %d" % [RiftData.HEROES[id].name, bond_lvl(id)], "♥", Color("#ff7aa0")); earn(0, 5)
	best("max_bond", bond_lvl(id))
func tree(id: String, k: String) -> int: return int(heroes[id].tree.get(k, 0))
func tree_up(id: String, k: String, mx: int) -> bool:
	var h: Dictionary = heroes[id]; if h.pts < 1 or tree(id, k) >= mx or not tree_open(id, k): return false
	h.pts -= 1; h.tree[k] = tree(id, k) + 1; Sound.sfx("level", -6.0); save(); changed.emit(); return true
func tree_open(id: String, k: String) -> bool:
	# следующий узел открывается, если вложено хотя бы одно очко в предыдущий
	for b: Array in RiftData.TREE: for i in b[2].size(): if b[2][i][0] == k: return i == 0 or tree(id, b[2][i - 1][0]) > 0
	return false
func tree_reset(id: String) -> bool:
	var n := 0; for k: String in heroes[id].tree: n += heroes[id].tree[k]
	if n == 0: note.emit("Очки ещё не вложены", "✖", UI.BLOOD); return false
	if not pay(150 * n): return false
	heroes[id].tree = {}; heroes[id].pts += n; save(); changed.emit(); return true
func skill_cost(l: int) -> Array: return [int(140 * pow(2.1, l - 1)), 0 if l < 3 else (l - 2) * 15]
func skill_up(id: String, i: int) -> bool:
	var h: Dictionary = heroes[id]; var l: int = h.sk[i]; if l >= 5: return false
	if h.lvl < l * 4: note.emit("Нужен %d-й уровень героя" % (l * 4), "✖", UI.BLOOD); return false
	var c := skill_cost(l); if not pay(c[0], c[1]): return false
	h.sk[i] = l + 1; Sound.sfx("level", -6.0); save(); changed.emit(); return true

# --- снаряжение ---
func add_item(id: String, r: int) -> String: var u := str(uid); uid += 1; items[u] = {id = id, r = r, l = 1}; stat("mythics", 1 if r >= 4 else 0); return u
func slot_type(s: String) -> String: return "art" if s in ["a1", "a2"] else s
func owner_of(u: String) -> String:
	for h: String in heroes: if u in heroes[h].gear.values(): return h
	return ""
func equip(h: String, slot: String, u: String) -> bool:
	if not items.has(u) or RiftData.GEAR[items[u].id].s != slot_type(slot): return false
	for q: String in heroes: for s: String in heroes[q].gear.keys(): if heroes[q].gear[s] == u: heroes[q].gear.erase(s)
	heroes[h].gear[slot] = u; changed.emit(); return true
func unequip(h: String, slot: String) -> void: heroes[h].gear.erase(slot); changed.emit()
func item_stats(u: String) -> Dictionary:
	var it: Dictionary = items[u]; var o := {}; var k: float = RiftData.RMUL[it.r] * (1.0 + 0.12 * (it.l - 1)); for s: String in RiftData.GEAR[it.id].st: o[s] = snappedf(RiftData.GEAR[it.id].st[s] * k, 0.1)
	return o
func item_cost(u: String) -> int: var it: Dictionary = items[u]; return int(50 * (it.r + 1) * pow(1.28, it.l))
func item_max(u: String) -> int: return 5 + items[u].r * 3
func item_up(u: String) -> bool:
	if items[u].l >= item_max(u) or not pay(item_cost(u)): return false
	items[u].l += 1; Sound.sfx("forge", -3.0); save(); changed.emit(); return true
func item_price(u: String) -> int: var it: Dictionary = items[u]; return int(35 * pow(2.4, it.r) * (1.0 + 0.3 * (it.l - 1)))
func item_sell(u: String) -> bool:
	if owner_of(u) != "": return false
	var p := item_price(u); items.erase(u); earn(p); Sound.sfx("coins", -4.0); save(); return true
func merge_count(id: String, r: int) -> Array:
	var a: Array = []; for u: String in items: if items[u].id == id and items[u].r == r and owner_of(u) == "": a.append(u)
	return a
func merge(u: String) -> bool:
	# три одинаковых предмета дают один более редкий
	var it: Dictionary = items[u]; var a := merge_count(it.id, it.r); if a.size() < 3 or it.r >= 4: return false
	for i in 3: items.erase(a[i])
	var n := add_item(it.id, it.r + 1); note.emit("%s — %s!" % [RiftData.GEAR[items[n].id].n, RiftData.RAR[it.r + 1].to_lower()], "✦", RiftData.RCOL[it.r + 1]); Sound.sfx("level"); save(); changed.emit(); return true
func roll_item(luck := 0.0) -> String:
	# удача усиливает шансы редких ступеней плавно: чем выше редкость, тем сильнее
	var w: Array = [58.0, 28.0, 10.0, 3.4, 0.6]; var sum := 0.0
	for i in 5: w[i] *= pow(1.0 + luck * 0.6, i); sum += w[i]
	var x := randf() * sum; var r := 0
	while r < 4 and x > w[r]: x -= w[r]; r += 1
	return add_item(RiftData.GEAR.keys().pick_random(), r)

## Итоговые характеристики героя с учётом уровня, снаряжения, древа и уз
func hero_stats(id: String) -> Dictionary:
	var D: Dictionary = RiftData.HEROES[id]; var h: Dictionary = heroes.get(id, {lvl = 1, gear = {}, tree = {}, bond = 0, sk = [1, 1, 1, 1]}); var L: int = h.lvl - 1; var b := {}; for k: String in RiftData.STAT: b[k] = 0.0
	for s: String in h.gear: if items.has(h.gear[s]): var q := item_stats(h.gear[s]); for k: String in q: b[k] += q[k]
	var t := func(k: String) -> int: return int(h.tree.get(k, 0))
	var rk: float = 1.0 + 0.05 * D.rar; var bo := 1.0 + (0.02 * (bond_lvl(id) - 1) if heroes.has(id) else 0.0)
	return {hp = roundf((D.hp + L * 9.0 * rk + b.hp) * (1.0 + 0.1 * t.call("vigor")) * bo), atk = snappedf((D.atk + L * 1.55 * rk + b.atk) * bo, 0.1), def = snappedf((D.def + L * 0.55 + b.def) * bo, 0.1), spd = D.spd * (1.0 + b.spd / 100.0), en = D.en + b.en, crit = 6.0 + b.crit + (6.0 if id == "kai" else 0.0), pow = b.pow + 10.0 * t.call("focus"), cdr = minf(40.0, b.cdr + 5.0 * t.call("quick")), leech = b.leech + (3.0 if id == "ilmar" else 0.0), gold = b.gold}
func power(id: String) -> int:
	var s := hero_stats(id); var h: Dictionary = heroes.get(id, {sk = [1, 1, 1, 1]}); var k := 0
	for x: int in h.sk: k += x
	return int(s.hp * 0.8 + s.atk * 14.0 + s.def * 9.0 + s.crit * 4.0 + s.pow * 4.0 + k * 12)

# --- задания ---
func done(m: String) -> bool: return miss.has(m)
func open(m: String) -> bool:
	var k: String = RiftData.MISS[m].get("k", "main"); var w := RiftData.world_of(m)
	if k == "side": return done(w + "_1")
	if k == "secret": return miss.has(m) or seen.has("gate_" + w)
	var l := RiftData.main_list(); var i := l.find(m); return i == 0 or done(l[i - 1])
func world_open(w: String) -> bool: return open(w + "_1")
func next_main() -> String:
	for m: String in RiftData.main_list(): if not done(m): return m
	return ""
func tier_open(m: String, t: int) -> bool: return t == 0 or (done(m) and int(miss[m].tier) >= t - 1)
func foe_level(m: String, tr := 0) -> int:
	var i := RiftData.main_list().find(m); if i < 0: i = RiftData.windex(RiftData.world_of(m)) * 3 + 1
	return 1 + int(i * 0.95) + tr * 9   # на «Героическом» и «Кошмаре» враги ещё и выше уровнем

# --- ежедневное ---
func today() -> int: return test_day if test_day >= 0 else int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400.0)
func roll_day() -> void:
	var d := today(); if int(daily.get("day", -1)) == d: return
	var r := RandomNumberGenerator.new(); r.seed = d * 7919; var ks: Array = RiftData.DAILY.keys(); var t: Array = []
	while t.size() < 3:
		var k: String = ks[r.randi() % ks.size()]; ks.erase(k); t.append({id = k, n = 0, got = false})
	daily = {day = d, tasks = t, bonus = false, free = false}; var off: Array = []
	for i in 4: var x := r.randf(); off.append({id = RiftData.GEAR.keys()[r.randi() % RiftData.GEAR.size()], r = 3 if x < 0.08 else (2 if x < 0.32 else (1 if x < 0.75 else 0)), sold = false})
	shop = {day = d, off = off}; save()
func streak_ready() -> bool: return int(streak.get("day", -99)) != today()
func streak_index() -> int:
	var c: int = streak.get("n", 0); if int(streak.get("day", -99)) < today() - 1: c = 0
	return c % 7
func streak_claim() -> bool:
	if not streak_ready(): return false
	var i := streak_index(); var n: int = 1 + (int(streak.get("n", 0)) if int(streak.get("day", -99)) >= today() - 1 else 0); streak = {day = today(), n = n}; earn(RiftData.STREAK[i][0], RiftData.STREAK[i][1]); best("best_streak", n)
	if i == 6: roll_item(1.5)
	Sound.sfx("coins"); save(); changed.emit(); return true
func daily_claim(i: int) -> bool:
	var t: Dictionary = daily.tasks[i]; var q: Array = RiftData.DAILY[t.id]; if t.got: return false
	if t.n < q[2]: note.emit("Задание ещё не выполнено", "✖", UI.BLOOD); return false
	t.got = true; earn(q[3], q[4])
	if daily.tasks.all(func(x: Dictionary) -> bool: return x.got) and not daily.bonus: daily.bonus = true; earn(0, 12); note.emit("Все задания дня: +12 ◆", "★", UI.GOLD)
	Sound.sfx("coins"); save(); changed.emit(); return true
func offer_price(o: Dictionary) -> Array: return [int(160 * pow(2.3, o.r)), 0] if o.r < 3 else [0, 90]
func buy_offer(i: int) -> String:
	var o: Dictionary = shop.off[i]; if o.sold: return ""
	var p := offer_price(o); if not pay(p[0], p[1]): return ""
	o.sold = true; var u := add_item(o.id, o.r); save(); return u
func buy_chest(kind: int) -> String:
	# 0 — бесплатный раз в день, 1 — золото, 2 — кристаллы
	if kind == 0 and daily.free: return ""
	if kind > 0 and not pay([0, 350, 0][kind], [0, 0, 45][kind]): return ""
	if kind == 0: daily.free = true
	var u := roll_item([0.0, 0.4, 2.0][kind]); if kind == 2 and items[u].r < 2: items[u].r = 2
	save(); changed.emit(); return u
func pet_buy(id: String) -> bool:
	if pets.has(id): return false
	var c: Dictionary = RiftData.PETS[id][2]; if not (c.has("quest") and done(c.quest)) and not pay(c.get("gold", 0), c.get("cry", 0)): return false
	pets[id] = 1; pet = id; save(); changed.emit(); return true
func secrets() -> int:
	var n := 0; for w: Dictionary in RiftData.WORLDS: if done("sec_" + w.id): n += 1
	return n
