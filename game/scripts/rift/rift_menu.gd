class_name RiftMenu
extends CanvasLayer
## Экраны Перекрёстка: герои, снаряжение, навыки, карта миров, задания, магазин, коллекция, пауза, итоги.
static var instance: RiftMenu
var main: Main
var root: Control
var mode := ""           # hub | pause | result | lost
var page := "home"
var sel := ""            # выбранный герой
var slot := "weapon"
var pick := ""           # выбранный предмет
var wsel := "city"
var tsel := 0
var sub := ""
var _info: Control
const BG := Color(0.022, 0.028, 0.062, 0.88)
const ACC := Color("#a08aff")
const PAGES := [["home", "Перекрёсток", "✦"], ["map", "Миры", "◎"], ["heroes", "Герои", "♟"], ["gear", "Снаряжение", "⚔"], ["skills", "Навыки", "✹"], ["quests", "Задания", "❧"], ["shop", "Лавка", "◆"], ["book", "Коллекция", "▤"]]
func _enter_tree() -> void: instance = self
func _ready() -> void: layer = 11; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); UI.full(root); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); visible = false; Profile.changed.connect(func() -> void: if visible and mode == "hub": _later()); get_viewport().size_changed.connect(func() -> void: if visible: _later())
var _q := false
func _later() -> void: if not _q: _q = true; _again_ui.call_deferred()
func _again_ui() -> void: _q = false; if visible: _rebuild()
func _rebuild() -> void:
	match mode:
		"hub": open(page)
		"pause": _pause_ui()
func _clear() -> void: for c: Control in root.get_children(): c.visible = false; c.queue_free()   # без remove_child: кнопка может ещё обрабатывать нажатие
func close() -> void: _clear(); visible = false; mode = ""; get_tree().paused = false
func btn(t: String, cb: Callable, size := 25, col := ACC, h := 56.0, on := false) -> Button:
	var b := UI.button(t, cb, size, false, h); b.add_theme_font_override("font", UI.font("bold"))
	for q: Array in [["normal", 0.16 if not on else 0.42, 0.45 if not on else 1.0], ["hover", 0.26, 0.8], ["pressed", 0.5, 1.0]]: var x := UI.box(Color(col.r * q[1] + 0.02, col.g * q[1] + 0.025, col.b * q[1] + 0.05, 0.93), Color(col, q[2]), 9, 16, 2 if on else 1); b.add_theme_stylebox_override(q[0], x)
	return b
func panel(col := BG, pad := 20, bc := Color(0.62, 0.55, 1.0, 0.28)) -> PanelContainer: var p := PanelContainer.new(); var s := UI.box(col, bc, 12, pad); s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 10; p.add_theme_stylebox_override("panel", s); return p
func lb(t: String, s := 22, c := UI.TXT, f := "text", wrap := false) -> Label: return UI.label(t, s, f, c, wrap)
func grow(c: Control, r := 1.0) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = r; return c
func gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func bar(v: float, c: Color, h := 10.0) -> Control: var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.value = clampf(v, 0.0, 1.0); b.custom_minimum_size.y = h; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.09), Color.TRANSPARENT, 4, 0)); b.add_theme_stylebox_override("fill", UI.box(c, Color.TRANSPARENT, 4, 0)); return b
func frame() -> VBoxContainer:
	var m := MarginContainer.new(); UI.full(m); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; var s := UI.safe(get_viewport()); for q: Array in [["left", s.x + 6], ["top", s.y], ["right", s.z + 6], ["bottom", s.w]]: m.add_theme_constant_override("margin_" + q[0], int(q[1]))
	root.add_child(m); var v := UI.vbox(12); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(v); return v
func spacer() -> Control: var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return grow(c)
func currency() -> Control:
	var h := UI.hbox(10); for q: Array in [["● %d" % Profile.gold, "#ffd27a"], ["◆ %d" % Profile.cry, "#8adcff"]]: var p := panel(Color(0.02, 0.03, 0.07, 0.8), 14, Color(Color(q[1]), 0.5)); p.add_child(lb(q[0], 25, Color(q[1]), "bold")); h.add_child(p)
	return h

# ------------------------------------------------ Перекрёсток
func open(p := "home") -> void:
	RiftHud.instance.place_toasts.call_deferred()
	_clear(); visible = true; mode = "hub"; page = p; if sel == "": sel = Profile.hero
	var v := frame(); var top := UI.hbox(10); top.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(top)
	if p == "home": top.add_child(UI.shadow(lb("Перекрёсток", 42, UI.TXT, "title")))
	else: top.add_child(btn("‹", func() -> void: open("home"), 32, ACC, 52)); var t := UI.shadow(lb(_title(p), 38, UI.TXT, "title")); top.add_child(t)
	top.add_child(spacer()); top.add_child(currency()); if p == "home": top.add_child(btn("⚙", func() -> void: open("settings"), 28, ACC, 52)); top.add_child(btn("Выход", func() -> void: close(); RiftRun.instance.leave(), 22, UI.BLOOD, 52))
	var body: Control
	match p:
		"home": body = _home()
		"map": body = _map()
		"heroes": body = _heroes()
		"gear": body = _gear()
		"skills": body = _skills()
		"quests": body = _quests()
		"shop": body = _shop()
		"book": body = _book()
		"settings": body = _settings()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(body)
	if p not in ["heroes", "skills"]: sel = Profile.hero if p == "home" else sel
	RiftRun.instance.show_hero(sel if p in ["heroes", "gear", "skills"] else Profile.hero); body.modulate.a = 0.0; body.create_tween().tween_property(body, "modulate:a", 1.0, 0.15)
func _title(p: String) -> String:
	for q: Array in PAGES: if q[0] == p: return q[1]
	return "Настройки"
