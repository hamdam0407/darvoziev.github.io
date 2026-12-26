extends Node
## Настройки графики, звука и управления (user://settings.cfg).
signal changed
const PATH := "user://settings.cfg"
const QUALITY_NAMES := ["Низкая", "Средняя", "Высокая"]
var quality := 1
var fps := 30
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
	apply()

func _keys() -> Array: return ["quality", "fps", "music", "sfx", "voice", "sens", "invert_y", "subtitles_big", "vibration"]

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
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	v.scaling_3d_scale = [0.6, 0.8, 1.0][quality]
	v.mesh_lod_threshold = [4.0, 2.0, 1.0][quality]
	v.positional_shadow_atlas_size = [0, 1024, 2048][quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][quality])
	changed.emit()

## Доля растительности и частиц для текущего качества.
func density() -> float: return [0.4, 0.7, 1.0][quality]
func far() -> float: return [70.0, 110.0, 170.0][quality]
func buzz(ms: int) -> void:
	if vibration and OS.has_feature("mobile"): Input.vibrate_handheld(ms)
