class_name RiftSkills
extends Node
## Способности героев. Параметры — в RiftData.SKILLS, здесь только их действие.
static var slowed := 0.0
static var slow_k := 0.2
var h: Hero
signal tick   ## такт физики этого узла: вместе с узлом исчезают и ожидания
func _physics_process(d: float) -> void: slowed = maxf(0.0, slowed - d); tick.emit()
func _exit_tree() -> void: slowed = 0.0
func loc() -> Location: return Location.current
func alive() -> bool: return is_inside_tree() and is_instance_valid(h) and not h.dead and loc() != null
## Ожидание живёт вместе с узлом: при выходе из мира приём просто обрывается
func wait(t: float) -> void: var w := create_tween(); w.tween_interval(maxf(t, 0.001)); await w.finished
func cast(s: Dictionary, lvl: int) -> void:
	var k := 1.0 + 0.22 * (lvl - 1); var ult := s.has("ult"); var foe: Foe = h.foe_near(16.0); if foe: h.face_now(foe.global_position)
	h.cur = {shot = "", l = 0.0}; h.strike = -1.0; var sp := 1.25 if ult else (1.35 if s.a != "bow" else 1.7); h.visual.play(s.a, 0.07, sp, true); var w := float(Hero.HIT.get(s.a, 0.3)) / sp / h.hasted(); h.busy = maxf(w + 0.22, h.visual.length(s.a) / sp * 0.6) if s.t not in ["dash", "blink"] else 0.3; h.inv_t = maxf(h.inv_t, 0.8 if ult else 0.2)
	var c: Color = RiftData.ELEM[s.el][1]
	if ult: Sound.at("ult", h, 1.0); RFX.wave(h.global_position, 3.0, c, 0.7); FX.particles(h.global_position + Vector3.UP, "glow", c, 30, 0.9, 2.5, 0.25, 2.0); RiftHud.instance.ult_banner(s.n, c); h.slowmo(0.35, 0.5)
	if s.t in ["dash", "blink"]: w = 0.02
	await wait(w)
	if not alive(): return
	match s.t:
		"nova": nova(s, k)
		"shot": shots(s, k)
		"dash": dash(s, k)
		"blink": blink(s, k, foe)
		"shield": shield(s, k)
		"haste": h.haste_v = s.v; h.haste = float(s.dur) + 0.6 * (lvl - 1); FX.particles(h.global_position + Vector3.UP, "glow", c, 24, 0.7, 3.0, 0.2); Sound.at("volt", h, -3.0); _trail(s.dur)
		"summon": summon(s, k)
		"rain": rain(s, k)
		"blades": blades(s, k); Sound.at("swing", h, 0.0, 1.3)
		"multi": multi(s, k)
		"chain": lightning(s, k)
		"slow": slow(s.v, float(s.dur) + 0.5 * (lvl - 1))
		"tele": tele(s, k)
		"beam": orbital(s, k)
		"hole": hole(s, k)
