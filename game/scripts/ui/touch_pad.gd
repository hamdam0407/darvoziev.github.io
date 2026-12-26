class_name TouchPad
extends Control
## Сенсорное управление: плавающий джойстик, обзор пальцем, кнопки действий. Мультитач.
signal pressed(id: String)
var stick := Vector2.ZERO
var on := false
var btn := {}            # id -> {pos, r, icon, show, text, cd, n}
var _joy := -1
var _joy_c := Vector2.ZERO
var _look := {}
var _down := {}
var _home := Vector2.ZERO
const R := 84.0

func _ready() -> void: UI.full(self); mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(layout); layout()
func layout() -> void:
	var s := size; var m := UI.safe(get_viewport()); var r := s.x - m.z; var b := s.y - m.w; _home = Vector2(m.x + 150, b - 140)
	var defs := {attack = [Vector2(r - 112, b - 112), 66.0, "⚔"], dodge = [Vector2(r - 258, b - 76), 48.0, "»"], light = [Vector2(r - 226, b - 200), 48.0, "☀"], heal = [Vector2(r - 86, b - 252), 40.0, "☕"], interact = [Vector2(r - 330, b - 190), 52.0, "✦"], pause = [Vector2(r - 34, m.y + 34), 30.0, "❚❚"], map = [Vector2(r - 108, m.y + 34), 30.0, "◈"], bag = [Vector2(r - 182, m.y + 34), 30.0, "☰"]}
	for k: String in defs:
		if not btn.has(k): btn[k] = {show = k in ["pause", "map", "bag"], text = "", cd = 0.0, n = -1}
		btn[k].pos = defs[k][0]; btn[k].r = defs[k][1]; btn[k].icon = defs[k][2]
	queue_redraw()
func enable(v: bool) -> void: on = v; visible = v; if not v: _joy = -1; _look.clear(); _down.clear(); stick = Vector2.ZERO
func _hit(p: Vector2) -> String:
	for k: String in btn: if btn[k].show and p.distance_to(btn[k].pos) < btn[k].r * 1.16: return k
	return ""
func _input(e: InputEvent) -> void:
	if not on or get_tree().paused: return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			var h := _hit(p)
			if h != "": _down[e.index] = h; pressed.emit(h)
			elif p.x < size.x * 0.42 and p.y > size.y * 0.22 and _joy < 0: _joy = e.index; _joy_c = p; stick = Vector2.ZERO
			else: _look[e.index] = p
		else:
			if e.index == _joy: _joy = -1; stick = Vector2.ZERO
			_look.erase(e.index); _down.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == _joy:
			var v := p - _joy_c; if v.length() > R * 1.35: _joy_c = p - v.normalized() * R * 1.35
			stick = (p - _joy_c).limit_length(R) / R; queue_redraw()
		elif _look.has(e.index): Director.rig().drag(p - _look[e.index]); _look[e.index] = p
func _notification(w: int) -> void: if w == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree(): _joy = -1; _look.clear(); _down.clear(); stick = Vector2.ZERO
func _draw() -> void:
	var c := _joy_c if _joy >= 0 else _home; var a := 0.55 if _joy >= 0 else 0.28
	draw_circle(c, R, Color(0.03, 0.05, 0.08, a * 0.55)); draw_arc(c, R, 0, TAU, 64, Color(UI.ICE, a), 2.0, true); draw_circle(c + stick * R, 34, Color(UI.ICE, a * 0.7)); draw_arc(c + stick * R, 34, 0, TAU, 40, Color(1, 1, 1, a), 2.0, true)
	var f := UI.font("icon")
	for k: String in btn:
		var b: Dictionary = btn[k]; if not b.show: continue
		var dn := _down.values().has(k); var r: float = b.r * (0.93 if dn else 1.0); var col := UI.GOLD if k == "interact" else UI.ICE; var dim: bool = b.cd > 0.01 or b.n == 0
		draw_circle(b.pos, r, Color(0.03, 0.05, 0.08, 0.62 if not dn else 0.85)); draw_arc(b.pos, r, 0, TAU, 56, Color(col, 0.35 if dim else 0.8), 2.0, true)
		if b.cd > 0.01: draw_arc(b.pos, r - 5, -PI / 2, -PI / 2 + TAU * (1.0 - b.cd), 48, Color(UI.ICE, 0.7), 5.0, true)
		var fs := int(b.r * (0.86 if k != "pause" else 0.6)); var w := f.get_string_size(b.icon, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(f, b.pos + Vector2(-w / 2, fs * 0.36), b.icon, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.35 if dim else 0.95))
		if b.n > 0: draw_circle(b.pos + Vector2(r * 0.7, -r * 0.7), 14, Color(UI.GOLD, 0.95)); draw_string(UI.font("bold"), b.pos + Vector2(r * 0.7 - 14, -r * 0.7 + 7), str(b.n), HORIZONTAL_ALIGNMENT_CENTER, 28, 20, Color(0.05, 0.05, 0.05))
		if b.text != "": var tw := UI.font("text").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x; var tp: Vector2 = b.pos + Vector2(-tw / 2 - (maxf(0.0, b.pos.x + tw / 2 - size.x + 30)), -r - 14); draw_rect(Rect2(tp + Vector2(-12, -24), Vector2(tw + 24, 34)), Color(0.03, 0.05, 0.08, 0.72)); draw_string(UI.font("text"), tp, b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, UI.TXT)
