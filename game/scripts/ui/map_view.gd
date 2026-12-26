class_name MapView
extends Control
## Рисованная карта Мглинска и окрестностей; нажатие на посещённое место — быстрый переход.
signal chosen(id: String)
func _ready() -> void: custom_minimum_size = Vector2(700, 430); size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_EXPAND_FILL
func pt(id: String) -> Vector2: return StoryData.MAP_POS[id] * size
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a1e22")); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 46: # горы и лес
		var p := Vector2(r.randf() * size.x, r.randf_range(0.02, 0.16) * size.y); var s := r.randf_range(14, 34); draw_polyline(PackedVector2Array([p + Vector2(-s, s), p, p + Vector2(s, s)]), Color("#4a5560"), 2.0, true); draw_line(p, p + Vector2(s * 0.25, s * 0.7), Color("#3a434c"), 2.0, true)
	for i in 170:
		var p := Vector2(r.randf_range(0.02, 0.36) * size.x, r.randf_range(0.18, 0.95) * size.y); var s := r.randf_range(6, 11); draw_polyline(PackedVector2Array([p + Vector2(-s * 0.6, s), p + Vector2(0, -s), p + Vector2(s * 0.6, s)]), Color("#34463f"), 1.6, true)
	var riv := PackedVector2Array(); for i in 24: riv.append(Vector2((0.40 + 0.03 * sin(i * 0.6)) * size.x - i * 2.0, i / 23.0 * size.y))
	draw_polyline(riv, Color("#3f6478"), 5.0, true)
	for i in 26: draw_rect(Rect2(pt("town") + Vector2(r.randf_range(-130, 130), r.randf_range(-46, 60)), Vector2(12, 9)), Color("#5a5048"))
	for a: String in StoryData.LINKS: for b: String in StoryData.LINKS[a]: if a < b: draw_dashed_line(pt(a), pt(b), Color("#8a7a5c"), 2.0, 8.0)
	var here := Director.loc().id if Director.loc() else ""; var goals: Array = []; var c := Game.cur()
	if c.kind == "collect": for q: Dictionary in c.points: if not Game.flags.has("pt_" + q.scene): goals.append(q.loc)
	if c.kind != "collect": goals.append(c.loc)
	for id: String in StoryData.PLACES:
		var p := pt(id); var known := Game.visited.has(id); var col := UI.TXT if known else Color(UI.DIM, 0.6); draw_circle(p, 13, Color(0.03, 0.04, 0.06)); draw_arc(p, 13, 0, TAU, 32, col, 2.0, true)
		if id == here: draw_circle(p, 8, UI.ICE)
		if id in goals: draw_arc(p, 20, 0, TAU, 32, UI.GOLD, 3.0, true); draw_string(UI.font("icon"), p + Vector2(-7, -24), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.GOLD)
		var t: String = StoryData.PLACES[id] if known or id in goals else "???"; var w := UI.font("ital").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x; var tp := Vector2(clampf(p.x - w / 2, 6, size.x - w - 6), p.y + 36); draw_string_outline(UI.font("ital"), tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 6, Color("#1a1e22")); draw_string(UI.font("ital"), tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, col)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed: for id: String in StoryData.PLACES: if e.position.distance_to(pt(id)) < 38: chosen.emit(id)
