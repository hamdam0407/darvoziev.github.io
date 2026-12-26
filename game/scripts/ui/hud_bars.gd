class_name HudBars
extends Control
## Полосы здоровья и сил, метка цели, полоса босса.
var stam := 100.0
var goal: Variant = null
var boss := ""
var _hp := 1.0
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func _process(d: float) -> void: _hp = lerpf(_hp, Game.hp / Game.max_hp(), 1.0 - exp(-6.0 * d))
func _bar(p: Vector2, w: float, h: float, v: float, c: Color, ghost := -1.0) -> void:
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(0.02, 0.03, 0.05, 0.7)); if ghost > v: draw_rect(Rect2(p, Vector2(w * ghost, h)), Color(1, 0.9, 0.8, 0.55))
	draw_rect(Rect2(p, Vector2(w * clampf(v, 0, 1), h)), c); draw_rect(Rect2(p, Vector2(w * clampf(v, 0, 1), h * 0.4)), Color(1, 1, 1, 0.14)); draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(UI.ICE, 0.35), false, 1.0)
func _draw() -> void:
	draw_circle(Vector2(26, 26), 24, Color(0.03, 0.05, 0.08, 0.75)); draw_arc(Vector2(26, 26), 24, 0, TAU, 40, Color(UI.GOLD, 0.8), 2.0, true); draw_string(UI.font("bold"), Vector2(2, 35), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 48, 26, UI.TXT)
	var next: float = Game.LEVEL_XP[mini(Game.level, 10)]; var pv: float = Game.LEVEL_XP[Game.level - 1]; if next > pv: draw_arc(Vector2(26, 26), 28, -PI / 2, -PI / 2 + TAU * clampf((Game.xp - pv) / (next - pv), 0, 1), 40, UI.GOLD, 3.0, true)
	_bar(Vector2(64, 9), 270, 16, Game.hp / Game.max_hp(), UI.BLOOD, _hp); _bar(Vector2(64, 34), 210, 8, stam / 100.0, Color("#7fb8c9"))
	var vs := get_viewport_rect().size
	if boss != "" and Director.loc():
		for e: Enemy in Director.loc().enemies():
			if e.kind == boss: var w := 560.0; var o := Vector2(vs.x / 2 - w / 2, 48) - position; _bar(o, w, 14, e.hp / e.max_hp, Color("#6fa9c9") if boss == "mistress" else UI.BLOOD); draw_string(UI.font("title"), o + Vector2(0, -10), e.k.name, HORIZONTAL_ALIGNMENT_CENTER, w, 30, UI.TXT); for i: float in [0.33, 0.66]: draw_line(o + Vector2(w * i, 0), o + Vector2(w * i, 14), Color(0, 0, 0, 0.6), 2.0)
	var cam := get_viewport().get_camera_3d()
	if goal is Vector3 and cam and Director.pl():
		var g: Vector3 = goal; var dist := g.distance_to(Director.pl().global_position); if dist < 2.6: return
		var c := vs / 2.0; var p := cam.unproject_position(g); var back := cam.is_position_behind(g); if back: p = c + (c - p).normalized() * 9999.0 if p != c else c + Vector2(0, 9999)
		var lim := Rect2(Vector2(90, 110), vs - Vector2(180, 230)); var off := back or not lim.has_point(p)
		if off: var v := p - c; var k := minf(absf((lim.size.x / 2) / v.x) if absf(v.x) > 0.01 else 1e9, absf((lim.size.y / 2) / v.y) if absf(v.y) > 0.01 else 1e9); p = c + v * minf(k, 1.0)
		p -= position; var pts := PackedVector2Array([p + Vector2(0, -13), p + Vector2(9, 0), p + Vector2(0, 13), p + Vector2(-9, 0)]); draw_colored_polygon(pts, Color(UI.GOLD, 0.9)); pts.append(pts[0]); draw_polyline(pts, Color(0, 0, 0, 0.6), 2.0, true)
		if off: var v := (p + position - c).normalized(); var q := p + v * 30.0; draw_colored_polygon(PackedVector2Array([q + v * 10, q + v.orthogonal() * 7, q - v.orthogonal() * 7]), Color(UI.GOLD, 0.9))
		draw_string_outline(UI.font("bold"), p + Vector2(-40, 36), "%d м" % int(dist), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, 5, Color(0, 0, 0, 0.7)); draw_string(UI.font("bold"), p + Vector2(-40, 36), "%d м" % int(dist), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, UI.TXT)
