class_name RiftPad
extends TouchPad
## Сенсорное управление Разлома: удары, блок (удержание), уклонение, прыжок, четыре способности.
var col := UI.ICE
func layout() -> void:
	var s := size; var m := UI.safe(get_viewport()); var r := s.x - m.z; var b := s.y - m.w; _home = Vector2(m.x + 150, b - 140)
	var defs := {attack = [Vector2(r - 104, b - 104), 66.0, "⚔"], heavy = [Vector2(r - 240, b - 64), 47.0, "✸"], dodge = [Vector2(r - 62, b - 226), 44.0, "»"], jump = [Vector2(r - 352, b - 56), 42.0, "⤒"], block = [Vector2(m.x + 330, b - 70), 50.0, "⛨"],
		s0 = [Vector2(r - 238, b - 176), 42.0, "1"], s1 = [Vector2(r - 172, b - 262), 42.0, "2"], s2 = [Vector2(r - 340, b - 160), 42.0, "3"], s3 = [Vector2(r - 282, b - 278), 50.0, "4"], interact = [Vector2(r - 440, b - 120), 46.0, "✦"], pause = [Vector2(r - 34, m.y + 34), 30.0, "❚❚"]}
	for k: String in defs:
		if not btn.has(k): btn[k] = {show = k != "interact", text = "", cd = 0.0, n = -1, lit = false, sec = 0.0}
		btn[k].pos = defs[k][0]; btn[k].r = defs[k][1]; if not k.begins_with("s"): btn[k].icon = defs[k][2]
		elif not btn[k].has("icon"): btn[k].icon = ""
	queue_redraw()
func held(k: String) -> bool: return _down.values().has(k)
func _draw() -> void:
	var c := _joy_c if _joy >= 0 else _home; var a := 0.6 if _joy >= 0 else 0.3
	draw_circle(c, R, Color(0.02, 0.03, 0.07, a * 0.6)); draw_arc(c, R, 0, TAU, 64, Color(col, a), 2.0, true); for i in 4: var q := i * PI / 2; draw_line(c + Vector2.from_angle(q) * (R - 12), c + Vector2.from_angle(q) * (R - 3), Color(1, 1, 1, a), 2.0, true)
	draw_circle(c + stick * R, 34, Color(col, a * 0.65)); draw_arc(c + stick * R, 34, 0, TAU, 40, Color(1, 1, 1, a), 2.0, true); var f := UI.font("icon")
	for k: String in btn:
		var b: Dictionary = btn[k]; if not b.show: continue
		var dn := held(k); var r: float = b.r * (0.92 if dn else 1.0); var cl: Color = UI.GOLD if k == "interact" else (b.get("col", col) if k.begins_with("s") else Color("#dfe8f4")); var dim: bool = b.cd > 0.01 or b.n == 0
		draw_circle(b.pos, r + 5, Color(cl, 0.10 if not b.lit else 0.32)); draw_circle(b.pos, r, Color(0.02, 0.03, 0.07, 0.66 if not dn else 0.9)); draw_circle(b.pos, r * 0.8, Color(cl, 0.10 if dim else 0.2)); draw_arc(b.pos, r, 0, TAU, 56, Color(cl, 0.3 if dim else 0.9), 2.5, true)
		if b.cd > 0.01: draw_arc(b.pos, r - 5, -PI / 2, -PI / 2 + TAU * (1.0 - b.cd), 48, Color(cl, 0.8), 5.0, true)
		if b.sec > 0.05: var t := str(int(ceil(b.sec))); draw_string(UI.font("bold"), b.pos + Vector2(-r, 11), t, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 32, Color.WHITE)
		else: var fs := int(b.r * (0.84 if k != "pause" else 0.6)); draw_string(f, b.pos + Vector2(-r, fs * 0.36), b.icon, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Color(1, 1, 1, 0.35 if dim else 0.96))
		if b.text != "": var tw := UI.font("bold").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x; var tp: Vector2 = b.pos + Vector2(-tw / 2, -r - 16); draw_style_box(UI.box(Color(0.02, 0.03, 0.07, 0.8), Color(UI.GOLD, 0.6), 8, 0), Rect2(tp + Vector2(-14, -26), Vector2(tw + 28, 36))); draw_string(UI.font("bold"), tp, b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.TXT)