## «Перегрузка» из древа: супер-удар сильнее на четверть
func over(m: float) -> float: return m * (1.25 if h.tr_("overload") > 0 else 1.0)
func snd(el: String) -> String: return {fire = "boom", ice = "ice", volt = "volt", light = "light", void_ = "teleport", phys = "quake"}.get(el, "boom")
func nova(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; if s.has("heal"): h.heal(h.mhp * float(s.heal))
	var n: int = s.get("waves", 1)
	for i in n:
		if not alive(): return
		var r: float = float(s.r) * (0.6 + 0.4 * (i + 1) / n) if n > 1 else float(s.r); h._area(h.global_position, r, over(float(s.m) / n * k), s.get("fx", ""), s.el, 7.0, true); FX.burst(h.global_position + Vector3.UP * 0.6, r, c); RFX.wave(h.global_position, r, c, 0.5); Sound.at(snd(s.el), h, -1.0, 1.0 - 0.1 * i); h.cam.shake(0.18); Settings.buzz(45)
		if s.el in ["fire", "phys"] or s.get("big", false): for j in 6 + 4 * i: var a := j * TAU / (6 + 4 * i); var p := h.global_position + Vector3(sin(a), 0.1, cos(a)) * r * 0.7; FX.particles(p + Vector3.UP * 0.3, "glow", c, 7, 0.7, 2.4, 0.5, 3.0); if s.el == "phys": RFX.debris(p, Color(0.35, 0.33, 0.3), 2, 0.3)
		if s.el == "ice": for j in 9: _spike(h.global_position + Vector3(sin(j * 0.7), 0, cos(j * 0.7)) * r * randf_range(0.5, 0.9))
		if i < n - 1: await wait(0.34)
func _spike(p: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/icespike.res"); loc().add_child(m); m.global_position = loc().ground(p) - Vector3.UP * 0.1; m.rotation.y = randf() * TAU; m.scale = Vector3.ONE * 0.05; var t := m.create_tween(); t.tween_property(m, "scale", Vector3.ONE * randf_range(0.25, 0.5), 0.12).set_ease(Tween.EASE_OUT); t.tween_interval(0.9); t.tween_property(m, "scale", Vector3.ONE * 0.02, 0.35); t.tween_callback(m.queue_free)
func shots(s: Dictionary, k: float) -> void:
	var n: int = s.get("cnt", 1); var o := h.global_position + Vector3.UP * 1.3 + h.facing() * 0.6; var foe: Foe = h.foe_near(20.0); var dir := (foe.global_position + Vector3.UP * maxf(1.0, foe.fly) - o).normalized() if foe else h.facing(); Sound.at("arrow" if s.a == "bow" else snd(s.el), h, -3.0); var L := loc().enemies()
	for i in n:
		var op := {m = float(s.m) * k, el = s.el, fx = s.get("fx", ""), kind = "power" if s.a == "bow" else "orb", boom = s.get("boom", 0.0), size = 1.6 if s.get("big", false) else 1.0, home = 1.5 if n == 1 else (0.0 if s.a == "bow" else 5.0), tgt = foe}
		if n > 1 and s.a != "bow" and L.size() > 0: op.tgt = L[i % L.size()]
		RiftShot.fire(h, o, dir.rotated(Vector3.UP, (i - (n - 1) / 2.0) * (0.13 if s.a == "bow" else 0.5)) * (25.0 if s.a == "bow" else 15.0), op)
func dash(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; var dir := h.facing(); var iv := h._stick(); if iv.length() > 0.3 and not h.foe_near(9.0): dir = (Basis(Vector3.UP, h.cam.yaw) * Vector3(iv.x, 0, iv.y)).normalized()
	var t := float(s.len) / 22.0; h.dodge_v = dir * 22.0; h.inv_t = t + 0.1; h.dodge_t = 9.0; h.busy = t; h.face_now(h.global_position + dir); h.visual.play("run", 0.03, 2.0); Sound.at("dodge", h, 0.0, 0.8); Sound.at(snd(s.el), h, -6.0); var seen := {}
	while t > 0.0 and alive():
		await tick
		t -= get_physics_process_delta_time(); FX.particles(h.global_position + Vector3.UP * 0.6, "glow", c, 5, 0.5, 1.2, 0.45)
		for e: Foe in loc().enemies(): if not seen.has(e) and e.global_position.distance_to(h.global_position) < 1.7 + e.radius: seen[e] = 1; h._deal(e, float(s.m) * k, dir, 6.0, true, s.el, s.get("fx", ""), true); RFX.slash(h.visual, c)
		for b: Breakable in get_tree().get_nodes_in_group("breakable"): if b.global_position.distance_to(h.global_position) < 1.5: b.hurt(999, dir)
	if alive(): h.dodge_v = Vector3.ZERO; if s.el == "fire": h._area(h.global_position, 2.6, 0.8 * k, "burn", "fire", 5.0, true); RFX.boom(h.global_position + Vector3.UP * 0.5, 2.6, c)
func blink(s: Dictionary, k: float, foe: Foe) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; FX.smoke(h.global_position + Vector3.UP, Color(0.1, 0.05, 0.18, 0.8), 12); FX.particles(h.global_position + Vector3.UP, "glow", c, 14, 0.5, 2.5, 0.2); Sound.at("teleport", h)
	var to := h.global_position + h.facing() * 6.0; if foe: to = foe.global_position + (foe.global_position - h.global_position).normalized() * (1.4 + foe.radius)
	h.global_position = safe(to, h.global_position); h.inv_t = 0.45; FX.particles(h.global_position + Vector3.UP, "glow", c, 14, 0.5, 2.5, 0.2)
	if foe: h.face_now(foe.global_position); h.visual.play("sword4", 0.03, 1.6, true); RFX.slash(h.visual, c, 1.1, 2.8, 0.8); h._deal(foe, float(s.m) * k, h.facing(), 3.0, true, s.el, "stun", true); h.hitstop(0.06)
## Точка, куда можно безопасно переместиться (внутри проходимой области)
func safe(p: Vector3, old: Vector3) -> Vector3:
	var map := h.get_world_3d().navigation_map; var q := NavigationServer3D.map_get_closest_point(map, p); if q.distance_to(p) > 5.0: return old
	return loc().ground(q)
func shield(s: Dictionary, k: float) -> void:
	h.shield = h.mhp * float(s.v) * k; h.shield_max = h.shield; h.shield_t = s.dur; h.shield_sk = s; if s.has("heal"): h.heal(h.mhp * float(s.heal))
	Sound.at("shield", h); (h._bub.material_override as ShaderMaterial).set_shader_parameter("color", RiftData.ELEM[s.el][1]); FX.particles(h.global_position + Vector3.UP, "glow", RiftData.ELEM[s.el][1], 20, 0.7, 2.0, 0.2)
func _trail(t: float) -> void:
	while t > 0.0 and alive():
		await wait(0.09)
		t -= 0.09; if alive() and h.velocity.length() > 2.0: FX.particles(h.global_position + Vector3.UP, "glow", h.col(), 3, 0.35, 0.5, 0.5)
func summon(s: Dictionary, k: float) -> void: var a := RiftAlly.new(); a.kind = s.ally; a.h = h; a.mul = float(s.m) * k; a.life = float(s.dur); var p := safe(h.global_position + h.facing() * 1.6, h.global_position); loc().add_child(a); a.global_position = p; RFX.wave(p, 2.0, RiftData.ELEM[s.el][1]); Sound.at("summon", h)
func rain(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; var foe: Foe = h.foe_near(18.0); var ce := foe.global_position if foe else h.global_position + h.facing() * 6.0
	for i in int(s.cnt):
		if not alive(): return
		var L := loc().enemies(); var p := ce + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * float(s.r) * 0.8; if i % 2 == 0 and L.size() > 0: var e: Foe = L.pick_random(); if e.global_position.distance_to(ce) < float(s.r) * 1.6: p = e.global_position
		_meteor(loc().ground(p), over(float(s.m) * k), 2.2 if s.get("big", false) else 1.7, c, s); await wait(0.11)
func _meteor(p: Vector3, m: float, r: float, c: Color, s: Dictionary) -> void:
	var n := Node3D.new(); loc().add_child(n); var o := p + Vector3(randf_range(-3, 3), 13, randf_range(-3, 3)); n.global_position = o; var g := RFX.quad("glow", c, Vector2.ONE * (1.5 if s.get("big", false) else 0.8), false); n.add_child(g); var tr := RFX.beam(o, o + (o - p).normalized() * 3.0, c, 0.1, 0.4); tr.reparent(n)
	if s.get("big", false): var b := MeshInstance3D.new(); b.mesh = load("res://art/meshes/rock_c.res"); b.scale = Vector3.ONE * 0.45; n.add_child(b)
	var tw := n.create_tween(); tw.tween_property(n, "global_position", p, 0.42); await tw.finished
	if alive(): h._area(p, r, m, s.get("fx", ""), s.el, 5.0, true); RFX.boom(p + Vector3.UP * 0.4, r, c); Sound.at("boom" if s.el == "fire" else "ice", n, -5.0, randf_range(0.9, 1.2))
	n.queue_free()
func blades(s: Dictionary, k: float) -> void: for i in int(s.cnt): RiftShot.fire(h, h.global_position + Vector3.UP * 1.1, Vector3(sin(i * TAU / s.cnt), 0, cos(i * TAU / s.cnt)) * 15.0, {m = float(s.m) * k, el = s.el, kind = "blade" if s.el != "void_" else "orb", back = true, pierce = true, ghost = true, life = 1.1, leech = s.get("leech", 0.0), wide = 0.7})
func multi(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; var home := h.global_position; h.inv_t = 0.12 * int(s.cnt) + 0.6; h.busy = h.inv_t - 0.2
	for i in int(s.cnt):
		if not alive(): return
		var L := loc().enemies().filter(func(e: Foe) -> bool: return e.global_position.distance_to(home) < 13.0); if L.is_empty(): break
		var e: Foe = L[i % L.size()]; var a := randf() * TAU; FX.particles(h.global_position + Vector3.UP, "glow", c, 6, 0.3, 1.5, 0.3); h.global_position = safe(e.global_position + Vector3(sin(a), 0, cos(a)) * (1.5 + e.radius), h.global_position); h.face_now(e.global_position); h.visual.play(["sword1", "sword2", "sword4", "spinkick"][i % 4], 0.02, 2.2, true); RFX.slash(h.visual, c, 1.1, 3.0, randf_range(-1.2, 1.2)); h._deal(e, over(float(s.m) * k), h.facing(), 1.0, i % 3 == 0, s.el, s.get("fx", "") if i == int(s.cnt) - 1 else "", true); Sound.at("swing", h, -4.0, 1.4); Sound.at("hit", h, -6.0, 1.2); await wait(0.11)
	if alive(): h._area(h.global_position, 4.0, over(1.5 * k), s.get("fx", ""), s.el, 6.0, true); FX.burst(h.global_position + Vector3.UP, 4.0, c); Sound.at(snd(s.el), h)
func lightning(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; var p := h.global_position + Vector3.UP * 1.3 + h.facing() * 0.4; var seen := {}; Sound.at("volt", h, 1.0)
	for i in int(s.cnt):
		if not alive(): return
		var best: Foe = null; var bd := 11.0 if i == 0 else 7.5
		for e: Foe in loc().enemies(): var q := e.global_position.distance_to(p); if not seen.has(e) and q < bd: bd = q; best = e
		if best == null: if i == 0: RFX.bolt(p, p + h.facing() * 7.0, c)
		if best == null: return
		seen[best] = 1; var t := best.global_position + Vector3.UP * maxf(1.1, best.fly); RFX.bolt(p, t, c); RFX.light(t, c, 4.0, 5.0, 0.2); h._deal(best, float(s.m) * k * pow(0.88, i), (best.global_position - h.global_position).normalized(), 2.0, true, s.el, s.get("fx", ""), true); p = t; await wait(0.07)
func slow(v: float, t: float) -> void: slowed = t; slow_k = v; Sound.at("slow", h, 2.0); RFX.wave(h.global_position, 14.0, Color("#b0a0ff"), 0.9); RiftHud.instance.tint(Color("#5a4ac0"), t)
func tele(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; Sound.at("tele", h, 1.0); var up: Array = []; var thrown: Array = []
	for e: Foe in loc().enemies(): if e.global_position.distance_to(h.global_position) < float(s.r) and up.size() < int(s.cnt): up.append(e); e.held = 1.0; RFX.wave(e.global_position, 1.2, c)
	for b: Breakable in get_tree().get_nodes_in_group("breakable"): if not b.fixed and b.global_position.distance_to(h.global_position) < float(s.r) and thrown.size() < 4: thrown.append(b)
	while thrown.size() < 3: var r := MeshInstance3D.new(); r.mesh = load("res://art/meshes/rock_c.res"); r.scale = Vector3.ONE * 0.4; loc().add_child(r); r.global_position = h.global_position + Vector3(randf_range(-2.5, 2.5), 0.1, randf_range(-2.5, 2.5)); thrown.append(r)
	for i in thrown.size():
		var n: Node3D = thrown[i]; var a := i * TAU / thrown.size(); if n is Breakable: n.lift()
		n.create_tween().tween_property(n, "global_position", h.global_position + Vector3(sin(a) * 1.6, 2.4, cos(a) * 1.6), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(0.75)
	if not alive(): return
	for i in thrown.size():
		if not is_instance_valid(thrown[i]): continue
		var n: Node3D = thrown[i]
		var L := loc().enemies(); var t := h.global_position + h.facing() * 8.0; var e: Foe = null; if L.size() > 0: L.sort_custom(func(a: Foe, b: Foe) -> bool: return a.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position)); e = L[i % mini(L.size(), 3)]; t = e.global_position + Vector3.UP
		var tw := n.create_tween(); tw.tween_property(n, "global_position", t, 0.2); tw.tween_callback(func() -> void: if alive(): h._area(t - Vector3.UP, 1.7, float(s.m) * 0.4 * k, "", s.el, 5.0, true); RFX.debris(t, Color(0.4, 0.38, 0.36), 6, 0.25); Sound.at("smash_", n, -4.0); drop(n))
	for i in up.size(): if is_instance_valid(up[i]) and not up[i].dead: up[i].held = 0.0; up[i].slam = float(s.m) * k; up[i].slam_by = h
func drop(n: Node3D) -> void:
	if n is Breakable: n.hurt(999, Vector3.UP)
	else: n.queue_free()
func orbital(s: Dictionary, k: float) -> void:
	var c: Color = RiftData.ELEM[s.el][1]; var foe: Foe = h.foe_near(20.0); var p := foe.global_position if foe else h.global_position + h.facing() * 5.0; var t := float(s.dur); var n := RFX.beam(p, p + Vector3.UP * 30.0, c, 0.75, t); var fl := RFX.quad("glow", Color(c, 0.9), Vector2.ONE * 7.0); n.add_child(fl); fl.position.y = -14.9; Sound.at("beam", h, 2.0); var tick := 0.0
	while t > 0.0 and alive():
		await tick
		var d := get_physics_process_delta_time(); t -= d; tick -= d; foe = null; var bd := 14.0; for e: Foe in loc().enemies(): var q := e.global_position.distance_to(p); if q < bd: bd = q; foe = e
		if foe: p = p.move_toward(foe.global_position, 6.5 * d)
		if is_instance_valid(n): n.global_position = p + Vector3.UP * 15.0; n.scale = Vector3(1, 1, 1) * (1.0 + 0.08 * sin(t * 40.0)); n.scale.y = 1.0
		if tick <= 0.0: tick = 0.2; h._area(p, s.r, over(float(s.m) * k / (float(s.dur) / 0.2)), "burn", s.el, 0.5, true); RFX.wave(p, s.r, c, 0.3); h.cam.shake(0.08); FX.particles(p + Vector3.UP * 0.3, "glow", c, 6, 0.6, 4.0, 0.4, 3.0)
func hole(s: Dictionary, k: float) -> void:
	var foe: Foe = h.foe_near(16.0); var p := (foe.global_position if foe else h.global_position + h.facing() * 6.0) + Vector3.UP * 1.6; var n := Node3D.new(); loc().add_child(n); n.global_position = p; var c := Color("#b46aff"); var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.9; sm.height = 1.8; var bm := StandardMaterial3D.new(); bm.albedo_color = Color.BLACK; bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.material = bm; b.mesh = sm; n.add_child(b)
	for i in 3: var q := RFX.quad("ring", Color(c.lightened(0.2 * i), 0.9), Vector2.ONE * (3.4 + i * 1.1)); q.rotation = Vector3(0.4 + 0.2 * i, 0, 0.3 * i); n.add_child(q); q.create_tween().set_loops().tween_property(q, "rotation:y", TAU, 0.9 + 0.4 * i).from(0.0)
	n.scale = Vector3.ONE * 0.1; n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.4); Sound.at("hole", n, 2.0); var t := float(s.dur); var tick := 0.0
	while t > 0.0 and alive():
		await tick
		var d := get_physics_process_delta_time(); t -= d; tick -= d
		for e: Foe in loc().enemies(): var to := n.global_position - e.global_position; to.y = 0.0; if to.length() < float(s.r) and to.length() > 0.6: e.kb = to.normalized() * (7.0 if not e.k.has("ph") else 2.2); if not e.k.has("ph"): e.stagger(0.3)
		if tick <= 0.0: tick = 0.25; h._area(p - Vector3.UP * 1.6, 3.2, float(s.m) * 0.4 * k / (float(s.dur) / 0.25), "", s.el, 0.0, true); FX.particles(p, "glow", c, 8, 0.5, 5.0, 0.2, 0.0)
	if alive(): h._area(p - Vector3.UP * 1.6, float(s.r) * 0.75, over(float(s.m) * 0.6 * k), "stun", s.el, 9.0, true); FX.burst(p, float(s.r) * 0.75, c); RFX.boom(p, 5.0, c); Sound.at("boom", n, 2.0, 0.7)
	n.queue_free()
## Урон всем на прямой линии
func line(a: Vector3, dir: Vector3, l: float, w: float, m: float, el: String, eff: String) -> void:
	for e: Foe in loc().enemies(): var to := e.global_position - a; to.y = 0.0; var f := to.dot(dir); if f > -0.5 and f < l and (to - dir * f).length() < w + e.radius: h._deal(e, m, dir, 3.0, true, el, eff, true)