func _badge(p: String) -> int:
	var n := 0
	match p:
		"quests":
			n = 1 if Profile.streak_ready() else 0
			for t: Dictionary in Profile.daily.tasks: if not t.got and t.n >= RiftData.DAILY[t.id][2]: n += 1
		"skills": n = Profile.heroes[Profile.hero].pts
		"shop": n = 0 if Profile.daily.free else 1
		"book": for a: String in RiftData.ACH: if Profile.ach_done(a) and not Profile.ach.has(a): n += 1
		"heroes": for h: String in RiftData.ORDER: if not Profile.heroes.has(h) and Profile.can_free(h): n += 1
	return n
func _home() -> Control:
	var h := UI.hbox(14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := UI.vbox(8); g.custom_minimum_size.x = 300; h.add_child(g)
	for i in range(1, PAGES.size()): var q: Array = PAGES[i]; var n := _badge(q[0]); var b := btn("%s   %s" % [q[2], q[1]], func() -> void: sel = Profile.hero; open(q[0]), 25, UI.GOLD if n > 0 else ACC, 62); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; g.add_child(b); if n > 0: var l := lb(" %d " % n, 20, Color.BLACK, "bold"); l.add_theme_stylebox_override("normal", UI.box(UI.GOLD, Color.TRANSPARENT, 10, 6)); b.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); l.position.x -= 14
	h.add_child(spacer()); var r := UI.vbox(10); r.custom_minimum_size.x = 470; r.alignment = BoxContainer.ALIGNMENT_END; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(r); r.add_child(_card(Profile.hero)); var nm := Profile.next_main(); var p := panel(); r.add_child(p); var v := UI.vbox(8); p.add_child(v)
	if nm != "": var w := RiftData.world(RiftData.world_of(nm)); v.add_child(lb("История · " + w.n, 20, Color(w.col), "bold")); v.add_child(lb(RiftData.MISS[nm].n, 34, UI.TXT, "title")); v.add_child(lb(RiftData.MISS[nm].g + " · сила врагов %d" % Profile.foe_level(nm), 21, UI.DIM)); v.add_child(btn("В бой  ▸", func() -> void: go(nm, 0), 32, UI.GOLD, 74, true))
	else: v.add_child(lb("История завершена", 34, UI.GOLD, "title")); v.add_child(lb("Воспоминаний Нулевой: %d из 8. Пройди миры на «Героическом» и «Кошмаре» или выбери испытание." % Profile.secrets(), 21, UI.DIM, "text", true)); v.add_child(btn("К мирам  ▸", func() -> void: open("map"), 30, UI.GOLD, 70, true))
	return h
func _card(id: String) -> Control:
	var D: Dictionary = RiftData.HEROES[id]; var H: Dictionary = Profile.heroes.get(id, {lvl = 1, xp = 0}); var c: Color = RiftData.RCOL[D.rar]; var p := panel(BG, 18, Color(c, 0.6)); var v := UI.vbox(5); p.add_child(v); var h := UI.hbox(10); v.add_child(h); h.add_child(lb(D.name, 38, UI.TXT, "title")); h.add_child(spacer()); h.add_child(lb("ур. %d" % H.lvl, 27, UI.GOLD, "bold")); v.add_child(lb("%s · %s · %s" % [D.cls, RiftData.RAR[D.rar], RiftData.ELEM[D.elem][0]], 20, c, "bold"))
	if Profile.heroes.has(id): v.add_child(bar(float(H.xp) / Profile.need_xp(H.lvl), UI.GOLD, 8)); v.add_child(lb("Сила отряда %d   Узы %s" % [Profile.power(id), "♥".repeat(Profile.bond_lvl(id)) + "♡".repeat(5 - Profile.bond_lvl(id))], 20, UI.DIM))
	return p
func go(m: String, t: int) -> void: RiftRun.instance.start(m, t)

