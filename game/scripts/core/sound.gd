extends Node
## Музыка с плавным переходом, слои окружения, эффекты и озвучка реплик.
var _m: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
var _amb := {}
var _pool: Array[AudioStreamPlayer] = []
var _voice: AudioStreamPlayer
var _cache := {}

var _mt: Array[Tween] = [null, null]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Music"; p.volume_db = -60; add_child(p); _m.append(p)
	for i in 10: var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _pool.append(p)
	_voice = AudioStreamPlayer.new(); _voice.bus = "Voice"; add_child(_voice)

func stream(path: String) -> AudioStream:
	if not _cache.has(path): _cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]

func music(n: String, fade := 2.5) -> void:
	if n == _track: return
	_track = n; var old := _m[_cur]; _cur = 1 - _cur; var p := _m[_cur]
	for t: Tween in _mt: if t and t.is_valid(): t.kill()
	_mt[0] = create_tween(); _mt[0].tween_property(old, "volume_db", -60.0, fade).finished.connect(old.stop)
	var s := stream("res://audio/music/%s.ogg" % n) if n != "" else null
	if s == null: return
	(s as AudioStreamOggVorbis).loop = true; p.volume_db = -60.0; p.stream = s; p.play(); _mt[1] = create_tween(); _mt[1].tween_property(p, "volume_db", -5.0, fade)

func ambience(layers: Dictionary) -> void:
	for k: String in _amb.keys():
		if not layers.has(k):
			var q: AudioStreamPlayer = _amb[k]; _amb.erase(k); create_tween().tween_property(q, "volume_db", -60.0, 1.5).finished.connect(q.queue_free)
	for k: String in layers:
		if not _amb.has(k):
			var s := stream("res://audio/ambience/%s.ogg" % k)
			if s == null: continue
			(s as AudioStreamOggVorbis).loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "Ambience"; p.volume_db = -60; add_child(p); p.play(randf() * s.get_length()); _amb[k] = p
		create_tween().tween_property(_amb[k], "volume_db", float(layers[k]), 1.5)

func _var(n: String) -> AudioStream:
	var a := []
	for i in range(1, 6):
		if ResourceLoader.exists("res://audio/sfx/%s_%d.ogg" % [n, i]): a.append("res://audio/sfx/%s_%d.ogg" % [n, i])
	return stream(a.pick_random()) if a.size() > 0 else stream("res://audio/sfx/%s.ogg" % n)

func sfx(n: String, db := 0.0, pitch := 1.0) -> void:
	var s := _var(n)
	if s == null: return
	for p in _pool:
		if not p.playing: p.stream = s; p.volume_db = db; p.pitch_scale = pitch * randf_range(0.95, 1.05); p.play(); return

func at(n: String, node: Node3D, db := 0.0, pitch := 1.0) -> void:
	var s := _var(n)
	if s == null or not node.is_inside_tree(): return
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = "SFX"; p.volume_db = db; p.pitch_scale = pitch * randf_range(0.93, 1.07); p.unit_size = 7.0; p.max_distance = 45.0
	node.get_tree().current_scene.add_child(p); p.global_position = node.global_position; p.play(); p.finished.connect(p.queue_free)

## Озвучка: имя файла — хэш «кто|текст» (см. tools/audio/voices.py)
static func voice_key(who: String, text: String) -> String: return (who + "|" + text).md5_text().substr(0, 12)
func speak(who: String, text: String) -> float:
	_voice.stop(); var s := stream("res://audio/voice/%s.ogg" % voice_key(who, text))
	if s == null: return 0.0
	_voice.stream = s; _voice.play(); return s.get_length()
func hush() -> void: _voice.stop()
func speaking() -> bool: return _voice.playing
