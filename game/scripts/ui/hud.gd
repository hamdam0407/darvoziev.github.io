class_name HUD
extends CanvasLayer
## Игровой экран: полосы, цель, подсказки, уведомления, затемнения и титры.
static var instance: HUD
var pad: TouchPad
var root: Control
var play := false
var _fade: ColorRect
var _hurt: TextureRect
var _bars: HudBars
var _toasts: VBoxContainer
var _msg: Label
var _msg_t := 0.0
var _goal: Label
var _place: Label
var _title: VBoxContainer
var _over: Control
var _load: Label
var _exam: Control
var _boss_e := ""
var _tick := 0.0
var _ft: Tween
var stick: Vector2:
	get: return pad.stick if pad and pad.on else Vector2.ZERO

func _enter_tree() -> void: instance = self
func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(root); add_child(root)
	_hurt = TextureRect.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.6, 0.05, 0.04, 0)); gr.set_color(1, Color(0.6, 0.05, 0.04, 0.85)); gr.set_offset(0, 0.45); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.05, 0.5); g.width = 128; g.height = 128; _hurt.texture = g; _hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _hurt.modulate.a = 0.0; _hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_hurt); root.add_child(_hurt)
	_bars = HudBars.new(); root.add_child(_bars); pad = TouchPad.new(); root.add_child(pad); pad.pressed.connect(_on_pad)
	_goal = UI.shadow(UI.label("", 23, "text", UI.TXT)); root.add_child(_goal); _toasts = UI.vbox(6); root.add_child(_toasts)
	_msg = UI.shadow(UI.label("", 26, "text", UI.TXT)); _msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(_msg); _place = UI.shadow(UI.label("", 44, "title", UI.TXT)); _place.modulate.a = 0.0; _place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(_place)
	_fade = ColorRect.new(); _fade.color = Color(0.012, 0.018, 0.028); _fade.modulate.a = 1.0; _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_fade)
	var top := CanvasLayer.new(); top.layer = 20; add_child(top); top.add_child(_fade); _load = UI.label("", 30, "ital", UI.DIM); top.add_child(_load); _over = Control.new(); _over.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_over); top.add_child(_over)
	Game.toast.connect(_toast); Game.hp_changed.connect(func() -> void: _bars.queue_redraw()); Game.quest_updated.connect(func(_i: String) -> void: refresh()); get_viewport().size_changed.connect(_layout); _layout(); set_play(false)
func _layout() -> void:
	var s := get_viewport().get_visible_rect().size; var m := UI.safe(get_viewport()); _bars.position = Vector2(m.x, m.y); _goal.position = Vector2(m.x, m.y + 62); _toasts.position = Vector2(m.x, m.y + 112)
	_msg.position = Vector2(0, s.y * 0.72); _msg.size.x = s.x; _place.position = Vector2(0, s.y * 0.2); _place.size.x = s.x; _load.position = Vector2(m.x + 20, s.y - m.w - 64)
func set_play(v: bool) -> void: play = v; root.visible = v; pad.enable(v)
func _process(d: float) -> void:
	_msg_t -= d; _msg.modulate.a = clampf(_msg_t, 0.0, 1.0); _hurt.modulate.a = move_toward(_hurt.modulate.a, 0.35 if Game.in_game and Game.hp < Game.max_hp() * 0.25 else 0.0, d * 1.4)
	if not play or Director.pl() == null: return
	var p := Director.pl(); var b := pad.btn; var foe := Director.loc().nearest_enemy(p.global_position, 13.0); var fight: bool = p.in_combat() or foe != null
	var sig := str(b); b.attack.show = p.armed(); b.dodge.show = p.armed(); b.light.show = Game.flags.get("light", false); b.light.cd = snappedf(p.light_cd / 9.0, 0.02); b.dodge.cd = 0.0
	var food := Game.count("tea") + (Game.count("herb") if Game.count("tea") == 0 else 0); b.heal.show = food > 0 and Game.hp < Game.max_hp() - 5; b.heal.n = food
	var n := p.near if is_instance_valid(p.near) and not fight else null; b.interact.show = n != null; b.interact.text = str(n.call("interact_text")) if n else ""; if n: b.interact.icon = "❝" if n is NPC else ("➜" if n is Interactable and n.kind == "portal" else "✦")
	if str(b) != sig: pad.queue_redraw()
	_tick -= d
	if _tick < 0.0: _tick = 0.25; refresh()
	_bars.stam = p.stamina; _bars.queue_redraw()
func refresh() -> void:
	if not play or Director.loc() == null or Director.pl() == null: return
	var o := Director.objective(); _goal.text = "◆ " + str(o.text); _bars.goal = o.pos
func _on_pad(id: String) -> void:
	var p := Director.pl(); if p == null: return
	match id:
		"attack": p.attack()
		"dodge": p.dodge()
		"light": p.light()
		"interact": p.interact()
		"heal": if not Game.use_item("tea"): Game.use_item("herb")
		"pause": Director.main.menu.pause("quests")
		"map": Director.main.menu.pause("map")
		"bag": Director.main.menu.pause("bag")
func message(t: String) -> void: _msg.text = t; _msg_t = 3.0
func flash_hurt() -> void: _hurt.modulate.a = 0.9
func place(t: String) -> void: _place.text = t; var tw := create_tween(); tw.tween_property(_place, "modulate:a", 1.0, 0.8); tw.tween_interval(1.4); tw.tween_property(_place, "modulate:a", 0.0, 1.0)
func boss(id: String) -> void: _bars.boss = id; _bars.queue_redraw()
func _toast(t: String, icon: String) -> void:
	if not Game.in_game: return
	var h := UI.panel(Color(0.035, 0.05, 0.075, 0.72), 12); var l := UI.label({xp = "✧", level = "★", item = "✦", quest = "❧", heart_up = "♥", heart_down = "♡"}.get(icon, "•") + "  " + t, 22, "text", UI.GOLD if icon in ["level", "quest"] else UI.TXT); h.add_child(l); h.modulate.a = 0.0; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; _toasts.add_child(h)
	while _toasts.get_child_count() > 5: _toasts.get_child(0).free()
	var tw := h.create_tween(); tw.tween_property(h, "modulate:a", 1.0, 0.25); tw.tween_interval(3.4); tw.tween_property(h, "modulate:a", 0.0, 0.5); tw.tween_callback(h.queue_free)

