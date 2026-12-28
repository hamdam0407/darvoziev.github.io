extends Node
## Снимки мира и проверка доступности меток: res://dev/world_shot.tscn -- мир погода out.png [нет_кадров]
func _ready() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var l: Location = load("res://scenes/locations/%s.tscn" % a[0]).instantiate(); add_child(l); l.begin(a[1]); var c := Camera3D.new(); c.far = 420; c.fov = 58; add_child(c); c.current = true
	for i in 4: await get_tree().physics_frame
	var map := get_viewport().find_world_3d().navigation_map; var st: Vector3 = l.marker("start").global_position; var bad: Array = []
	for m: Node3D in l.get_node("Markers").get_children():
		var ph := NavigationServer3D.map_get_path(map, st, m.global_position, true); var e := ph[-1].distance_to(m.global_position) if ph.size() > 0 else 99.0
		if e > 1.1: bad.append("%s %.1f" % [m.name, e])
	print(a[0], " недоступны: ", bad)
	if a.size() < 4 and DisplayServer.get_name() != "headless":
		var im := Image.create(1600, 1440, false, Image.FORMAT_RGB8); var n := 0
		for v: Array in [["start", "a", 5.0, 2.2], ["a", "boss", 11.0, 2.8], ["b", "a", 8.0, 2.6], ["boss", "a", 12.0, 5.5]] if a[0] != "w_hub" else [["cam", "start", 0.0, 1.7], ["start", "cam", 11.0, 4.0], ["start", "cam", 24.0, 12.0], ["cam", "start", 22.0, 9.0]]:
			var p: Vector3 = l.marker(v[0]).global_position; var t: Vector3 = l.marker(v[1]).global_position; var d := (p - t).normalized() if p != t else Vector3.BACK; c.global_position = p + d * float(v[2]) * (1.0 if not l.indoor else 0.6) + Vector3.UP * float(v[3]); c.look_at(t + Vector3.UP * 1.4)
			for i in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; var g := get_viewport().get_texture().get_image(); g.convert(Image.FORMAT_RGB8); g.resize(800, 720); im.blit_rect(g, Rect2i(0, 0, 800, 720), Vector2i((n % 2) * 800, (n / 2) * 720)); n += 1
		im.save_png(a[2])
	get_tree().quit()
