extends CanvasLayer
## Счётчик кадров и автокачество. Если игра идёт медленнее нужного, качество понижается по ступеням (Settings.step),
## при устойчивом запасе — осторожно возвращается. Ступени действуют сразу, без перезагрузки мира.
const WIN := 1.5            ## длина замера, с
var _lab: Label
var _t := 0.0
var _n := 0
var _last := 0
var _bad := 0
var _good := 0.0
var _hold := 12.0           ## сколько секунд запаса нужно, чтобы вернуть ступень; растёт после неудачной попытки
var _up_at := -999.0
var _clock := 0.0
var _sec := 0.0
var _sn := 0
var _hist: Array[int] = []
var fps := 0
var test := false

func _ready() -> void:
	layer = 120; process_mode = Node.PROCESS_MODE_ALWAYS; test = OS.get_cmdline_user_args().has("--test")
	_lab = Label.new(); _lab.mouse_filter = Control.MOUSE_FILTER_IGNORE; _lab.add_theme_font_size_override("font_size", 20); _lab.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8, 0.9)); _lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); _lab.add_theme_constant_override("outline_size", 5)
	_lab.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _lab.grow_vertical = Control.GROW_DIRECTION_BEGIN; _lab.position += Vector2(14, -6); add_child(_lab); Settings.changed.connect(_look); _look(); _last = Time.get_ticks_usec()
func _look() -> void: _lab.visible = Settings.show_fps

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec(); var d := (now - _last) / 1e6; _last = now
	if d > 1.2: _t = 0.0; _n = 0; _sec = 0.0; _sn = 0; return   # загрузка или возврат из фона — не замер
	_sec += d; _sn += 1
	if _sec >= 1.0:
		fps = roundi(_sn / _sec); _hist.append(fps); if _hist.size() > 10: _hist.pop_front()
		_sec = 0.0; _sn = 0
		if _lab.visible: _lab.text = "%d FPS · мин. %d · отрисовок %d%s" % [fps, _hist.min(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "" if Settings.step == 0 else " · автокачество −%d" % Settings.step]
	if test or not Settings.auto or get_tree().paused or Location.current == null: _t = 0.0; _n = 0; return
	_t += d; _n += 1
	if _t >= WIN: feed(_n / _t, _t); _t = 0.0; _n = 0

## Одно измерение: f — кадров в секунду за последние dt секунд
func feed(f: float, dt: float) -> void:
	_clock += dt; var cap := float(Settings.fps); var low := 45.0 if cap >= 60.0 else 27.0
	_bad = _bad + 1 if f < low else 0; _good = _good + dt if f > cap * 0.93 else 0.0
	if _bad >= 2 and Settings.step < Settings.STEPS:
		if _clock - _up_at < 25.0: _hold = minf(_hold * 3.0, 400.0)   # возврат не удался — дольше не пробуем
		_bad = 0; _good = 0.0; Settings.set_step(Settings.step + (2 if f < low * 0.6 and Settings.step < Settings.STEPS - 1 else 1))
	elif _good >= _hold and Settings.step > 0: _good = 0.0; _up_at = _clock; Settings.set_step(Settings.step - 1)
func reset() -> void: _bad = 0; _good = 0.0; _hold = 12.0; _up_at = -999.0; _clock = 0.0
