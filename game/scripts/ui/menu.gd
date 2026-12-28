class_name GameMenu
extends CanvasLayer
## Главное меню, пауза, карта, сумка, задания, навыки, герои, настройки, сохранения.
var root: Control
var body: Control
var mode := ""
var tab := ""
const TABS := [["quests", "Задания"], ["map", "Карта"], ["bag", "Сумка"], ["skills", "Навыки"], ["people", "Герои"], ["save", "Сохранить"], ["settings", "Настройки"], ["exit", "В меню"]]
const BIO := {
	ilmar = ["Ильмар Вейс", "Часовщик, на вид 26 лет, родился в 1871-м. Вампир дома Инея, покинувший клан. Играет на виолончели, помнит всё, кроме тепла."],
	dan = ["Данияр «Дан» Волох", "Лесник, 24 года. Оборотень рода Пепла. Вспыльчив, смешлив и до сих пор ищет бусины матери."],
	rita = ["Рита Соколова", "Учитель истории, 27 лет. Знает о Мглинске больше, чем архив, и боится меньше, чем следует."],
	severin = ["Северин Аргаст", "Глава дома Инея. Четыреста лет держит слово и четыреста лет ждёт одну женщину."],
	kassia = ["Кассия", "Клинок Северина. Ненавидит долги, особенно собственные."],
	agata = ["Агата Волох", "Старейшина стаи, бабушка Дана. Слышит одним ухом, видит насквозь."],
	tihon = ["Тихон Савич", "Школьный сторож. Сорок лет сторожит — и знает, от чего."],
	gromov = ["Лейтенант Громов", "Полицейский. Не верит в чудеса, но считает пропавших."]}

func _ready() -> void: layer = 12; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); UI.full(root); add_child(root); root.visible = false; get_viewport().size_changed.connect(func() -> void: if root.visible: call_deferred("_rebuild"))
func _rebuild() -> void:
	if mode == "main": open_main(tab)
	elif mode == "pause": _show_pause(tab)
func _clear() -> void: for c in root.get_children(): c.hide(); c.queue_free()
func close() -> void: _clear(); root.visible = false; mode = ""; tab = ""; get_tree().paused = false
func _margin() -> MarginContainer:
	var m := MarginContainer.new(); UI.full(m); var s := UI.safe(get_viewport()); for q: Array in [["left", s.x + 20], ["top", s.y + 8], ["right", s.z + 20], ["bottom", s.w + 8]]: m.add_theme_constant_override("margin_" + q[0], int(q[1]))
	root.add_child(m); return m

# ------------------------------- главное меню
func open_main(page := "") -> void:
	_clear(); root.visible = true; mode = "main"; tab = page; var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.01, 0.015, 0.025, 0.93)); gr.set_color(1, Color(0.01, 0.015, 0.025, 0.05)); gt.gradient = gr; gt.fill_to = Vector2(0.8, 0); g.texture = gt; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; UI.full(g); root.add_child(g)
	var h := UI.hbox(60); _margin().add_child(h); var v := UI.vbox(9); v.custom_minimum_size.x = 430; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	v.add_child(UI.shadow(UI.label("Иней и пепел", 76, "title", UI.TXT))); v.add_child(UI.label("Две кампании: история и восемь миров", 25, "ital", UI.ICE)); var sp := Control.new(); sp.custom_minimum_size.y = 10; v.add_child(sp)
	v.add_child(UI.button("✦  Хранители Разлома", func() -> void: close(); RiftRun.instance.enter_hub(), 31, true, 68)); (v.get_child(-1) as Button).add_theme_stylebox_override("normal", UI.box(Color(0.17, 0.12, 0.33, 0.95), Color("#a08aff"), 6, 18, 2))
	var last := Game.latest_slot(); if last >= 0: v.add_child(UI.button("Продолжить историю", func() -> void: close(); Director.resume(last), 29, true, 60))
	v.add_child(UI.button("Иней и пепел: новая история", func() -> void: _ask("Начать новую игру? Автосохранение будет перезаписано, ручные сохранения останутся.", _new) if last >= 0 else _new(), 29, true, 60))
	for q: Array in [["load", "Загрузить"], ["settings", "Настройки"], ["endings", "Концовки"], ["about", "Об игре"]]: v.add_child(UI.button(q[1], func() -> void: open_main(q[0] if tab != q[0] else ""), 27, true, 56))
	v.add_child(UI.button("Выйти", func() -> void: get_tree().quit(), 27, true, 56))
	body = UI.panel(Color(0.035, 0.05, 0.075, 0.9), 28) if page != "" else Control.new(); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(body)
	match page:
		"load": body.add_child(_slots(false))
		"settings": body.add_child(_settings())
		"endings": body.add_child(_endings())
		"about": body.add_child(_about())
