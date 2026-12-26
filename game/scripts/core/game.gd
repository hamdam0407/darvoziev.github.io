extends Node
## Состояние прохождения: сюжет, отношения, инвентарь, развитие, сохранения.
signal state_changed
signal toast(text: String, icon: String)
signal quest_updated(id: String)
signal hp_changed
const VERSION := 1
const LEVEL_XP := [0, 100, 240, 420, 640, 900, 1200, 1550, 1950, 2400, 2900]
var flags := {}
var rel := {}
var inv := {}
var quests := {}         # id -> {stage, done}
var skills := {}
var taken := {}          # подобранные предметы мира
var visited := {}
var stage := 0           # индекс основного сюжета
var progress := 0        # счётчик внутри этапа
var xp := 0
var level := 1
var points := 0
var hp := 100.0
var location := "town"
var spawn := "start"
var play_time := 0.0
var in_game := false
var endings := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_meta()

func _process(d: float) -> void: if in_game and not get_tree().paused: play_time += d

func reset() -> void:
	flags = {}; rel = {ilmar = 0, dan = 0, rita = 0, severin = 0, agata = 0, tihon = 0, gromov = 0, kassia = 0}; inv = {}; quests = {}; skills = {}; taken = {}; visited = {}
	stage = 0; progress = 0; xp = 0; level = 1; points = 0; location = "town"; spawn = "start"; play_time = 0.0; hp = max_hp()

# --- характеристики ---
func has_skill(s: String) -> bool: return skills.get(s, false)
func max_hp() -> float: return 100.0 + (level - 1) * 8.0 + (35.0 if has_skill("vital") else 0.0) - (20.0 if flags.get("gave_light", false) else 0.0)
func damage() -> float: return (12.0 + (level - 1) * 1.6) * (1.25 if has_skill("blade") else 1.0)
func light_power() -> float: return (26.0 + (level - 1) * 3.0) * (1.4 if has_skill("light2") else 1.0)
func heal(v: float) -> void: hp = clampf(hp + v, 0.0, max_hp()); hp_changed.emit()

func add_xp(v: int) -> void:
	xp += v; toast.emit("+%d опыта" % v, "xp")
	while level < LEVEL_XP.size() and xp >= LEVEL_XP[level]:
		level += 1; points += 1; hp = max_hp(); Sound.sfx("level"); toast.emit("Уровень %d! Доступно очко озарения" % level, "level"); hp_changed.emit()

# --- инвентарь, отношения, флаги ---
func give(id: String, n := 1) -> void:
	inv[id] = int(inv.get(id, 0)) + n; var it: Dictionary = StoryData.ITEMS.get(id, {name = id}); toast.emit("Получено: %s%s" % [it.name, " ×%d" % n if n > 1 else ""], "item"); state_changed.emit()
func take(id: String, n := 1) -> void:
	inv[id] = int(inv.get(id, 0)) - n
	if inv[id] <= 0: inv.erase(id)
	state_changed.emit()
func count(id: String) -> int: return int(inv.get(id, 0))
func add_rel(who: String, v: int) -> void:
	rel[who] = clampi(int(rel.get(who, 0)) + v, -10, 20)
	if v != 0: toast.emit("%s: отношения %s" % [StoryData.NAMES.get(who, who), "улучшились" if v > 0 else "ухудшились"], "heart_up" if v > 0 else "heart_down")
func use_item(id: String) -> bool:
	var it: Dictionary = StoryData.ITEMS.get(id, {})
	if not it.has("heal") or hp >= max_hp(): return false
	take(id); heal(it.heal); Sound.sfx("heal"); return true

## Проверка условий сценария: "flag", "!flag", "rel.ilmar>=4", "item.page>=5", "skill.x", "a & b"
func check(cond: String) -> bool:
	for c in cond.split("&"):
		c = c.strip_edges(); var neg := c.begins_with("!"); if neg: c = c.substr(1)
		var ok := false; var found := false
		for op: String in [">=", "<=", "==", ">", "<"]:
			if c.contains(op):
				var p := c.split(op); var a := _val(p[0].strip_edges()); var b := float(p[1]); found = true
				match op:
					">=": ok = a >= b
					"<=": ok = a <= b
					"==": ok = is_equal_approx(a, b)
					">": ok = a > b
					"<": ok = a < b
				break
		if not found: ok = _val(c) != 0.0
		if ok == neg: return false
	return true
