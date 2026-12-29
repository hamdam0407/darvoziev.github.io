extends Node
## Настройки графики, звука и управления (user://settings.cfg).
signal changed
const PATH := "user://settings.cfg"
const QUALITY_NAMES := ["Низкая", "Средняя", "Высокая"]
var quality := 1
const STEPS := 4
var auto := true       ## автокачество (см. perf.gd)
var step := 0          ## на сколько ступеней качество сейчас понижено
var show_fps := true
var ver := 0
var fps := 60
var music := 0.7
var sfx := 0.9
var voice := 1.0
var sens := 1.0
var invert_y := false
var subtitles_big := false
var vibration := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "SFX", "Voice", "Ambience"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k: String in _keys(): set(k, c.get_value("s", k, get(k)))
	else:
		quality = _guess_quality()
	if ver < 3: ver = 3; fps = 60   # раньше стоял предел 30 кадров; теперь за плавностью следит автокачество
	apply()

func _keys() -> Array: return ["quality", "auto", "step", "show_fps", "ver", "fps", "music", "sfx", "voice", "sens", "invert_y", "subtitles_big", "vibration"]

func _guess_quality() -> int:
	if not OS.has_feature("mobile"): return 2
	var g := RenderingServer.get_video_adapter_name().to_lower()
	var n := int(g) if g.is_valid_int() else 0
	for t in g.split(" "): if t.is_valid_int(): n = int(t)
	if g.contains("adreno"): return 2 if n >= 730 else (1 if n >= 618 else 0)
	if g.contains("mali"): return 1 if g.contains("g7") or g.contains("g6") else 0
	return 1

func save() -> void:
	var c := ConfigFile.new()
	for k: String in _keys(): c.set_value("s", k, get(k))
	c.save(PATH)

func apply() -> void:
	Engine.max_fps = fps
	for p: Array in [["Music", music], ["SFX", sfx], ["Voice", voice], ["Ambience", sfx]]:
		var i := AudioServer.get_bus_index(p[0]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(p[1], 0.0001))); AudioServer.set_bus_mute(i, p[1] < 0.01)
	var v := get_viewport()
	if not auto: step = 0
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][maxi(quality - step, 0)]
	v.scaling_3d_scale = maxf([0.6, 0.8, 1.0][quality] * [1.0, 0.88, 0.78, 0.7, 0.62][step], 0.45)
	v.mesh_lod_threshold = [4.0, 2.0, 1.0][quality] * (1.0 + step * 0.5)
	v.positional_shadow_atlas_size = [0, 1024, 2048][quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][quality])
	changed.emit()

## Доля растительности и частиц для текущего качества.
func density() -> float: return [0.4, 0.7, 1.0][quality]
func far() -> float: return [70.0, 110.0, 170.0][quality] * [1.0, 0.9, 0.75, 0.6, 0.5][step]
func shadow_dist() -> float: return [22.0, 34.0, 55.0][quality] * [1.0, 0.85, 0.65, 0.5, 0.4][step]
func glow() -> bool: return quality - step > 0
func mirror() -> bool: return quality > 0 and step < 3 and get_viewport().get_visible_rect().size.x > 0
func set_step(n: int) -> void: step = clampi(n, 0, STEPS); apply(); save()
func buzz(ms: int) -> void:
	if vibration and OS.has_feature("mobile"): Input.vibrate_handheld(ms)