func _new() -> void: close(); Director.new_game()
func _ask(t: String, cb: Callable) -> void:
	var o := ColorRect.new(); o.color = Color(0, 0, 0, 0.6); UI.full(o); root.add_child(o); var c := CenterContainer.new(); UI.full(c); o.add_child(c); var p := UI.panel(Color(0.05, 0.065, 0.09, 0.98), 32); p.custom_minimum_size.x = 640; c.add_child(p); var v := UI.vbox(18); p.add_child(v); v.add_child(UI.label(t, 28, "text", UI.TXT, true)); var h := UI.hbox(14); v.add_child(h)
	for q: Array in [["Да", cb], ["Отмена", Callable()]]: var f: Callable = q[1]; var b := UI.button(q[0], func() -> void: o.queue_free(); if f.is_valid(): f.call(), 27, false); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
func _endings() -> Control:
	var v := UI.vbox(12); v.add_child(UI.label("Концовки", 40, "title", UI.GOLD)); for k: String in StoryData.ENDINGS: var e: Dictionary = StoryData.ENDINGS[k]; var got := Game.endings.has(k); var b := UI.vbox(2); b.add_child(UI.label(("◆ " if got else "◇ ") + (e.name if got else "Не открыта"), 30, "title", UI.TXT if got else UI.DIM)); b.add_child(UI.label(e.text if got else "Подсказка: " + e.hint, 22, "text", UI.DIM, true)); v.add_child(b)
	return UI.scroll(v)
func _about() -> Control:
	var v := UI.vbox(12); v.add_child(UI.label("Об игре", 40, "title", UI.GOLD)); v.add_child(UI.label("Оригинальная история о городе, где дождь помнит имена. Пять глав, пять концовок. Персонажи и события вымышлены.\n\nУправление: левая половина экрана — движение, правая — обзор. ⚔ удар (серия из трёх), » уклонение, ☀ Свет хранительницы, ☕ лечение, ✦ действие. На клавиатуре: WASD, J, K, L, E.\n\nПрава и благодарности:\nПерсонажи — на базе MakeHuman (CC0). Движения — CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, при поддержке NSF EIA-0196217). Волк — модель Fox: PixelMannen (CC0), скелет и анимация tomkranis (CC BY 4.0), изменено. Шрифты EB Garamond, PT Sans (OFL), DejaVu. Голоса синтезированы моделью Supertonic 3 (OpenRAIL-M). Движок Godot (MIT). Музыка, звуки, тексты, окружение созданы для этой игры.", 23, "text", UI.TXT, true)); return UI.scroll(v)
func _slots(save: bool) -> Control:
	var v := UI.vbox(12); v.add_child(UI.label("Сохранить игру" if save else "Загрузить игру", 40, "title", UI.GOLD))
	for s in 4:
		if save and s == 0: continue
		var d := Game.peek(s); var t := ("Автосохранение" if s == 0 else "Ячейка %d" % s) + "\n"; if d.is_empty(): t += "пусто"
		else: var st: Dictionary = StoryData.STAGES[clampi(int(d.stage), 0, StoryData.STAGES.size() - 1)]; t += "Глава %d «%s» · %s · ур. %d · %s" % [st.chapter, StoryData.CHAPTERS[st.chapter], StoryData.PLACES.get(d.location, ""), int(d.level), str(d.date).substr(0, 16)]
		var b := UI.button(t, func() -> void:
			if save:
				var ok := Director.autosave() and Game.save(s); HUD.instance.message("Игра сохранена" if ok else "Не удалось сохранить"); _show_pause("save")
			else: close(); Director.resume(s), 24, true, 84); b.disabled = not save and (d.is_empty() or str(d.get("stage_id", "")) == "end"); v.add_child(b)
	return UI.scroll(v)
