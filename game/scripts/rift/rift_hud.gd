class_name RiftHud
extends CanvasLayer
## Боевой экран Разлома: здоровье, энергия, выносливость, валюта, цель, счётчик серии, босс, подсказки.
static var instance: RiftHud
var pad: RiftPad
var root: Control
var view: Control
var boss: Foe
var play := false
var _toasts: VBoxContainer
var _msg: Label
var _msg_t := 0.0
var _place: VBoxContainer
var _sub: Label
var _sub_t := 0.0
var _hurt: TextureRect
var _tint: ColorRect
var _ult: Label
var _hp := 1.0
var _bhp := 1.0
var _hits := 0
var _pop := 0.0
var _tut: Array = []
var _over: Control
var _fps := 0.0
func _enter_tree() -> void: instance = self
func stick() -> Vector2: return pad.stick if pad and pad.on else Vector2.ZERO
func _ready() -> void:
	layer = 6; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(root); add_child(root); _tint = ColorRect.new(); _tint.color = Color(0, 0, 0, 0); _tint.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_tint); root.add_child(_tint)
	_hurt = TextureRect.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.7, 0.05, 0.08, 0)); gr.set_color(1, Color(0.7, 0.05, 0.08, 0.85)); gr.set_offset(0, 0.66); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.05, 0.5); g.width = 128; g.height = 128; _hurt.texture = g; _hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _hurt.modulate.a = 0.0; _hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_hurt); root.add_child(_hurt)
	view = Control.new(); view.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(view); root.add_child(view); view.draw.connect(_paint); pad = RiftPad.new(); root.add_child(pad); pad.pressed.connect(_on_pad)
	_msg = UI.shadow(UI.label("", 30, "bold", UI.TXT)); _msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(_msg); _sub = UI.shadow(UI.label("", 25, "ital", UI.TXT)); _sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(_sub); _ult = UI.shadow(UI.label("", 76, "title", UI.TXT)); _ult.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _ult.modulate.a = 0.0; root.add_child(_ult)
	_place = UI.vbox(0); _place.modulate.a = 0.0; _place.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(_place); for i in 2: var l := UI.shadow(UI.label("", [56, 27][i], ["title", "ital"][i], [UI.TXT, UI.GOLD][i])); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _place.add_child(l)
	var top := CanvasLayer.new(); top.layer = 16; add_child(top); _toasts = UI.vbox(6); top.add_child(_toasts); _over = Control.new(); _over.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(_over); top.add_child(_over); Profile.note.connect(toast); get_viewport().size_changed.connect(_layout); _layout(); set_play(false)
func _layout() -> void:
	var s := get_viewport().get_visible_rect().size; var m := UI.safe(get_viewport()); _msg.position = Vector2(0, s.y * 0.28); _msg.size.x = s.x; _sub.position = Vector2(s.x * 0.2, s.y - m.w - 44); _sub.size.x = s.x * 0.6; _ult.position = Vector2(0, s.y * 0.3); _ult.size.x = s.x; _place.position = Vector2(0, s.y * 0.16); _place.size.x = s.x; _toasts.position = Vector2(m.x, m.y + 200)
func set_play(v: bool) -> void:
	play = v; root.visible = v; pad.enable(v); if v: boss = boss if is_instance_valid(boss) else null; _icons()
func _icons() -> void:
	var p := RiftRun.instance.h(); if p == null: return
	pad.col = p.col(); for i in 4: var s: Dictionary = RiftData.SKILLS[p.D.skills[i]]; pad.btn["s%d" % i].icon = s.i; pad.btn["s%d" % i].col = RiftData.ELEM[s.el][1]
func _process(d: float) -> void:
	_msg_t -= d; _msg.modulate.a = clampf(_msg_t * 2.0, 0.0, 1.0); _sub_t -= d; _sub.modulate.a = clampf(_sub_t * 2.0, 0.0, 1.0); _pop = maxf(0.0, _pop - d * 4.0); var p := RiftRun.instance.h() if RiftRun.instance else null
	if not play or p == null: return
	_hurt.modulate.a = move_toward(_hurt.modulate.a, 0.4 if p.hp < p.mhp * 0.25 else 0.0, d * 1.5); var b := pad.btn; var sig := str(b)
	if pad.held("block"): p.want_block = true
	elif not Input.is_action_pressed("block"): p.want_block = false
	for i in 4: var q: Dictionary = b["s%d" % i]; var e: float = RiftData.SKILLS[p.D.skills[i]].e; q.cd = snappedf(p.cds[i] / maxf(0.1, p.cdm[i]), 0.02); q.sec = ceilf(p.cds[i]); q.n = 0 if p.energy < e else -1; q.lit = q.cd < 0.01 and p.energy >= e
	var n := p.near if is_instance_valid(p.near) else null; b.interact.show = n != null; b.interact.text = str(n.get("label")) if n else ""; b.attack.lit = p.counter_t > 0.0; b.block.lit = p.blocking; b.dodge.n = 0 if p.stamina < 18.0 else -1
	if str(b) != sig: pad.queue_redraw()
	_hp = move_toward(_hp, p.hp / p.mhp, d * 0.5); if is_instance_valid(boss): _bhp = move_toward(_bhp, boss.hp / boss.max_hp, d * 0.4)
	else: _bhp = 1.0
	if p.hits > _hits: _pop = 1.0
	_hits = p.hits; view.queue_redraw(); if not _tut.is_empty(): _tut_step(p)