# ------------------------------------------------ герои
func _heroes() -> Control:
	var h := UI.hbox(14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); g.custom_minimum_size.x = 400; h.add_child(g)
	for id: String in RiftData.ORDER:
		var D: Dictionary = RiftData.HEROES[id]; var own := Profile.heroes.has(id); var b := btn(("%s %s\n" % [D.icon, D.name]) + (("ур. %d" % Profile.heroes[id].lvl) if own else ("можно открыть!" if Profile.can_free(id) else "закрыт")), func() -> void: sel = id; sub = ""; open("heroes"), 22, RiftData.RCOL[D.rar], 104, id == sel); b.custom_minimum_size.x = 196; if not own: b.modulate = Color(0.72, 0.74, 0.82) if not Profile.can_free(id) else Color.WHITE
		g.add_child(b)
	h.add_child(spacer()); var D: Dictionary = RiftData.HEROES[sel]; var own := Profile.heroes.has(sel); var p := panel(); p.custom_minimum_size.x = 600; h.add_child(p); var o := UI.vbox(8); p.add_child(o); var th := UI.hbox(8); o.add_child(_card(sel)); o.add_child(th); for q: Array in [["", "Описание"], ["sk", "Приёмы"], ["st", "Сила"], ["bond", "Узы"]]: th.add_child(grow(btn(q[1], func() -> void: sub = q[0]; open("heroes"), 20, ACC, 46, sub == q[0])))
	var v := UI.vbox(7); o.add_child(UI.scroll(v)); var S := Profile.hero_stats(sel)
	match sub:
		"": v.add_child(lb(D.story, 22, UI.TXT, "ital", true)); v.add_child(lb("＋ " + D.plus, 21, Color("#8affb0"), "text", true)); v.add_child(lb("－ " + D.minus, 21, Color("#ff9a8a"), "text", true)); if D.cls != "": v.add_child(lb("Открыт" if own else "Как открыть: " + Profile.unlock_text(sel), 20, UI.DIM, "text", true))
		"sk":
			for i in 4: var s: Dictionary = RiftData.SKILLS[D.skills[i]]; v.add_child(lb("%s %s%s" % [s.i, s.n, "  · супер-удар" if s.has("ult") else ""], 23, RiftData.ELEM[s.el][1], "bold")); v.add_child(lb("%s Энергия %d, перезарядка %d с." % [s.d, s.e, s.cd], 19, UI.DIM, "text", true))
			v.add_child(lb("Серии: Л — лёгкий удар, Т — тяжёлый", 21, UI.GOLD, "bold")); for c: String in D.combos: var sec: bool = c in D.secret; var kn: bool = not sec or own and c in Profile.heroes[sel].combos; v.add_child(lb("%s   %s" % [c.replace("L", "Л ").replace("H", "Т ") if kn else "? ? ?", D.combos[c][1] if kn else "тайная серия"], 21, UI.TXT if kn else UI.DIM))
		"st": for q: Array in [["hp", 1600.0], ["atk", 160.0], ["def", 90.0], ["spd", 7.5], ["en", 260.0], ["crit", 60.0], ["pow", 90.0]]: var r := UI.hbox(8); var l := lb("Скорость" if q[0] == "spd" else RiftData.STAT[q[0]], 20, UI.DIM); l.custom_minimum_size.x = 170; r.add_child(l); var b := grow(bar(S[q[0]] / q[1], RiftData.RCOL[D.rar], 12)); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(b); var x := lb(str(snappedf(S[q[0]], 0.1)), 20, UI.TXT, "bold"); x.custom_minimum_size.x = 76; r.add_child(x); v.add_child(r)
		"bond":
			var n := Profile.bond_lvl(sel) if own else 1; v.add_child(lb("Сражайтесь вместе, чтобы стать ближе. Каждая ступень: +2% к силе.", 20, UI.DIM, "text", true)); for i in 4: v.add_child(lb("♥ " + RiftData.BOND[sel][i] if n > i + 1 else "♡ Ступень %d: ещё не рассказано" % (i + 2), 22, UI.TXT if n > i + 1 else UI.DIM, "ital", true))
	if own: o.add_child(btn("В отряде" if Profile.hero == sel else "Выбрать", func() -> void: Profile.hero = sel; Profile.save(); RiftRun.instance.show_hero(sel, "win"); open("heroes"), 27, UI.GOLD, 64, Profile.hero != sel))
	else: var u: Dictionary = D.unlock; o.add_child(btn("Открыть бесплатно" if Profile.can_free(sel) else ("Открыть за " + ("%d ●" % u.gold if u.has("gold") else "%d ◆" % u.get("cry", 0))), func() -> void: if Profile.unlock(sel): RiftRun.instance.show_hero(sel, "win"); open("heroes"), 27, UI.GOLD, 64, true))
	return h

# ------------------------------------------------ снаряжение
func _slots() -> Array: return [["weapon", "Оружие"], ["armor", "Броня"], ["a1", "Артефакт I"], ["a2", "Артефакт II"]]
func _iname(u: String) -> String: var it: Dictionary = Profile.items[u]; return "%s %s +%d" % [RiftData.GLYPH[RiftData.GEAR[it.id].s], RiftData.GEAR[it.id].n, it.l]
func _istats(u: String) -> String:
	var a: Array = []; var s := Profile.item_stats(u); for k: String in s: a.append("%s %s%s" % [RiftData.STAT[k].get_slice(",", 0), "−" if k == "cdr" else "+", str(s[k])])
	return ", ".join(a)
func _hero_tabs(p: String) -> Control:
	var h := UI.hbox(6); for id: String in RiftData.ORDER: if Profile.heroes.has(id): h.add_child(btn(RiftData.HEROES[id].icon + " " + RiftData.HEROES[id].name, func() -> void: sel = id; pick = ""; open(p), 19, RiftData.RCOL[RiftData.HEROES[id].rar], 46, sel == id))
	return h