func _val(k: String) -> float:
	if k.begins_with("rel."): return float(rel.get(k.substr(4), 0))
	if k.begins_with("item."): return float(count(k.substr(5)))
	if k.begins_with("quest."): return 1.0 if quests.get(k.substr(6), {}).get("done", false) else 0.0
	if k.begins_with("active."): return 1.0 if quests.has(k.substr(7)) and not quests[k.substr(7)].done else 0.0
	if k == "level": return float(level)
	var v: Variant = flags.get(k, 0); return float(v) if v is float or v is int or v is bool else 1.0

# --- основной сюжет и побочные задания ---
func cur() -> Dictionary: return StoryData.STAGES[mini(stage, StoryData.STAGES.size() - 1)]
func advance() -> void: stage += 1; progress = 0; quest_updated.emit("main"); state_changed.emit()
func goto_stage(id: String) -> void:
	for i in StoryData.STAGES.size(): if StoryData.STAGES[i].id == id: stage = i; progress = 0
	quest_updated.emit("main"); state_changed.emit()
func quest_start(id: String) -> void:
	if quests.has(id): return
	quests[id] = {stage = 0, done = false}; Sound.sfx("quest"); toast.emit("Новое задание: %s" % StoryData.QUESTS[id].name, "quest"); quest_updated.emit(id)
func quest_step(id: String, n := 1) -> void:
	if not quests.has(id) or quests[id].done: return
	quests[id].stage = int(quests[id].stage) + n; quest_updated.emit(id)
func quest_done(id: String) -> void:
	if not quests.has(id): quests[id] = {stage = 0, done = false}
	if quests[id].done: return
	quests[id].done = true; Sound.sfx("quest_done"); toast.emit("Выполнено: %s" % StoryData.QUESTS[id].name, "quest"); add_xp(int(StoryData.QUESTS[id].get("xp", 60))); quest_updated.emit(id)

# --- сохранения ---
func _fields() -> Array: return ["flags", "rel", "inv", "quests", "skills", "taken", "visited", "stage", "progress", "xp", "level", "points", "hp", "location", "spawn", "play_time"]
func path(slot: int) -> String: return "user://save_%d.json" % slot
func save(slot := 0) -> bool:
	if not in_game: return false
	var d := {version = VERSION, date = Time.get_datetime_string_from_system(false, true)}
	for k: String in _fields(): d[k] = get(k)
	d.stage_id = cur().id
	var tmp := path(slot) + ".tmp"; var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(d)); f.close()
	# запись через временный файл: прерванное сохранение не портит старое
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path(slot))) == OK
func peek(slot: int) -> Dictionary:
	if not FileAccess.file_exists(path(slot)): return {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(slot))); return j if j is Dictionary and j.has("stage") else {}
func load_slot(slot: int) -> bool:
	var d := peek(slot)
	if d.is_empty(): return false
	reset()
	for k: String in _fields():
		if not d.has(k): continue
		var cur_v: Variant = get(k); var v: Variant = d[k]; set(k, int(v) if cur_v is int else (float(v) if cur_v is float else v))
	for i in StoryData.STAGES.size(): if StoryData.STAGES[i].id == d.get("stage_id", ""): stage = i
	hp = clampf(hp, 20.0, max_hp()); return true
func latest_slot() -> int:
	var best := -1; var t := ""
	for s in 4:
		var d := peek(s)
		if not d.is_empty() and str(d.date) > t: t = d.date; best = s
	return best
func _load_meta() -> void:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://meta.json")) if FileAccess.file_exists("user://meta.json") else null
	if j is Dictionary: endings = j.get("endings", {})
func unlock_ending(id: String) -> void:
	endings[id] = true; var f := FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(JSON.stringify({endings = endings})); f.close()