func _row(t: String, c: Control) -> HBoxContainer: var h := UI.hbox(16); var l := UI.label(t, 26); l.custom_minimum_size.x = 330; h.add_child(l); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c); return h
func _opts(names: Array, cur: int, cb: Callable) -> HBoxContainer:
	var h := UI.hbox(8); for i in names.size(): var b := UI.button(names[i], func() -> void: cb.call(i); Settings.apply(); Settings.save(); _refresh_settings(), 24, false, 56); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b); if i == cur: b.add_theme_stylebox_override("normal", UI.box(Color(0.20, 0.18, 0.13, 0.95), Color(UI.GOLD, 0.9))); b.add_theme_color_override("font_color", UI.GOLD)
	return h
var _set_cb := Callable()   ## кто перерисовывает настройки (экраны Разлома)
func _refresh_settings() -> void:
	if _set_cb.is_valid(): _set_cb.call(); return
	if mode == "main": open_main("settings")
	else: _show_pause("settings")
func _slider(v: float, lo: float, hi: float, cb: Callable) -> HSlider:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.05; s.value = v; s.custom_minimum_size.y = 52; s.focus_mode = Control.FOCUS_NONE; var bg := UI.box(Color(0.12, 0.16, 0.21), Color.TRANSPARENT, 4, 0); bg.content_margin_top = 5; bg.content_margin_bottom = 5; s.add_theme_stylebox_override("slider", bg); s.add_theme_stylebox_override("grabber_area", UI.box(Color(UI.GOLD, 0.8), Color.TRANSPARENT, 4, 0)); s.add_theme_stylebox_override("grabber_area_highlight", UI.box(UI.GOLD, Color.TRANSPARENT, 4, 0)); var im := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	for x in 36: for y in 36: im.set_pixel(x, y, Color(0.93, 0.96, 1.0, clampf(17.0 - Vector2(x - 17.5, y - 17.5).length(), 0, 1)))
	var tx := ImageTexture.create_from_image(im); for k in ["grabber", "grabber_highlight", "grabber_disabled"]: s.add_theme_icon_override(k, tx)
	s.value_changed.connect(func(x: float) -> void: cb.call(x); Settings.apply()); s.drag_ended.connect(func(_c: bool) -> void: Settings.save()); return s
func _settings(cb := Callable()) -> Control:
	_set_cb = cb; var v := UI.vbox(8); v.add_child(UI.label("Настройки", 40, "title", UI.GOLD))
	v.add_child(_row("Графика", _opts(Settings.QUALITY_NAMES, Settings.quality, func(i: int) -> void: Settings.quality = i; Settings.step = 0))); v.add_child(_row("Частота кадров", _opts(["30", "60"], 0 if Settings.fps == 30 else 1, func(i: int) -> void: Settings.fps = [30, 60][i]; Settings.step = 0)))
	v.add_child(_row("Автокачество", _opts(["Выкл.", "Вкл."], int(Settings.auto), func(i: int) -> void: Settings.auto = i == 1))); v.add_child(_row("Счётчик кадров", _opts(["Выкл.", "Вкл."], int(Settings.show_fps), func(i: int) -> void: Settings.show_fps = i == 1)))
	v.add_child(_row("Музыка", _slider(Settings.music, 0, 1, func(x: float) -> void: Settings.music = x))); v.add_child(_row("Звуки", _slider(Settings.sfx, 0, 1, func(x: float) -> void: Settings.sfx = x))); v.add_child(_row("Голоса", _slider(Settings.voice, 0, 1, func(x: float) -> void: Settings.voice = x))); v.add_child(_row("Скорость камеры", _slider(Settings.sens, 0.3, 2.5, func(x: float) -> void: Settings.sens = x)))
	v.add_child(_row("Вертикаль камеры", _opts(["Обычная", "Обратная"], int(Settings.invert_y), func(i: int) -> void: Settings.invert_y = i == 1))); v.add_child(_row("Субтитры", _opts(["Обычные", "Крупные"], int(Settings.subtitles_big), func(i: int) -> void: Settings.subtitles_big = i == 1))); v.add_child(_row("Вибрация", _opts(["Выкл.", "Вкл."], int(Settings.vibration), func(i: int) -> void: Settings.vibration = i == 1)))
	v.add_child(UI.label("Автокачество снижает чёткость и дальность, если игра идёт медленнее 45 кадров, и возвращает их, когда есть запас. Густота дождя меняется при следующем входе в локацию.", 20, "ital", UI.DIM, true)); return UI.scroll(v)