# --- затемнение, титры, карточки
func dark() -> bool: return _fade.modulate.a > 0.5
func fade(a: float, t: float) -> void:
	if _ft: _ft.kill()
	if t <= 0.0: _fade.modulate.a = a; return
	_ft = create_tween(); _ft.tween_property(_fade, "modulate:a", a, t); await get_tree().create_timer(t + 0.02, true, false, true).timeout
func loading(t: String) -> void: _load.text = t + "…" if t != "" else ""
func no_title() -> void: if is_instance_valid(_title): _title.queue_free(); _title = null
func title(a: String, b: String) -> void:
	no_title(); var v := UI.vbox(2); _title = v; UI.full(v); v.alignment = BoxContainer.ALIGNMENT_CENTER; var l1 := UI.shadow(UI.label(a, 32, "ital", UI.GOLD)); var l2 := UI.shadow(UI.label(b, 84, "title", UI.TXT)); for l in [l1, l2]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.modulate.a = 0.0; _over.add_child(v); var tw := v.create_tween(); tw.tween_property(v, "modulate:a", 1.0, 1.2); tw.tween_interval(2.0); tw.tween_property(v, "modulate:a", 0.0, 1.0); tw.tween_callback(v.queue_free)
var _tap := false
func _unhandled_input(e: InputEvent) -> void: if (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"): _tap = true
func _tap_wait(t: float) -> void:
	_tap = false; while t > 0.0 and not _tap and not Director.dlg().auto: await get_tree().process_frame; t -= get_process_delta_time()
func card(t: String) -> void:
	await fade(1.0, 0.4); var l := UI.label(t, 46, "ital", UI.TXT); UI.full(l); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.modulate.a = 0.0; _over.add_child(l); create_tween().tween_property(l, "modulate:a", 1.0, 0.7); await _tap_wait(2.6); await create_tween().tween_property(l, "modulate:a", 0.0, 0.5).finished; l.queue_free()
func death() -> void:
	await fade(1.0, 0.8)
	if Director.dlg().auto: return
	var c := CenterContainer.new(); UI.full(c); var v := UI.vbox(18); c.add_child(v); var l := UI.label("Мгла сомкнулась", 58, "title", UI.ICE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var h := UI.label("Уклоняйтесь, когда у врага вспыхивает рука. Чай и лунник лечат в бою.", 24, "text", UI.DIM); v.add_child(h); var st := [false]; var b := UI.button("Встать и продолжить", func() -> void: st[0] = true, 30, false); v.add_child(b); _over.add_child(c)
	while not st[0] and is_instance_valid(c): await get_tree().process_frame
	c.queue_free()
func examine(t: String, text: String) -> void:
	close_exam(); if Director.dlg().auto: return
	get_tree().paused = true; _exam = Control.new(); UI.full(_exam); _over.add_child(_exam); var bg := ColorRect.new(); bg.color = Color(0, 0, 0, 0.45); UI.full(bg); _exam.add_child(bg); var c := CenterContainer.new(); UI.full(c); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _exam.add_child(c); var p := UI.panel(Color(0.05, 0.065, 0.09, 0.96), 34); p.custom_minimum_size.x = 820; c.add_child(p); var v := UI.vbox(14); p.add_child(v); v.add_child(UI.label(t, 38, "title", UI.GOLD)); v.add_child(UI.line()); v.add_child(UI.label(text, 28, "ital", UI.TXT, true)); v.add_child(UI.button("Закрыть", close_exam, 26, false))
func close_exam() -> void: if is_instance_valid(_exam): _exam.queue_free(); _exam = null; get_tree().paused = false
func ending(n: String, text: String, cards: Array) -> void:
	var c := Control.new(); UI.full(c); _over.add_child(c); var sh := ColorRect.new(); sh.color = Color(0, 0, 0, 0.35); UI.full(sh); c.add_child(sh); var v := UI.vbox(18); UI.full(v); v.offset_left = 220; v.offset_right = -220; v.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(v)
	var seq: Array = [["Концовка", n, text]]; for q: String in cards: seq.append(["", "", q])
	seq.append(["", "Иней и пепел", "Спасибо за игру.\nСцены, тексты и музыка созданы для этой истории.\nMakeHuman · CMU Mocap · Fox (PixelMannen, tomkranis) · Supertonic 3 · Godot Engine"])
	for q: Array in seq:
		for k in v.get_children(): k.queue_free()
		v.modulate.a = 0.0
		if q[0] != "": v.add_child(UI.label(q[0], 28, "ital", UI.GOLD))
		if q[1] != "": v.add_child(UI.label(q[1], 78, "title", UI.TXT))
		v.add_child(UI.label(q[2], 32, "ital", UI.TXT, true)); for k in v.get_children(): if k is Label: k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UI.shadow(k)
		await create_tween().tween_property(v, "modulate:a", 1.0, 0.1 if Director.dlg().auto else 1.0).finished; await _tap_wait(5.0 + str(q[2]).length() * 0.05); await create_tween().tween_property(v, "modulate:a", 0.0, 0.1 if Director.dlg().auto else 0.6).finished
	await fade(1.0, 0.8); c.queue_free()