func _bar(x: float, y: float, w: float, h: float, v: float, c: Color, ghost := -1.0) -> void:
	var sk := h * 0.5; var poly := func(k: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x + sk, y), Vector2(x + sk + w * k, y), Vector2(x + w * k, y + h), Vector2(x, y + h)])
	view.draw_colored_polygon(poly.call(1.0), Color(0.01, 0.02, 0.05, 0.75)); if ghost > v + 0.004: view.draw_colored_polygon(poly.call(clampf(ghost, 0.01, 1.0)), Color(1, 0.85, 0.7, 0.75))
	if v > 0.005: view.draw_colored_polygon(poly.call(clampf(v, 0.01, 1.0)), c); view.draw_line(Vector2(x + sk, y + 2), Vector2(x + sk + w * v - 2, y + 2), Color(1, 1, 1, 0.45), 2.0)
	var o: PackedVector2Array = poly.call(1.0); o.append(o[0]); view.draw_polyline(o, Color(1, 1, 1, 0.35), 1.5, true)
func _txt(p: Vector2, t: String, sz: int, c: Color, f := "bold", al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void: view.draw_string_outline(UI.font(f), p, t, al, w, sz, 7, Color(0.01, 0.02, 0.05, 0.9)); view.draw_string(UI.font(f), p, t, al, w, sz, c)
func _paint() -> void:
	var p := RiftRun.instance.h(); if p == null: return
	var r := RiftRun.instance; var m := UI.safe(get_viewport()); var s := view.size; var x := m.x + 86; var y := m.y + 8; var c := p.col(); var rc: Color = RiftData.RCOL[p.D.rar]
	view.draw_circle(Vector2(m.x + 40, y + 36), 40, Color(0.02, 0.03, 0.07, 0.8)); view.draw_circle(Vector2(m.x + 40, y + 36), 33, Color(c, 0.22)); view.draw_arc(Vector2(m.x + 40, y + 36), 39, 0, TAU, 48, rc, 3.0, true); _txt(Vector2(m.x, y + 50), p.D.icon, 42, Color.WHITE, "icon", HORIZONTAL_ALIGNMENT_CENTER, 80); _txt(Vector2(m.x + 8, y + 88), "ур. %d" % Profile.heroes[p.hid].lvl if Profile.heroes.has(p.hid) else "", 18, rc, "bold", HORIZONTAL_ALIGNMENT_CENTER, 64)
	_bar(x, y, 330, 22, p.hp / p.mhp, Color("#e8475a") if p.hp > p.mhp * 0.25 else Color("#ff2a3a"), _hp); _txt(Vector2(x + 16, y + 18), "%d / %d" % [ceil(p.hp), p.mhp], 18, Color.WHITE)
	if p.shield > 0.0: _bar(x, y - 6, 330 * minf(1.0, p.shield / p.shield_max), 5, 1.0, Color("#a0e8ff"))
	_bar(x, y + 28, 270, 14, p.energy / p.men, c.lightened(0.1)); _bar(x, y + 47, 200, 8, p.stamina / 100.0, Color("#ffd86a")); _txt(Vector2(x + 284, y + 42), "%d" % p.energy, 17, c.lightened(0.4))
	_txt(Vector2(x, y + 84), "● %d" % Profile.gold, 22, Color("#ffd27a")); _txt(Vector2(x + 128, y + 84), "◆ %d" % Profile.cry, 22, Color("#8adcff"))
	# цель, время
	var g := r.goal
	if g != "": var w := UI.font("bold").get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 54; var gx := s.x - m.z - 80 - w; view.draw_style_box(UI.box(Color(0.02, 0.03, 0.07, 0.66), Color(UI.GOLD, 0.35), 8, 0), Rect2(gx, m.y + 12, w, 42)); _txt(Vector2(gx + 14, m.y + 42), "◆", 20, UI.GOLD, "icon"); _txt(Vector2(gx + 40, m.y + 41), g, 23, UI.TXT)
	if r._timer: _txt(Vector2(0, m.y + 104), "%d:%02d" % [int(r.left) / 60, int(r.left) % 60], 46, UI.TXT if r.left > 10.0 else UI.BLOOD, "bold", HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if is_instance_valid(r._core): _bar(s.x / 2 - 150, m.y + 116, 300, 12, r._core.hp / r._core.mhp, Color("#6ac8ff"))
	if is_instance_valid(boss) and not boss.dead:
		var bw := minf(620.0, s.x * 0.42); var bx := (s.x - bw) / 2; var by := m.y + 62; _txt(Vector2(bx, by - 10), boss.k.n, 27, UI.TXT, "title", HORIZONTAL_ALIGNMENT_CENTER, bw); _bar(bx, by, bw, 18, boss.hp / boss.max_hp, boss.col(), _bhp); for f: float in [0.33, 0.66]: view.draw_line(Vector2(bx + bw * f + 6, by), Vector2(bx + bw * f, by + 18), Color(1, 1, 1, 0.8), 2.5)
		_bar(bx + bw * 0.2, by + 23, bw * 0.6, 6, boss.poise / (boss.max_hp * 0.17) if boss.broken <= 0.0 else 0.0, Color("#ffe6a0"))
	if p.hits > 2: var k := 1.0 + _pop * 0.25; var cc := Color("#ffffff").lerp(Color("#ff9a3a"), clampf(p.hits / 40.0, 0.0, 1.0)); _txt(Vector2(m.x + 20, s.y * 0.44), str(p.hits), int(66 * k), cc, "title"); _txt(Vector2(m.x + 24, s.y * 0.44 + 28), "УДАРОВ", 20, cc); _bar(m.x + 24, s.y * 0.44 + 36, 110, 5, p.hits_t / 2.6, cc)
	if p.chain != "" and p.combo_t > 0.0: _txt(Vector2(s.x - m.z - 330, s.y - m.w - 356), _chain(p.chain), 24, c.lightened(0.3), "bold", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_arrow(p, r.goal_pos, s)
	if Profile.pet == "pet_owl": for u: Node3D in get_tree().get_nodes_in_group("rift_use"): if u is RiftUse and u.on and u.kind != "item" and u.global_position.distance_to(p.global_position) < 45.0: _dot(u)
func _chain(q: String) -> String:
	var a: Array = []; for ch in q: a.append("лёгкий" if ch == "L" else "тяжёлый")
	return " › ".join(a)
## Метка тайника, который видит сова
func _dot(u: RiftUse) -> void:
	var cam := get_viewport().get_camera_3d(); var w := u.global_position + Vector3.UP * 1.6; if cam.is_position_behind(w): return
	var q := cam.unproject_position(w); view.draw_circle(q, 7, Color("#8adcff") if u.kind != "secret" else Color("#ff7ac8")); view.draw_arc(q, 12, 0, TAU, 24, Color(1, 1, 1, 0.6), 2.0, true)
func _arrow(p: Hero, g: Vector3, s: Vector2) -> void:
	if g == Vector3.INF: return
	var cam := get_viewport().get_camera_3d(); var w := g + Vector3.UP * 2.3; var q := cam.unproject_position(w); var behind := cam.is_position_behind(w); if behind: q = s - q; q.y = s.y
	var e := Vector2(clampf(q.x, 90, s.x - 90), clampf(q.y, 150, s.y - 260)); var off := e.distance_to(q) > 2.0 or behind; var dist := int(p.global_position.distance_to(g)); if dist < 3: return
	var pl := PackedVector2Array()
	if off: var dd := (q - e).normalized() if q.distance_to(e) > 1.0 else Vector2.DOWN; var nn := dd.orthogonal(); pl = PackedVector2Array([e + dd * 18, e - dd * 10 + nn * 12, e - dd * 10 - nn * 12])
	else: pl = PackedVector2Array([e + Vector2(0, 12), e + Vector2(9, 0), e + Vector2(0, -12), e + Vector2(-9, 0)])
	view.draw_colored_polygon(pl, UI.GOLD); _txt(e + Vector2(-40, 34), "%d м" % dist, 18, UI.TXT, "bold", HORIZONTAL_ALIGNMENT_CENTER, 80)
func _on_pad(id: String) -> void:
	var p := RiftRun.instance.h(); if p == null: return
	match id:
		"attack": p.press("L")
		"heavy": p.press("H")
		"dodge": p.dodge()
		"jump": p.jump()
		"interact": p.interact()
		"pause": RiftMenu.instance.pause()
		"s0", "s1", "s2", "s3": p.use(int(id.substr(1)))
func refresh() -> void: view.queue_redraw()
func message(t: String, time := 2.0) -> void: _msg.text = t; _msg_t = time
func subtitle(who: String, t: String) -> void: _sub.text = "%s: %s" % [StoryData.NAMES.get(who, who), t]; _sub_t = 3.2
func flash() -> void: _hurt.modulate.a = 0.6
func tint(c: Color, t: float) -> void: _tint.color = Color(c, 0.0); var w := _tint.create_tween(); w.tween_property(_tint, "color:a", 0.22, 0.25); w.tween_interval(maxf(0.1, t - 0.6)); w.tween_property(_tint, "color:a", 0.0, 0.35)
func ult_banner(t: String, c: Color) -> void: _ult.text = t; _ult.add_theme_color_override("font_color", c.lightened(0.35)); var w := _ult.create_tween(); w.tween_property(_ult, "modulate:a", 1.0, 0.08); w.tween_interval(0.7); w.tween_property(_ult, "modulate:a", 0.0, 0.35)
func place(a: String, b: String) -> void: (_place.get_child(0) as Label).text = a; (_place.get_child(1) as Label).text = b; var w := _place.create_tween(); w.tween_property(_place, "modulate:a", 1.0, 0.6); w.tween_interval(1.9); w.tween_property(_place, "modulate:a", 0.0, 0.8)
## На Перекрёстке подсказки стоят по центру сверху, чтобы не закрывать меню
func place_toasts() -> void: var ms := get_viewport().get_visible_rect().size; var mm := UI.safe(get_viewport()); _toasts.position = Vector2(ms.x * 0.36, mm.y + 2) if RiftMenu.instance and RiftMenu.instance.visible and RiftMenu.instance.mode == "hub" else Vector2(mm.x, mm.y + 116)
func toast(t: String, icon: String, c: Color) -> void:
	place_toasts(); _toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE   # подсказка не должна перехватывать касания
	var h := UI.panel(Color(0.02, 0.03, 0.07, 0.85), 12); (h.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(c, 0.7); var l := UI.label(icon + "  " + t, 23, "bold", c.lightened(0.25)); h.add_child(l); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.modulate.a = 0.0; _toasts.add_child(h)
	while _toasts.get_child_count() > 4: _toasts.get_child(0).free()
	var w := h.create_tween(); w.tween_property(h, "modulate:a", 1.0, 0.2); w.tween_interval(2.8); w.tween_property(h, "modulate:a", 0.0, 0.4); w.tween_callback(h.queue_free)
func item(u: String) -> void: var it: Dictionary = Profile.items[u]; toast("%s (%s)" % [RiftData.GEAR[it.id].n, RiftData.RAR[it.r].to_lower()], RiftData.GLYPH[RiftData.GEAR[it.id].s], RiftData.RCOL[it.r]); Sound.sfx("level" if it.r >= 2 else "pickup", -4.0)
## Находка с текстом: игра ставится на паузу, пока её читают
func read(t: String) -> void:
	if RiftRun.instance.fast: return
	get_tree().paused = true; var o := ColorRect.new(); o.color = Color(0, 0, 0, 0.55); UI.full(o); _over.add_child(o); var c := CenterContainer.new(); UI.full(c); o.add_child(c); var p := UI.panel(Color(0.03, 0.04, 0.09, 0.97), 34); p.custom_minimum_size.x = 760; c.add_child(p); var v := UI.vbox(18); p.add_child(v); v.add_child(UI.label("Находка", 34, "title", UI.GOLD)); v.add_child(UI.label(t, 30, "ital", UI.TXT, true)); v.add_child(UI.label("+40 ●   +2 ◆", 24, "bold", Color("#8adcff")))
	v.add_child(UI.button("Закрыть", func() -> void: o.queue_free(); get_tree().paused = false, 26, false))

# --- обучение в первом задании
func tutorial() -> void: _tut = [["Двигайся: левая половина экрана. Камера: правая.", func(p: Hero) -> bool: return p.velocity.length() > 2.0], ["⚔ лёгкий удар, ✸ тяжёлый. Попробуй ⚔ ⚔ ✸ подряд.", func(p: Hero) -> bool: return p.best_hits > 0 or p.chain.length() > 2], ["» уклонение. Перед самым ударом оно замедляет время.", func(p: Hero) -> bool: return p.dodge_t < 1.0], ["⛨ блок. Подними его перед самым ударом, чтобы отразить.", func(p: Hero) -> bool: return p.blocking], ["Цветные кнопки — способности. Они тратят энергию.", func(p: Hero) -> bool: return p.cds.max() > 0.0]]
func _tut_step(p: Hero) -> void:
	_msg.text = _tut[0][0]; _msg_t = 1.0
	if _tut[0][1].call(p): _tut.pop_front(); Sound.sfx("quest", -12.0)