# ------------------------------- пауза
func pause(t := "quests") -> void:
	if mode != "" or not Game.in_game or Director.traveling: return
	get_tree().paused = true; Sound.hush(); _show_pause(t)
func _show_pause(t: String) -> void:
	_clear(); root.visible = true; mode = "pause"; tab = t; var bg := ColorRect.new(); bg.color = Color(0.015, 0.022, 0.035, 0.86); UI.full(bg); root.add_child(bg); var h := UI.hbox(24); _margin().add_child(h); var v := UI.vbox(7); v.custom_minimum_size.x = 250; h.add_child(v); v.add_child(UI.button("‹ Продолжить", close, 26, true, 60))
	for q: Array in TABS:
		var n: String = q[1]; if q[0] == "skills" and Game.points > 0: n += "  ★%d" % Game.points
		var b := UI.button(n, func() -> void: _tab(q[0]), 25, true, 58); if q[0] == t: b.add_theme_stylebox_override("normal", UI.box(Color(0.20, 0.18, 0.13, 0.95), Color(UI.GOLD, 0.9)))
		if q[0] == "save" and (Director.busy or Director._fight_on): b.disabled = true
		v.add_child(b)
	body = UI.panel(Color(0.035, 0.05, 0.075, 0.9), 28); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(body)
	match t:
		"quests": body.add_child(_quests())
		"map": body.add_child(_map())
		"bag": body.add_child(_bag())
		"skills": body.add_child(_skills())
		"people": body.add_child(_people())
		"save": body.add_child(_slots(true))
		"settings": body.add_child(_settings())
func _tab(t: String) -> void:
	if t == "exit": _ask("Выйти в главное меню? Прогресс будет сохранён." if not Director.busy else "Идёт сцена: она начнётся заново с последнего сохранения. Выйти?", func() -> void: close(); Director.to_menu())
	else: _show_pause(t)
func _quests() -> Control:
	var v := UI.vbox(10); var c := Game.cur(); v.add_child(UI.label("Глава %d. %s" % [c.chapter, StoryData.CHAPTERS[c.chapter]], 40, "title", UI.GOLD)); var o := Director.objective(); v.add_child(UI.label("◆ " + str(o.text), 28, "bold", UI.TXT, true)); v.add_child(UI.label("Место: " + StoryData.PLACES.get(c.loc, "—"), 23, "text", UI.DIM)); v.add_child(UI.line()); v.add_child(UI.label("Другие задания", 32, "title", UI.TXT))
	if Game.quests.is_empty(): v.add_child(UI.label("Поговорите с жителями: Павлом, Громовым, Ильмаром, Даном, Агатой.", 24, "ital", UI.DIM, true))
	for pass_ in 2: for k: String in Game.quests:
		var done: bool = Game.quests[k].done; if done != (pass_ == 1): continue
		var q: Dictionary = StoryData.QUESTS[k]; var t: String = q.name; if q.has("need") and not done: t += "  %d/%d" % [mini(Game.count(q.item) if q.has("item") else int(Game.quests[k].stage), q.need), q.need]
		v.add_child(UI.label(("✓ " if done else "◇ ") + t, 26, "bold", UI.DIM if done else UI.TXT)); if not done: v.add_child(UI.label(q.text, 22, "text", UI.DIM, true))
	return UI.scroll(v)
func _map() -> Control:
	var v := UI.vbox(8); var m := MapView.new(); v.add_child(m); var l := UI.label("Нажмите на посещённое место, чтобы перейти туда. ◆ — цель сюжета.", 22, "ital", UI.DIM); v.add_child(l)
	m.chosen.connect(func(id: String) -> void:
		if Director.busy or Director._fight_on: l.text = "Сейчас нельзя: идёт сцена или бой."
		elif not Game.visited.has(id): l.text = "Сюда нужно сначала дойти самой."
		elif id == Director.loc().id: l.text = "Вы уже здесь: %s." % StoryData.PLACES[id]
		else: _ask("Перейти: %s?" % StoryData.PLACES[id], func() -> void: close(); Director.fast_travel(id))); return v