func _gear() -> Control:
	if not Profile.heroes.has(sel): sel = Profile.hero
	var h := UI.hbox(14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var l := UI.vbox(8); l.custom_minimum_size.x = 380; h.add_child(l); var G: Dictionary = Profile.heroes[sel].gear
	for q: Array in _slots(): var u: String = G.get(q[0], ""); var c: Color = RiftData.RCOL[Profile.items[u].r] if u != "" else UI.DIM; var b := btn("%s\n%s" % [q[1], _iname(u) if u != "" else "пусто"], func() -> void: slot = q[0]; pick = u; open("gear"), 21, c, 78, slot == q[0]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_child(b)
	var S := Profile.hero_stats(sel); var sp := panel(BG, 14); l.add_child(sp); sp.add_child(lb("Здоровье %d   Атака %s\nЗащита %s   Крит %s%%\nСила магии +%s%%   Энергия %d" % [S.hp, S.atk, S.def, S.crit, S.pow, S.en], 20, UI.TXT)); h.add_child(spacer())
	var p := panel(); p.custom_minimum_size.x = 640; h.add_child(p); var v := UI.vbox(8); p.add_child(v); v.add_child(_hero_tabs("gear"))
	if pick != "" and Profile.items.has(pick):
		var it: Dictionary = Profile.items[pick]; var c: Color = RiftData.RCOL[it.r]; var d := panel(Color(c.r * 0.12, c.g * 0.12, c.b * 0.12 + 0.03, 0.95), 14, Color(c, 0.7)); v.add_child(d); var dv := UI.vbox(6); d.add_child(dv); var own := Profile.owner_of(pick); dv.add_child(lb("%s · %s" % [_iname(pick), RiftData.RAR[it.r]], 25, c, "bold")); dv.add_child(lb(_istats(pick) + ("   ·   носит " + RiftData.HEROES[own].name if own != "" else ""), 20, UI.TXT, "text", true)); var r := UI.hbox(6); dv.add_child(r); var pk := pick; var sl := slot
		if G.get(slot, "") == pick: r.add_child(grow(btn("Снять", func() -> void: Profile.unequip(sel, sl); Profile.save(); _redress(), 20, UI.DIM, 48)))
		else: r.add_child(grow(btn("Надеть", func() -> void: Profile.equip(sel, sl, pk); Profile.save(); Sound.sfx("forge", -8.0, 1.3); _redress(), 20, UI.GOLD, 48, true)))
		if it.l < Profile.item_max(pick): r.add_child(grow(btn("Улучшить %d ●" % Profile.item_cost(pick), func() -> void: Profile.item_up(pk), 20, Color("#8affb0"), 48)))
		else: r.add_child(grow(btn("Максимум", func() -> void: pass, 20, UI.DIM, 48)))
		var mc := Profile.merge_count(it.id, it.r).size(); if it.r < 4: r.add_child(grow(btn("Слить %d/3" % mini(3, mc), func() -> void: _merge(pk), 20, RiftData.RCOL[it.r + 1], 48)))
		if own == "": r.add_child(grow(btn("Продать %d ●" % Profile.item_price(pick), func() -> void: Profile.item_sell(pk); pick = "", 20, UI.BLOOD, 48)))
	else: v.add_child(lb("Выбери предмет. Три одинаковых можно слить в более редкий. Эпическое оружие меняет вид, а броня — цвет металла.", 20, UI.DIM, "ital", true))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); var L: Array = Profile.items.keys().filter(func(u: String) -> bool: return RiftData.GEAR[Profile.items[u].id].s == Profile.slot_type(slot)); L.sort_custom(func(a: String, b: String) -> bool: return Profile.items[a].r * 100 + Profile.items[a].l > Profile.items[b].r * 100 + Profile.items[b].l)
	for u: String in L: var ow := Profile.owner_of(u); var b := btn(_iname(u) + ("  ·  " + RiftData.HEROES[ow].name if ow != "" else ""), func() -> void: pick = u; open("gear"), 19, RiftData.RCOL[Profile.items[u].r], 50, pick == u); b.clip_text = true; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; g.add_child(grow(b))
	if L.is_empty(): v.add_child(lb("Для этой ячейки пока ничего нет. Предметы дают задания, сундуки и лавка.", 21, UI.DIM, "text", true))
	v.add_child(UI.scroll(g)); return h
func _redress() -> void: RiftRun.instance.show_hero(sel, "dress"); _later()

# ------------------------------------------------ навыки
func _skills() -> Control:
	if not Profile.heroes.has(sel): sel = Profile.hero
	var h := UI.hbox(14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var H: Dictionary = Profile.heroes[sel]; var D: Dictionary = RiftData.HEROES[sel]; var a := panel(); a.custom_minimum_size.x = 560; h.add_child(a); var v := UI.vbox(8); v.add_child(_hero_tabs("skills")); a.add_child(v); var sv := UI.vbox(8); v.add_child(UI.scroll(sv))
	for i in 4:
		var s: Dictionary = RiftData.SKILLS[D.skills[i]]; var l: int = H.sk[i]; var c: Color = RiftData.ELEM[s.el][1]; var r := UI.hbox(10); sv.add_child(r); var ic := lb(s.i, 40, c, "icon"); ic.custom_minimum_size.x = 54; r.add_child(ic); var t := grow(UI.vbox(0)); r.add_child(t); t.add_child(lb("%s  %s" % [s.n, "●".repeat(l) + "○".repeat(5 - l)], 22, c, "bold")); t.add_child(lb(s.d, 18, UI.DIM, "text", true))
		if l < 5: var cs := Profile.skill_cost(l); var b := btn("%d ●%s\nур. %d" % [cs[0], "  %d ◆" % cs[1] if cs[1] > 0 else "", l * 4], func() -> void: Profile.skill_up(sel, i), 18, UI.GOLD, 60); b.custom_minimum_size.x = 150; b.modulate.a = 1.0 if H.lvl >= l * 4 else 0.5; r.add_child(b)
		else: r.add_child(lb("максимум", 19, UI.GOLD))
	h.add_child(spacer()); var p := panel(); p.custom_minimum_size.x = 640; h.add_child(p); var w := UI.vbox(8); p.add_child(w); var th := UI.hbox(8); w.add_child(th); th.add_child(lb("Древо · очков: %d" % H.pts, 27, UI.GOLD, "bold")); th.add_child(spacer()); th.add_child(btn("Сбросить", func() -> void: Profile.tree_reset(sel), 19, UI.DIM, 44)); var cols := UI.hbox(8); w.add_child(UI.scroll(cols))
	for B: Array in RiftData.TREE:
		var cv := grow(UI.vbox(6)); cols.add_child(cv); var hd := lb(B[0], 23, Color(B[1]), "bold"); hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cv.add_child(hd)
		for n: Array in B[2]: var q := Profile.tree(sel, n[0]); var op := Profile.tree_open(sel, n[0]); var b := btn("%s  %d/%d\n%s" % [n[1], q, n[3], n[2]], func() -> void: if not Profile.tree_up(sel, n[0], n[3]): Profile.note.emit("Нет очков или узел закрыт", "✖", UI.BLOOD), 17, Color(B[1]), 108, q >= n[3]); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.modulate.a = 1.0 if op else 0.45; cv.add_child(b)
	return h

# ------------------------------------------------ карта миров
func _map() -> Control:
	var h := UI.hbox(14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var mp := Control.new(); grow(mp, 1.25); h.add_child(mp); var pos := [Vector2(0.14, 0.78), Vector2(0.36, 0.62), Vector2(0.16, 0.42), Vector2(0.42, 0.28), Vector2(0.64, 0.12), Vector2(0.66, 0.48), Vector2(0.88, 0.30), Vector2(0.86, 0.70), Vector2(0.60, 0.84)]
	mp.draw.connect(func() -> void:
		mp.draw_style_box(UI.box(Color(0.02, 0.025, 0.06, 0.62), Color(ACC, 0.25), 12, 0), Rect2(Vector2.ZERO, mp.size)); var rn := RandomNumberGenerator.new(); rn.seed = 7
		for i in 90: mp.draw_circle(Vector2(rn.randf(), rn.randf()) * mp.size, rn.randf_range(0.6, 2.0), Color(1, 1, 1, rn.randf_range(0.1, 0.5)))
		for i in 8: var on: bool = (Profile.world_open(RiftData.WORLDS[i + 1].id) if i < 7 else Profile.open("final")); mp.draw_dashed_line(pos[i] * mp.size, pos[i + 1] * mp.size, Color(UI.GOLD, 0.8) if on else Color(1, 1, 1, 0.18), 3.0, 12.0))
	var place_all := func() -> void: for i in mp.get_child_count(): var c := mp.get_child(i) as Control; c.size = c.get_combined_minimum_size(); c.position = pos[i] * mp.size - c.size / 2.0
	for i in 9:
		var W: Dictionary = RiftData.WORLDS[i] if i < 8 else RiftData.world("hub"); var on: bool = Profile.world_open(W.id) if i < 8 else Profile.open("final"); var b := btn("%s\n%s" % [W.ic if on else "✕", W.n], func() -> void: _world(W.id, on), 20, Color(W.col) if on else UI.DIM, 84, wsel == W.id); mp.add_child(b)
	mp.resized.connect(place_all); place_all.call_deferred()
	var W := RiftData.world(wsel); var p := panel(BG, 20, Color(Color(W.col), 0.5)); p.custom_minimum_size.x = 620; h.add_child(p); var v := UI.vbox(8); p.add_child(v); v.add_child(lb(W.n, 36, UI.TXT, "title")); v.add_child(lb(W.t, 21, Color(W.col), "ital")); var th := UI.hbox(6); v.add_child(th); for i in 3: th.add_child(grow(btn(RiftData.DIFF[i][0], func() -> void: tsel = i; open("map"), 20, [ACC, UI.GOLD, UI.BLOOD][i], 46, tsel == i)))
	var L := UI.vbox(7); v.add_child(UI.scroll(L)); var ms: Array = [wsel + "_1", wsel + "_2", wsel + "_3", "side_" + wsel, "sec_" + wsel] if wsel != "hub" else ["final"]; for m: String in ms: L.add_child(_miss(m, tsel))
	return h
func _miss(m: String, t: int) -> Control:
	var M: Dictionary = RiftData.MISS[m]; var k: String = M.get("k", "main"); var op := Profile.open(m); var D: Dictionary = Profile.miss.get(m, {}); var c: Color = {main = UI.GOLD, side = Color("#8adcff"), secret = Color("#ff7ac8")}[k]; var ok := op and Profile.tier_open(m, t); var lv := Profile.foe_level(m, t)
	var tx := "%s  %s" % [{main = "◆", side = "◇", secret = "✧"}[k], M.n if op or k != "secret" else "Тайное воспоминание"]; if D.size() > 0: tx += "   [%s]%s" % [D.rank, " ★".repeat(int(D.tier))]
	tx += "\n" + ("Сначала пройди на сложности ниже" if op and not ok else ("Найди портал памяти в этом мире" if not op and k == "secret" else ("Закрыто" if not op else M.get("g", "Отголоски Нулевой") + " · сила %d · награда ×%s" % [lv, str(RiftData.DIFF[t][2])])))
	var b := btn(tx, func() -> void: _try(m, t, ok), 21, c if ok else UI.DIM, 74); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; return b

# ------------------------------------------------ задания и награды
func _quests() -> Control:
	var h := UI.hbox(14); var a := panel(); h.add_child(grow(a)); var v := UI.vbox(8); a.add_child(v); v.add_child(lb("Подарок за вход", 28, UI.GOLD, "title")); var g := UI.hbox(5); v.add_child(g); var ix := Profile.streak_index(); var rd := Profile.streak_ready()
	for i in 7: var q: Array = RiftData.STREAK[i]; var past := i < ix; var x := panel(Color(0.05, 0.05, 0.1, 0.9) if i != ix or not rd else Color(0.25, 0.19, 0.07, 0.95), 8, Color(UI.GOLD, 0.9 if i == ix and rd else 0.2)); g.add_child(grow(x)); var l := lb("День %d\n%s%s" % [i + 1, "%d ●" % q[0] if q[0] > 0 else "%d ◆" % q[1], "\n+ вещь" if i == 6 else ("\n✓" if past else "\n")], 18, UI.DIM if past else UI.TXT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.add_child(l)
	v.add_child(btn("Забрать подарок" if rd else "Следующий подарок завтра", func() -> void: Profile.streak_claim(), 23, UI.GOLD if rd else UI.DIM, 54, rd)); v.add_child(lb("Задания дня", 28, UI.GOLD, "title"))
	for i in 3: var t: Dictionary = Profile.daily.tasks[i]; var q: Array = RiftData.DAILY[t.id]; var r := UI.hbox(8); v.add_child(r); var tv := grow(UI.vbox(2)); r.add_child(tv); tv.add_child(lb("%s   %d/%d" % [q[0], t.n, q[2]], 21)); tv.add_child(bar(float(t.n) / q[2], Color("#8affb0"), 8)); var can: bool = t.n >= q[2] and not t.got; var b := btn("Получено" if t.got else "%d ●  %d ◆" % [q[3], q[4]], func() -> void: Profile.daily_claim(i), 19, UI.GOLD if can else UI.DIM, 50, can); b.custom_minimum_size.x = 170; r.add_child(b)
	v.add_child(lb("Все три задания: ещё +12 ◆. Новые появятся завтра.", 19, UI.DIM, "ital"))
	var p := panel(); h.add_child(grow(p)); var w := UI.vbox(8); p.add_child(w); w.add_child(lb("Испытания", 28, UI.GOLD, "title")); var op := Profile.done("city_3"); if not op: w.add_child(lb("Откроются после победы над Прокуратором.", 20, UI.DIM))
	for k: String in RiftData.TRIALS: var T: Array = RiftData.TRIALS[k]; var b := btn("%s  %s · рекорд %d\n%s" % [T[2], T[0], int(Profile.trials.get(k, 0)), T[1]], func() -> void: if op: RiftRun.instance.start_trial(k, 0), 20, Color("#ff9a6a") if op else UI.DIM, 76); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not op; w.add_child(b)
	w.add_child(lb("Побочные задания", 28, UI.GOLD, "title")); var L := UI.vbox(6); w.add_child(UI.scroll(L)); for q: Dictionary in RiftData.WORLDS: if Profile.open("side_" + q.id): L.add_child(_miss("side_" + q.id, 0))
	if L.get_child_count() == 0: L.add_child(lb("Появятся после первого задания в каждом мире.", 20, UI.DIM))
	return h

# ------------------------------------------------ лавка
func _shop() -> Control:
	var h := UI.hbox(14); var a := panel(); h.add_child(grow(a)); var v := UI.vbox(8); a.add_child(v); v.add_child(lb("Сундуки", 28, UI.GOLD, "title"))
	for q: Array in [[0, "Сундук путника", "Раз в день бесплатно", "Открыть" if not Profile.daily.free else "Завтра", "#8affb0"], [1, "Сундук кузнеца", "Шанс редкой вещи или лучше: 50%", "350 ●", "#ffd27a"], [2, "Сундук Разлома", "Всегда эпическая вещь или лучше", "45 ◆", "#c08aff"]]: var r := UI.hbox(8); v.add_child(r); var t := grow(UI.vbox(0)); r.add_child(t); t.add_child(lb(q[1], 23, Color(q[4]), "bold")); t.add_child(lb(q[2], 18, UI.DIM)); var b := btn(q[3], func() -> void: _opened(Profile.buy_chest(q[0])), 22, Color(q[4]), 56, true); b.custom_minimum_size.x = 150; r.add_child(b)
	v.add_child(lb("Товары дня", 28, UI.GOLD, "title")); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for i in 4: var o: Dictionary = Profile.shop.off[i]; var pr := Profile.offer_price(o); var G: Dictionary = RiftData.GEAR[o.id]; var b := btn("%s %s\n%s · %s" % [RiftData.GLYPH[G.s], G.n, RiftData.RAR[o.r], "продано" if o.sold else ("%d ●" % pr[0] if pr[0] > 0 else "%d ◆" % pr[1])], func() -> void: _opened(Profile.buy_offer(i)), 20, RiftData.RCOL[o.r] if not o.sold else UI.DIM, 74); b.disabled = o.sold; g.add_child(grow(b))
	v.add_child(lb("Валюту дают задания, победы, испытания и подарки. Платных покупок в игре нет.", 18, UI.DIM, "ital", true)); var p := panel(); h.add_child(grow(p)); var w := UI.vbox(8); p.add_child(w); w.add_child(lb("Питомцы", 28, UI.GOLD, "title"))
	for id: String in RiftData.PETS: var P: Array = RiftData.PETS[id]; var own := Profile.pets.has(id); var r := UI.hbox(8); w.add_child(r); var t := grow(UI.vbox(0)); r.add_child(t); t.add_child(lb(P[0], 23, RiftData.RCOL[P[3]], "bold")); t.add_child(lb(P[1], 18, UI.DIM, "text", true)); var c: Dictionary = P[2]; var fr: bool = c.has("quest") and Profile.done(c.quest); var b := btn(("С тобой" if Profile.pet == id else "Позвать") if own else ("Бесплатно" if fr else ("%d ●" % c.gold if c.has("gold") else "%d ◆" % c.get("cry", 0))), func() -> void: _pet(id, own), 21, UI.GOLD, 56, Profile.pet == id); b.custom_minimum_size.x = 150; r.add_child(b)
	w.add_child(lb("Обмен", 28, UI.GOLD, "title")); w.add_child(btn("10 ◆  →  300 ●", func() -> void: if Profile.pay(0, 10): Profile.earn(300); Profile.save(), 22, Color("#8adcff"), 56)); return h
func _opened(u: String) -> void:
	if u == "": return
	var it: Dictionary = Profile.items[u]; var c: Color = RiftData.RCOL[it.r]; Sound.sfx("chest"); _later(); _pop.call_deferred("%s\n%s" % [_iname(u), _istats(u)], RiftData.RAR[it.r], c)
func _pop(t: String, head: String, c: Color) -> void:
	var o := ColorRect.new(); o.color = Color(0, 0, 0, 0.6); UI.full(o); root.add_child(o); var cc := CenterContainer.new(); UI.full(cc); o.add_child(cc); var p := panel(Color(0.03, 0.035, 0.08, 0.98), 30, Color(c, 0.9)); p.custom_minimum_size.x = 560; cc.add_child(p); var v := UI.vbox(14); p.add_child(v); var l := lb(head, 34, c, "title"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var q := lb(t, 27, UI.TXT, "bold", true); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q); v.add_child(btn("Забрать", func() -> void: o.queue_free(), 26, UI.GOLD, 60, true)); p.pivot_offset = Vector2(280, 100); p.scale = Vector2.ONE * 0.7; p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ------------------------------------------------ коллекция
func _book() -> Control:
	var o := UI.vbox(10); var th := UI.hbox(8); o.add_child(th); if sub not in ["ach", "lore", "best", "stat"]: sub = "ach"
	for q: Array in [["ach", "Достижения"], ["lore", "Записи миров"], ["best", "Противники"], ["stat", "Статистика"]]: th.add_child(grow(btn(q[1], func() -> void: sub = q[0]; open("book"), 21, ACC, 48, sub == q[0])))
	var p := panel(); p.size_flags_vertical = Control.SIZE_EXPAND_FILL; o.add_child(p); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 10); p.add_child(UI.scroll(g))
	match sub:
		"ach": for a: String in RiftData.ACH: var A: Array = RiftData.ACH[a]; var dn := Profile.ach_done(a); var got := Profile.ach.has(a); var r := UI.hbox(8); g.add_child(grow(r)); var t := grow(UI.vbox(2)); r.add_child(t); t.add_child(lb(("★ " if dn else "☆ ") + A[0], 22, UI.GOLD if dn else UI.TXT, "bold")); t.add_child(lb("%s · %d/%d" % [A[1], mini(Profile.st(A[2]), A[3]), A[3]], 18, UI.DIM, "text", true)); t.add_child(bar(float(Profile.st(A[2])) / A[3], UI.GOLD, 6)); var b := btn("✓" if got else "%d ◆" % A[4], func() -> void: if Profile.ach_claim(a): _later(), 20, UI.GOLD if dn and not got else UI.DIM, 50, dn and not got); b.custom_minimum_size.x = 100; r.add_child(b)
		"lore": for w: Dictionary in RiftData.WORLDS:
				var v := grow(UI.vbox(4)); g.add_child(v); v.add_child(lb("%s %s" % [w.ic, w.n], 24, Color(w.col), "bold")); for i in 3: var k := "%s%d" % [w.id, i]; v.add_child(lb("• " + (RiftData.LORE[w.id][i] if Profile.lore.has(k) else "ещё не найдено"), 19, UI.TXT if Profile.lore.has(k) else UI.DIM, "ital", true))
				v.add_child(lb("✧ Воспоминание Нулевой: " + (RiftData.MISS["sec_" + w.id].n if Profile.done("sec_" + w.id) else "не найдено"), 19, Color("#ff9ad0") if Profile.done("sec_" + w.id) else UI.DIM, "text", true))
		"best":
			for b: String in RiftData.BOSS: var B: Dictionary = RiftData.BOSS[b]; var sn := Profile.seen.has("b_" + b); var v := grow(UI.vbox(2)); g.add_child(v); v.add_child(lb("☠ " + (B.n if sn else "Неизвестный страж"), 23, Color(B.col) if sn else UI.DIM, "bold")); v.add_child(lb("%s · уязвимость: %s · три фазы" % [B.t, RiftData.ELEM[B.weak][0]] if sn else "Победи, чтобы узнать слабость.", 19, UI.DIM, "text", true))
			for f: String in RiftData.FOES: var F: Dictionary = RiftData.FOES[f]; var v := grow(UI.vbox(2)); g.add_child(v); v.add_child(lb("• " + F.n, 22, Color(F.col), "bold")); v.add_child(lb("%s · уязвимость: %s" % [{grunt = "боец", guard = "прикрывается щитом", dodger = "уклоняется", shooter = "стреляет издали", brute = "медленный, но сильный", beast = "быстрый зверь", caster = "заклинатель"}[F.ai], RiftData.ELEM[F.weak][0]], 19, UI.DIM))
		"stat": for q: Array in [["missions", "Заданий завершено"], ["kills", "Врагов побеждено"], ["boss_kills", "Побед над боссами"], ["best_combo", "Лучшая серия"], ["parries", "Отражений"], ["perfects", "Идеальных уклонений"], ["casts", "Способностей применено"], ["ults", "Супер-ударов"], ["breaks", "Предметов разбито"], ["sranks", "Рангов S"], ["best_wave", "Лучшая волна"], ["gold_all", "Золота заработано"], ["best_streak", "Дней подряд"], ["secrets_combo", "Тайных серий открыто"]]: g.add_child(grow(lb("%s:  %d" % [q[1], Profile.st(q[0])], 24, UI.TXT)))
	return o
func _settings() -> Control: var p := panel(); p.add_child(main.menu._settings(func() -> void: _rebuild())); return p

# ------------------------------------------------ пауза, поражение, итоги
func pause() -> void:
	var r := RiftRun.instance; if visible or not r.in_run or r.busy or r.over or h_dead(): return
	get_tree().paused = true; Sound.hush(); sub = ""; _pause_ui()
func h_dead() -> bool: return RiftRun.instance.h() == null or RiftRun.instance.h().dead
func _center(w: float, bc := ACC) -> VBoxContainer:
	_clear(); visible = true; var bg := ColorRect.new(); bg.color = Color(0.01, 0.012, 0.035, 0.72); UI.full(bg); root.add_child(bg); var c := CenterContainer.new(); UI.full(c); root.add_child(c); var p := panel(Color(0.025, 0.03, 0.07, 0.96), 28, Color(bc, 0.6)); p.custom_minimum_size.x = w; c.add_child(p); var v := UI.vbox(10); p.add_child(v); return v
func _pause_ui() -> void:
	mode = "pause"; if sub == "set": var q := _center(900); var m: Control = main.menu._settings(func() -> void: _pause_ui()); m.custom_minimum_size.y = 520; q.add_child(m); q.add_child(btn("‹ Назад", func() -> void: sub = ""; _pause_ui(), 25)); return
	var v := _center(620); var r := RiftRun.instance; v.add_child(lb(RiftData.MISS[r.mission].n if r.mission != "" else RiftData.TRIALS[r.trial][0], 40, UI.TXT, "title")); v.add_child(lb(r.world.n + " · " + r.goal, 22, UI.DIM, "text", true)); var D: Dictionary = r.h().D
	for c: String in D.combos: if not c in D.secret or c in Profile.heroes[r.h().hid].combos: v.add_child(lb("%s   %s" % [c.replace("L", "⚔ ").replace("H", "✸ "), D.combos[c][1]], 21, UI.TXT))
	v.add_child(btn("Продолжить", func() -> void: close(), 28, UI.GOLD, 62, true)); v.add_child(btn("Настройки", func() -> void: sub = "set"; _pause_ui(), 24)); v.add_child(btn("Начать заново", func() -> void: _again(), 24)); v.add_child(btn("На Перекрёсток", func() -> void: close(); RiftRun.instance.enter_hub(), 24, UI.BLOOD))
func _again() -> void:
	var r := RiftRun.instance; if r.trial != "": r.start_trial(r.trial, r.tier)
	else: r.start(r.mission, r.tier)
func _merge(u: String) -> void:
	if Profile.merge(u): pick = ""
	else: Profile.note.emit("Нужны три одинаковых свободных предмета", "✖", UI.BLOOD)
func _world(id: String, on: bool) -> void:
	if on: wsel = id; tsel = 0; open("map")
	else: Profile.note.emit("Сначала пройди предыдущий мир", "✖", UI.BLOOD)
func _try(m: String, t: int, ok: bool) -> void:
	if ok: go(m, t)
	else: Profile.note.emit("Задание пока закрыто", "✖", UI.BLOOD)
func _pet(id: String, own: bool) -> void:
	if own: Profile.pet = id; Profile.save(); _later()
	else: Profile.pet_buy(id)
func lost(why: String, can: bool) -> void:
	mode = "lost"; var v := _center(620, UI.BLOOD); v.add_child(lb(why, 42, UI.BLOOD, "title", true)); v.add_child(lb("Красные круги и полосы показывают, куда придётся удар. Отрази атаку блоком, уклонись или подпрыгни.", 21, UI.DIM, "text", true)); if can: v.add_child(btn("Подняться (ранг ниже)", func() -> void: close(); RiftRun.instance.revive(), 27, UI.GOLD, 62, true))
	v.add_child(btn("Начать заново", func() -> void: _again(), 25)); v.add_child(btn("На Перекрёсток", func() -> void: close(); RiftRun.instance.enter_hub(), 25))
func results(R: Dictionary) -> void:
	mode = "result"; var rc: Color = {S = Color("#ffd24a"), A = Color("#c08aff"), B = Color("#6ac0ff"), C = UI.DIM}[R.rank]; var v := _center(860, rc); var h := UI.hbox(26); v.add_child(h); var l := UI.vbox(0); h.add_child(l); var k := lb(R.rank, 170, rc, "title"); k.custom_minimum_size.x = 190; k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_child(k); var kk := lb("ранг", 22, UI.DIM); kk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_child(kk); var w := grow(UI.vbox(6)); h.add_child(w)
	w.add_child(lb(RiftData.MISS[R.mission].n if R.mission != "" else RiftData.TRIALS[R.trial][0], 38, UI.TXT, "title")); w.add_child(lb("Время %d:%02d   Врагов %d   Серия %d   Получено урона %d" % [int(R.time) / 60, int(R.time) % 60, R.kills, R.combo, R.taken] + ("   Волна %d" % R.wave if R.trial != "" else ""), 20, UI.DIM, "text", true)); w.add_child(lb("+%d ●     +%d ◆     +%d опыта" % [R.gold + R.coin, R.cry, R.xp], 28, UI.GOLD, "bold")); if R.up > 0: w.add_child(lb("Новый уровень: %d!  Очки навыков +%d" % [Profile.heroes[Profile.hero].lvl, R.up], 24, Color("#8affb0"), "bold"))
	if R.item != "": var it: Dictionary = Profile.items[R.item]; w.add_child(lb("%s · %s" % [_iname(R.item), RiftData.RAR[it.r]], 24, RiftData.RCOL[it.r], "bold"))
	for a: String in RiftData.HEROES: if not Profile.heroes.has(a) and Profile.can_free(a): w.add_child(lb("Можно открыть героя: " + RiftData.HEROES[a].name, 22, RiftData.RCOL[RiftData.HEROES[a].rar], "bold"))
	var b := UI.hbox(10); v.add_child(b); b.add_child(grow(btn("На Перекрёсток", func() -> void: close(); RiftRun.instance.enter_hub(), 24, ACC, 62))); b.add_child(grow(btn("Повторить", func() -> void: _again(), 24, ACC, 62))); var n := Profile.next_main(); if n != "" and R.mission != "": b.add_child(grow(btn("Дальше: " + RiftData.MISS[n].n, func() -> void: go(n, 0), 24, UI.GOLD, 62, true)))
func back() -> void:
	match mode:
		"hub":
			if page != "home": open("home")
			else: close(); RiftRun.instance.leave()
		"pause":
			if sub == "set": sub = ""; _pause_ui()
			else: close()
		"result", "lost": close(); RiftRun.instance.enter_hub()
		"": pause()
