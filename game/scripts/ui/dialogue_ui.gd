class_name DialogueUI
extends CanvasLayer
## Реплики с озвучкой, выбор ответа, пропуск сцены до следующего выбора.
const COL := {vera = Color("#bfe0f2"), think = Color("#9fb6c6"), ilmar = Color("#a9b8f0"), dan = Color("#e0a56c"), rita = Color("#e8a08a"), severin = Color("#c9d6e8"), kassia = Color("#e06a72"), agata = Color("#c8b48a"), mistress = Color("#7fd0e8"), tihon = Color("#b8b8a0"), gromov = Color("#93a8c0"), pavel = Color("#d9b77c"),
	neira = Color("#8ad0ff"), nulla = Color("#ff7ac8"), proc = Color("#ff7a8a"), king = Color("#9affc8"), root = Color("#9affa0"), zero = Color("#ff8ae0"), icel = Color("#a8e8ff"), laval = Color("#ffa04a"), sun = Color("#ffd86a"), bran = Color("#e8c08a"), yara = Color("#9ae0b0"), kai = Color("#c0a0ff"), orvin = Color("#ffb07a"), astra = Color("#8ab0ff"), eon = Color("#d0a0ff")}
var auto := false
var skipping := false
var _root: Control
var _name: Label
var _text: Label
var _next: Label
var _list: VBoxContainer
var _skip: Button
var _hist: Array = []
var _tap := false
var _pick := -1
var _bt: ColorRect
var _bb: ColorRect
var _box: Control

func _ready() -> void:
	layer = 8; process_mode = Node.PROCESS_MODE_ALWAYS; _root = Control.new(); UI.full(_root); add_child(_root); _root.gui_input.connect(_on_tap)
	_bt = ColorRect.new(); _bb = ColorRect.new(); for c in [_bt, _bb]: c.color = Color(0, 0, 0, 1); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(c)
	var gt := TextureRect.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.01, 0.015, 0.025, 0)); gr.set_color(1, Color(0.01, 0.015, 0.025, 0.92)); g.gradient = gr; g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 0.75); gt.texture = g; gt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gt.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box = gt; _root.add_child(gt)
	_name = UI.label("", 34, "title", UI.GOLD); _text = UI.label("", 30, "text", UI.TXT, true); _next = UI.label("▾", 28, "icon", UI.GOLD); for l in [_name, _text, _next]: gt.add_child(UI.shadow(l))
	_list = UI.vbox(12); _root.add_child(_list); _list.alignment = BoxContainer.ALIGNMENT_END; _skip = UI.button("Пропустить  »", func() -> void: skipping = true; _tap = true, 22, false, 52); _root.add_child(_skip); get_viewport().size_changed.connect(_layout); _layout(); _root.visible = false
func _layout() -> void:
	var s := get_viewport().get_visible_rect().size; var m := UI.safe(get_viewport()); var bar := s.y * 0.055; _bt.position = Vector2.ZERO; _bt.size = Vector2(s.x, bar); _bb.position = Vector2(0, s.y - bar); _bb.size = Vector2(s.x, bar)
	_box.position = Vector2(0, s.y - 250); _box.size = Vector2(s.x, 250); var w := minf(1180.0, s.x - m.x - m.z - 160); var x := (s.x - w) / 2; _name.position = Vector2(x, 62); _text.position = Vector2(x, 106); _text.size = Vector2(w, 110); _next.position = Vector2(x + w + 14, 170)
	_list.position = Vector2(s.x - m.z - 780, bar + 60); _list.size = Vector2(760, s.y - 250 - bar - 40); _skip.position = Vector2(s.x - m.z - 210, bar + 8); _skip.size = Vector2(200, 52)
func begin() -> void: _root.visible = true; skipping = false; _box.visible = false; _skip.visible = true; for c in _list.get_children(): c.queue_free()
func finish() -> void: _root.visible = false; skipping = false; Sound.hush()
func close() -> void: finish(); _tap = true; _pick = 0
func _on_tap(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _tap = true
func _unhandled_input(e: InputEvent) -> void: if _root.visible and e.is_action_pressed("ui_accept"): _tap = true

func say(who: String, t: String) -> void:
	if skipping or auto: return
	_box.visible = true; _name.text = StoryData.NAMES.get(who, who); _name.add_theme_color_override("font_color", COL.get(who, UI.TXT)); var it := who in ["note", "think"]; _text.add_theme_font_override("font", UI.font("ital" if it else "text")); _text.add_theme_font_size_override("font_size", (36 if it else 30) + (5 if Settings.subtitles_big else 0)); _text.add_theme_color_override("font_color", Color("#cfdae4") if it else UI.TXT)
	_text.text = t; _text.visible_characters = 0; _next.visible = false; _tap = false; var dur := Sound.speak(who, t); var el := 0.0; var n := t.length(); var cps := clampf(n / maxf(dur - 0.3, 0.1), 28.0, 60.0) if dur > 0.0 else 46.0
	while _text.visible_characters < n and not _tap: await get_tree().process_frame; el += get_process_delta_time(); _text.visible_characters = int(el * cps)
	_text.visible_characters = -1; _tap = false; _next.visible = true; var hold := maxf(dur - el + 0.7, 1.6 + n * 0.045 if dur <= 0.0 else 0.0) ; var g := 0.0
	while not _tap:
		await get_tree().process_frame; g += get_process_delta_time(); _next.modulate.a = 0.5 + 0.5 * sin(g * 4.0)
		if dur > 0.0 and g > hold: break
	Sound.hush()

func choose(opts: Array) -> int:
	skipping = false; _skip.visible = false; _next.visible = false; _pick = -1; for c in _list.get_children(): c.queue_free()
	for i in opts.size():
		var b := UI.button(opts[i], func() -> void: _pick = i, 27, true, 68); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size.x = 760; b.modulate.a = 0.0; _list.add_child(b); b.create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
	while _pick < 0: await get_tree().process_frame
	for c in _list.get_children(): c.queue_free()
	_skip.visible = true; return _pick
