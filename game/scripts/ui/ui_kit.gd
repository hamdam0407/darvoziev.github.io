class_name UI
## Общий стиль интерфейса: шрифты, цвета, кнопки, панели.
const ICE := Color("#bfe0f2")
const GOLD := Color("#d9b77c")
const TXT := Color("#e8edf2")
const DIM := Color("#94a2b2")
const BLOOD := Color("#c2453f")
const DARK := Color(0.035, 0.05, 0.075, 0.88)
static var _f := {}
static func font(n := "text") -> Font:
	if not _f.has(n):
		var v := FontVariation.new(); v.base_font = load("res://ui/fonts/" + {text = "PTS55F.ttf", bold = "PTS75F.ttf", title = "EBGaramond12-Regular.otf", ital = "EBGaramond12-Italic.otf", icon = "DejaVuSans.ttf"}[n]); v.fallbacks = [load("res://ui/fonts/DejaVuSans.ttf")] as Array[Font]
		if n == "title": v.spacing_glyph = 2
		_f[n] = v
	return _f[n]
static func label(t: String, size := 26, f := "text", col := TXT, wrap := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(f)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func shadow(l: Label) -> Label: l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03, 0.85)); l.add_theme_constant_override("outline_size", 6); return l
static func box(col := DARK, border := Color(0.6, 0.75, 0.88, 0.22), r := 4, pad := 18, w := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.border_color = border; s.set_border_width_all(w); s.set_corner_radius_all(r); s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * 0.6; s.content_margin_bottom = pad * 0.6; return s
static func button(t: String, cb: Callable, size := 28, left := true, min_h := 64.0) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size.y = min_h; b.focus_mode = Control.FOCUS_NONE; b.alignment = HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_font_override("font", font("text")); b.add_theme_font_size_override("font_size", size)
	for q: Array in [["font_color", TXT], ["font_hover_color", Color.WHITE], ["font_pressed_color", GOLD], ["font_disabled_color", Color(DIM, 0.45)]]: b.add_theme_color_override(q[0], q[1])
	b.add_theme_stylebox_override("normal", box(Color(0.06, 0.085, 0.12, 0.78))); b.add_theme_stylebox_override("hover", box(Color(0.10, 0.14, 0.19, 0.86), Color(ICE, 0.5))); b.add_theme_stylebox_override("pressed", box(Color(0.14, 0.17, 0.20, 0.94), Color(GOLD, 0.9))); b.add_theme_stylebox_override("disabled", box(Color(0.05, 0.06, 0.08, 0.5), Color(1, 1, 1, 0.06))); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: Sound.sfx("ui", -8.0); cb.call()); return b
static func panel(col := DARK, pad := 24) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(col, Color(0.6, 0.75, 0.88, 0.2), 6, pad)); return p
static func vbox(sep := 10) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 10) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func scroll(c: Control) -> ScrollContainer: var s := ScrollContainer.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.scroll_deadzone = 12; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(c); return s
static func line() -> ColorRect: var c := ColorRect.new(); c.color = Color(GOLD, 0.35); c.custom_minimum_size.y = 1; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
## Отступы под вырез камеры и скруглённые углы (в координатах интерфейса)
static func safe(v: Viewport) -> Vector4:
	var m := Vector4(24, 16, 24, 16); if not OS.has_feature("mobile"): return m
	var w := Vector2(DisplayServer.window_get_size()); var r := DisplayServer.get_display_safe_area(); var k := v.get_visible_rect().size.x / maxf(1.0, w.x)
	return Vector4(maxf(m.x, r.position.x * k + 8), maxf(m.y, r.position.y * k), maxf(m.z, (w.x - r.end.x) * k + 8), maxf(m.w, (w.y - r.end.y) * k))