func _bag() -> Control:
	var v := UI.vbox(10); v.add_child(UI.label("Сумка", 40, "title", UI.GOLD)); v.add_child(UI.label("Здоровье %d / %d" % [int(Game.hp), int(Game.max_hp())], 23, "text", UI.DIM)); if Game.inv.is_empty(): v.add_child(UI.label("Пока пусто.", 26, "ital", UI.DIM))
	for id: String in Game.inv:
		var it: Dictionary = StoryData.ITEMS[id]; var h := UI.hbox(18); var ic := UI.label(it.icon, 44, "icon", UI.GOLD); ic.custom_minimum_size.x = 60; ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(ic); var t := UI.vbox(0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_child(UI.label("%s%s" % [it.name, "  ×%d" % Game.count(id) if Game.count(id) > 1 else ""], 27, "bold")); t.add_child(UI.label(it.text, 21, "text", UI.DIM, true)); h.add_child(t)
		if it.has("heal"): var b := UI.button("Выпить" if id == "tea" else "Съесть", func() -> void: Game.use_item(id); _show_pause("bag"), 24, false, 56); b.custom_minimum_size.x = 150; b.disabled = Game.hp >= Game.max_hp(); h.add_child(b)
		if id == "page": var b := UI.button("Читать", _read_pages, 24, false, 56); b.custom_minimum_size.x = 150; h.add_child(b)
		v.add_child(h)
	return UI.scroll(v)
func _read_pages() -> void:
	for c in body.get_children(): c.queue_free()
	var v := UI.vbox(14); v.add_child(UI.label("Голос Морены", 40, "title", UI.GOLD)); for i in mini(Game.count("page"), Director.PAGES.size()): v.add_child(UI.label(Director.PAGES[i], 27, "ital", UI.TXT, true)); v.add_child(UI.line())
	body.add_child(UI.scroll(v))
func _skills() -> Control:
	var v := UI.vbox(12); v.add_child(UI.label("Навыки", 40, "title", UI.GOLD)); v.add_child(UI.label("Уровень %d · опыт %d · очки озарения: %d" % [Game.level, Game.xp, Game.points], 24, "text", UI.DIM)); var g := UI.hbox(14); v.add_child(g)
	for q: Array in [["Сердце", ["vital", "ward", "drain"]], ["Клинок", ["blade", "crit", "agile"]], ["Свет", ["light2", "light3", "shadow"]]]:
		var c := UI.vbox(10); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.add_child(UI.label(q[0], 30, "title", UI.ICE))
		for k: String in q[1]:
			var s: Dictionary = StoryData.SKILLS[k]; var own := Game.has_skill(k); var can: bool = not own and Game.points > 0 and (s.need == "" or Game.has_skill(s.need)); var b := UI.button(("✓ " if own else "") + s.name + "\n" + s.text, func() -> void: Game.points -= 1; Game.skills[k] = true; Sound.sfx("level"); Game.hp = minf(Game.hp + (35.0 if k == "vital" else 0.0), Game.max_hp()); _show_pause("skills"), 22, true, 104); b.disabled = not can; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if own: b.add_theme_stylebox_override("disabled", UI.box(Color(0.20, 0.18, 0.13, 0.95), Color(UI.GOLD, 0.8))); b.add_theme_color_override("font_disabled_color", UI.TXT)
			c.add_child(b)
		g.add_child(c)
	return UI.scroll(v)
func _people() -> Control:
	var v := UI.vbox(12); v.add_child(UI.label("Герои", 40, "title", UI.GOLD))
	for k: String in BIO:
		var met: bool = k == "rita" or (k == "tihon" and Game.stage > 3) or (k == "ilmar" and Game.stage > 5) or (k in ["dan", "gromov"] and Game.stage > 6) or (k == "kassia" and Game.stage > 11) or (k == "severin" and Game.stage > 12) or (k == "agata" and Game.stage > 13)
		if not met: continue
		var r := int(Game.rel.get(k, 0)); var h := UI.hbox(12); h.add_child(UI.label(BIO[k][0], 28, "bold", DialogueUI.COL.get(k, UI.TXT))); var hearts := clampi(ceili(r / 3.0), 0, 6); h.add_child(UI.label("♥".repeat(hearts) + "♡".repeat(6 - hearts) if r >= 0 else "неприязнь", 26, "icon", UI.BLOOD)); v.add_child(h); v.add_child(UI.label(BIO[k][1], 22, "text", UI.DIM, true))
	return UI.scroll(v)
func back() -> void:
	if mode == "pause": close()
	elif mode == "main": if tab != "": open_main("")
	elif HUD.instance._exam: HUD.instance.close_exam()
	else: pause("quests")
