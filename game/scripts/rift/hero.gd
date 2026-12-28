class_name Hero
extends Player
## Герой Разлома: серии ударов руками, ногами и оружием, блок, отражение, уклонение, прыжок, способности.
signal hp_ch
signal combo_found(id: String, title: String)
static var HIT := {}
var hid := "bran"
var D := {}
var S := {}            # итоговые характеристики
var hp := 100.0
var mhp := 100.0
var energy := 0.0
var men := 100.0
var sk := [1, 1, 1, 1]
var cds := [0.0, 0.0, 0.0, 0.0]
var cdm := [1.0, 1.0, 1.0, 1.0]
var chain := ""
var li := 0
var cur := {}
var buf := ""
var buf_t := 0.0
var blocking := false
var block_t := 0.0
var want_block := false
var counter_t := 0.0
var dodge_t := 9.0
var shield := 0.0
var shield_max := 0.0
var shield_t := 0.0
var shield_sk := {}
var haste := 0.0
var haste_v := 1.0
var slow_t := 0.0      # замедление от врагов (холод)
var stun_t := 0.0
var air := false
var vy := 0.0
var plunge := false
var hits := 0
var hits_t := 0.0
var best_hits := 0
var taken := 0.0
var fx := ""
var phoenix := false
var skill: RiftSkills
var auto := false      # бот в проверках
var _bub: MeshInstance3D
var _aura: CPUParticles3D
var _wind := 0.0
var _late := 0.0

func _ready() -> void:
	if HIT.is_empty(): HIT = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim_hits.json"))
	D = RiftData.HEROES[hid]; setup(hid); collision_layer = 2; collision_mask = 1 | 8; add_to_group("player"); visual.play("idle", 0.0); skill = RiftSkills.new(); skill.h = self; add_child(skill); refresh_stats(); hp = mhp; energy = men * 0.5; dress(visual, hid, true); phoenix = tr_("phoenix") > 0
	_bub = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.05; sm.height = 2.1; sm.radial_segments = 24; sm.rings = 12; _bub.mesh = sm; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/burst.gdshader"); _bub.material_override = mt; _bub.position.y = 0.95; _bub.visible = false; add_child(_bub)
func refresh_stats() -> void: S = Profile.hero_stats(hid); mhp = S.hp; men = S.en; sk = Profile.heroes[hid].sk.duplicate() if Profile.heroes.has(hid) else [1, 1, 1, 1]
func tr_(k: String) -> int: return Profile.tree(hid, k) if Profile.heroes.has(hid) else 0

## Внешность: оружие и металл доспеха зависят от редкости вещей, аура — от ступени возвышения
static func dress(v: CharacterVisual, id: String, fight: bool) -> void:
	var D_: Dictionary = RiftData.HEROES[id]; var G: Dictionary = Profile.heroes[id].gear if Profile.heroes.has(id) else {}; var wr: int = Profile.items[G.weapon].r if G.has("weapon") and Profile.items.has(G.weapon) else 0; var ar: int = Profile.items[G.armor].r if G.has("armor") and Profile.items.has(G.armor) else 0
	var w: String = D_.weapon[1 if wr >= 2 else 0]
	if id in ["yara"]: v.attach("weapon", w, "hand_l", Vector3(0.02, -0.08, 0.04), Vector3(0, 90, 90), 1.0)
	elif id == "eon": v.attach("weapon", w, "hand_r", Vector3(-0.05, -0.22, 0.06), Vector3.ZERO, 1.0)
	else: v.attach("weapon", w, "hand_r", Vector3(-0.02, -0.08, 0.05), Vector3(180, 0, 60) if id != "orvin" else Vector3(0, 0, 80), 1.0 + 0.06 * wr)
	if D_.off == "w_shield": v.attach("off", "w_shield", "lowerarm_l", Vector3(0.05, -0.14, 0.03), Vector3(0, 90, 0), 1.0)
	elif D_.off == "copy": v.attach("off", w, "hand_l", Vector3(0.02, -0.08, 0.05), Vector3(180, 0, -60), 1.0)
	if not fight and id == "yara": pass
	var tint: Color = [Color(1, 1, 1), Color(0.62, 0.82, 1.15), Color(0.95, 0.66, 1.25), Color(1.35, 0.98, 0.42), Color(1.35, 0.5, 0.62)][ar]; var glow: float = [0.0, 0.0, 0.12, 0.25, 0.45][ar]
	for m in v._meshes:
		for i in m.mesh.get_surface_count():
			var b := m.mesh.surface_get_material(i); if m.get_surface_override_material(i): b = m.get_surface_override_material(i)
			if b is StandardMaterial3D and (b as StandardMaterial3D).metallic > 0.3 and ar > 0:
				var c: StandardMaterial3D = b.duplicate(); c.albedo_color = c.albedo_color * tint; c.albedo_color.a = 1.0; c.roughness = maxf(0.2, c.roughness - 0.05 * ar); if glow > 0.0: c.emission_enabled = true; c.emission = RiftData.RCOL[ar]; c.emission_energy_multiplier = glow
				m.set_surface_override_material(i, c)
	var a: int = Profile.asc(id) if Profile.heroes.has(id) else 0
	if a > 0: aura(v, RiftData.ELEM[D_.elem][1], a)
static func aura(v: CharacterVisual, c: Color, a: int) -> void:
	var p := CPUParticles3D.new(); p.amount = maxi(4, int((8 + a * 7) * Settings.density())); p.lifetime = 1.3; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis = Vector3.UP; p.emission_ring_radius = 0.45; p.emission_ring_inner_radius = 0.3; p.emission_ring_height = 0.2; p.direction = Vector3.UP; p.spread = 8.0; p.initial_velocity_min = 0.5; p.initial_velocity_max = 0.8 + a * 0.2; p.gravity = Vector3.ZERO; p.local_coords = false; p.scale_amount_min = 0.4; p.scale_amount_max = 1.0; var q := QuadMesh.new(); q.size = Vector2.ONE * 0.09; var m := RFX.mat("glow", Color(c, 0.9)); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; p.mesh = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(p); p.position.y = 0.1
	if a >= 2: var r := RFX.quad("rune", Color(c, 0.35 + 0.1 * a), Vector2(1.5, 1.5)); v.add_child(r); r.position.y = 0.06; var tw := r.create_tween().set_loops(); tw.tween_property(r, "rotation:y", TAU, 14.0).from(0.0)

func fighting() -> bool: return combat_t > 0.0
func hasted() -> float: return haste_v if haste > 0.0 else 1.0
func col() -> Color: return RiftData.ELEM[D.elem][1]
func loc_() -> Location: return Location.current
func foe_near(r: float) -> Foe: var e := loc_().nearest_enemy(global_position, r); return e as Foe
func _stick() -> Vector2:
	var iv := RiftHud.instance.stick() if RiftHud.instance else Vector2.ZERO; var kv := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	return kv.limit_length() * (0.5 if Input.is_action_pressed("walk") else 1.0) if kv.length() > 0.1 else iv

func _physics_process(d: float) -> void:
	inv_t -= d; combo_t -= d; busy -= d; combat_t -= d; counter_t -= d; dodge_t += d; buf_t -= d; haste -= d; slow_t -= d; stun_t -= d; hits_t -= d; var q := hasted()
	for i in 4: cds[i] = maxf(0.0, cds[i] - d)
	if hits_t <= 0.0 and hits > 0: hits = 0
	if shield > 0.0: shield_t -= d; if shield_t <= 0.0: shield = 0.0
	_bub.visible = shield > 0.0; if _bub.visible: (_bub.material_override as ShaderMaterial).set_shader_parameter("fade", 0.35 + 0.4 * shield / maxf(1.0, shield_max))
	if dead: apply_move(Vector3.ZERO, d); return
	if combat_t <= 0.0 and hp < mhp: hp = minf(mhp, hp + d * mhp * 0.03)
	stamina = minf(100.0, stamina + d * (26.0 if not blocking else 6.0) * (1.0 if busy <= 0.0 else 0.5)); energy = minf(men, energy + d * (2.2 + 0.3 * tr_("flow")))
	visual.set_rate(q if busy > 0.0 else 1.0)
	if locked: blocking = false; super._physics_process_locked(d); return
	var foe := foe_near(14.0); if foe: combat_t = maxf(combat_t, 2.5)
	visual.look.target = foe; var iv := _stick(); var dir := Basis(Vector3.UP, cam.yaw) * Vector3(iv.x, 0, iv.y); var mag := minf(iv.length(), 1.0); var spd: float = S.spd * q * (0.55 if slow_t > 0.0 else 1.0)
	if stun_t > 0.0: apply_move(Vector3.ZERO, d); return
	if air: _air(d, dir, mag, spd); return
	if strike > 0.0:
		strike -= d * q
		if strike <= 0.0: _hit_now()
	if busy > 0.0:
		var v := Vector3.ZERO
		if inv_t > 0.0 and dodge_v != Vector3.ZERO: v = dodge_v
		elif strike > 0.0 and foe and not cur.has("shot"):
			var to := foe.global_position - global_position; to.y = 0.0
			if to.length() < 6.5: face_dir(to, d, 20.0); if to.length() > 1.25 + foe.radius: v = to.normalized() * float(cur.get("l", 3.0)) * q
		elif foe and cur.has("shot"): face_dir(foe.global_position - global_position, d, 16.0); if mag > 0.3: v = dir * spd * 0.35
		apply_move(v, d); return
	dodge_v = Vector3.ZERO
	if buf != "" and buf_t > 0.0: var b := buf; buf = ""; press(b); return
	blocking = want_block and stamina > 1.0
	if blocking:
		block_t += d; combat_t = 3.0; if foe: face_dir(foe.global_position - global_position, d, 12.0)
		apply_move(dir * 1.3, d); visual.play("block", 0.1); return
	block_t = 0.0
	if mag > 0.12:
		var v := lerpf(1.2, spd, smoothstep(0.35, 0.95, mag)); face_dir(dir, d, 12.0); apply_move(dir.normalized() * v, d); locomotion(v); footsteps(d, v)
	else:
		apply_move(Vector3.ZERO, d)
		if foe and foe.global_position.distance_to(global_position) < 10.0: face_dir(foe.global_position - global_position, d, 6.0); visual.play("guard")
		else: visual.play("idle")
	if not is_on_floor() and velocity.y < -4.0: air = true; vy = velocity.y
	_scan -= d
	if _scan <= 0.0: _scan = 0.12; _find_near()

# --- прыжок и удар с воздуха ---
func jump() -> void:
	if locked or dead or air or busy > 0.0 and strike > 0.0 or stun_t > 0.0 or stamina < 8.0: return
	stamina -= 8.0; air = true; vy = 6.6; plunge = false; busy = 0.0; strike = -1.0; blocking = false; visual.play("jump", 0.06, 1.2, true); Sound.at("dodge", self, -9.0, 1.3)
func _air(d: float, dir: Vector3, mag: float, spd: float) -> void:
	vy -= (17.0 if not plunge else 60.0) * d; var v := dir * minf(spd, 5.4) * (mag if not plunge else 0.0); velocity = Vector3(v.x + kb.x, vy, v.z + kb.z); kb = kb.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * d)); floor_snap_length = 0.0; move_and_slide(); floor_snap_length = 0.45
	if mag > 0.2: face_dir(dir, d, 8.0)
	if vy < 0.0 and not plunge: visual.play("fall", 0.2)
	if is_on_floor() and vy <= 0.0:
		air = false; busy = 0.12
		if plunge: plunge = false; busy = 0.4; _area(global_position, 3.2, 1.7, "stun", "phys", 7.0); RFX.wave(global_position, 3.2, col()); RFX.boom(global_position + Vector3.UP * 0.3, 1.8, col()); Sound.at("quake", self, -3.0)
		else: Sound.at("step_stone", self, -8.0, 0.8)
	if global_position.y < -40.0: global_position = loc_().ground(loc_().marker("start").global_position); air = false

# --- удары ---
func attack() -> void: press("L")
func press(k: String) -> void:
	if locked or dead or stun_t > 0.0: return
	if air:
		if not plunge: plunge = true; vy = -9.0; inv_t = maxf(inv_t, 0.3); visual.play("plunge", 0.06, 1.0, true)
		return
	if busy > 0.0:
		if inv_t <= 0.0 or dodge_v == Vector3.ZERO: buf = k; buf_t = 0.55
		return
	blocking = false; if combo_t <= 0.0: chain = ""; li = 0
	chain += k; Foe.note(k)
	if chain.length() > 4: chain = k; li = 0
	var foe := foe_near(18.0); var dist := foe.global_position.distance_to(global_position) if foe else 99.0; var mv := ""; fx = ""; var named := ""
	if D.combos.has(chain): var c: Array = D.combos[chain]; mv = c[0]; fx = c[2]; named = c[1]
	elif k == "H": mv = D.heavy
	else:
		var l: Array = D.near if D.near.size() > 0 and dist < 2.7 else D.light; mv = l[li % l.size()]; li += 1
	if D.near.size() > 0 and k == "H" and dist < 2.3 and named == "": mv = "k3"
	if k == "H" and stamina < 12.0: return
	stamina -= 12.0 if k == "H" else 3.0; cur = RiftData.MOVE[mv].duplicate(); cur.id = mv; cur.finisher = named != ""; var sp: float = cur.sp * (1.12 if hid == "kai" else 1.0); visual.play(cur.a, 0.07, sp, true); visual.set_rate(hasted())
	busy = visual.length(cur.a) / sp * 0.78 / hasted(); strike = float(HIT.get(cur.a, 0.4)) / sp; combo_t = busy + 0.5; combat_t = 4.0; Sound.at("swing", self, -4.0, 0.8 if cur.has("heavy") else 1.05)
	if named != "": _combo_named(named); chain = ""; li = 0
	if foe and dist < 9.0: face_now(foe.global_position)
func _combo_named(t: String) -> void:
	var key := ""; for c: String in D.combos: if D.combos[c][1] == t: key = c
	RFX.text(global_position + Vector3.UP * 2.35, t, col(), 52); energy = minf(men, energy + 4.0)
	if key in D.secret and Profile.heroes.has(hid) and not key in Profile.heroes[hid].combos: Profile.heroes[hid].combos.append(key); Profile.stat("secrets_combo"); Profile.earn(120, 5); combo_found.emit(key, t)
func dmg_mul(e: Foe) -> float:
	var m := 1.0 + 0.08 * tr_("might") + 0.04 * tr_("fury") * floorf(hits / 10.0); if e and e.k.has("ph"): m *= 1.0 + 0.15 * tr_("breaker")
	if e and tr_("execute") > 0 and e.hp < e.max_hp * 0.35: m *= 1.4
	return m
func _hit_now() -> void:
	var m := cur; var cm := 1.0
	if counter_t > 0.0: cm = 2.5; counter_t = 0.0; RFX.text(global_position + Vector3.UP * 2.2, "КОНТРУДАР", Color("#fff0b0"), 58)
	if m.has("shot"): _shoot(m, cm); _finisher(m, null); return
	RFX.slash(visual, Color(col(), 0.9) if m.get("w", false) or m.has("heavy") else Color(1, 1, 1, 0.5), 1.1, float(m.r) * 1.05, randf_range(-0.7, 0.7)); var n := 0; var last: Foe = null
	for e: Foe in loc_().enemies():
		var to := e.global_position - global_position; var up := absf(to.y); to.y = 0.0
		if to.length() < float(m.r) + e.radius and up < 2.6 and (m.c <= -1.0 or facing().dot(to.normalized()) > m.c): n += 1; last = e; _deal(e, m.m * cm, to.normalized(), m.k, m.has("heavy") or cm > 1.0, D.elem if m.get("w", false) else "phys", "")
	for b: Breakable in get_tree().get_nodes_in_group("breakable"): var to := b.global_position - global_position; if absf(to.y) < 2.2 and Vector2(to.x, to.z).length() < float(m.r) + 0.5 and (m.c <= -1.0 or facing().dot(Vector3(to.x, 0, to.z).normalized()) > m.c - 0.2): b.hurt(S.atk * m.m, facing()); n += 1
	if n > 0: Sound.at("hit" if m.get("w", false) else "punch", self); cam.shake(0.11 if m.has("heavy") else 0.045); Settings.buzz(28 if m.has("heavy") else 14); hitstop(0.075 if m.has("heavy") or cm > 1.0 else 0.035)
	_finisher(m, last)
func hitstop(t: float) -> void:
	if auto or Engine.time_scale < 0.9: return
	Engine.time_scale = 0.12; get_tree().create_timer(t, true, false, true).timeout.connect(func() -> void: if Engine.time_scale < 0.2: Engine.time_scale = 1.0)
## Нанести урон одному врагу с учётом крита, вампиризма и счётчика серии
func _deal(e: Foe, mul: float, dir: Vector3, k: float, strong: bool, el: String, eff: String, magic := false) -> float:
	var crit: bool = randf() * 100.0 < S.crit; var v: float = S.atk * mul * dmg_mul(e) * (1.0 + S.pow / 100.0 if magic else 1.0) * (1.8 if crit else 1.0) * randf_range(0.93, 1.07); var done := e.take(v, dir, k, strong, crit, el, eff, magic)
	hits += 1; hits_t = 2.6; best_hits = maxi(best_hits, hits); if not magic: energy = minf(men, energy + (2.4 if not strong else 4.0) * (1.0 + 0.12 * tr_("flow")))
	if S.leech > 0.0: heal(done * S.leech / 100.0)
	return done
func _area(p: Vector3, r: float, mul: float, eff: String, el: String, k := 4.0, magic := false) -> int:
	var n := 0
	for e: Foe in loc_().enemies(): var to := e.global_position - p; to.y = 0.0; if to.length() < r + e.radius: n += 1; _deal(e, mul, to.normalized() if to.length() > 0.05 else facing(), k, true, el, eff, magic)
	for b: Breakable in get_tree().get_nodes_in_group("breakable"): if b.global_position.distance_to(p) < r + 0.5: b.hurt(S.atk * mul, (b.global_position - p).normalized())
	return n
func _finisher(m: Dictionary, last: Foe) -> void:
	var p := global_position + facing() * 1.3; var c := col()
	match fx:
		"stun": _area(p, 2.4, 0.5, "stun", D.elem); RFX.wave(p, 2.4, c)
		"quake": _area(p, 3.4, 1.0, "stun", "phys", 7.0); RFX.wave(p, 3.6, c); RFX.boom(p + Vector3.UP * 0.2, 2.0, c); Sound.at("quake", self, -3.0)
		"fire": _area(p, 2.8, 0.8, "burn", "fire"); RFX.boom(p + Vector3.UP * 0.6, 2.6, RiftData.ELEM.fire[1]); Sound.at("boom", self, -6.0)
		"ice": _area(p, 2.8, 0.7, "freeze", "ice"); RFX.boom(p + Vector3.UP * 0.6, 2.4, RiftData.ELEM.ice[1]); Sound.at("ice", self, -4.0)
		"nova": _area(global_position, 4.4, 1.2, "", D.elem, 7.0); FX.burst(global_position + Vector3.UP, 4.4, c); Sound.at("boom", self, -4.0)
		"wave": RiftShot.fire(self, global_position + Vector3.UP * 0.9 + facing(), facing() * 15.0, {m = 1.5, el = D.elem, wide = 1.5, pierce = true, life = 0.7, kind = "wave"})
		"fan": for i in 5: RiftShot.fire(self, global_position + Vector3.UP * 1.3 + facing() * 0.6, facing().rotated(Vector3.UP, (i - 2) * 0.2) * 20.0, {m = 0.8, el = D.elem, kind = "arrow" if hid == "yara" else "orb"})
		"pierce": RiftShot.fire(self, global_position + Vector3.UP * 1.3 + facing() * 0.6, facing() * 26.0, {m = 2.0, el = D.elem, pierce = true, kind = "power"})
		"volley": for i in 3: get_tree().create_timer(0.1 * i).timeout.connect(func() -> void: if not dead and is_inside_tree(): _shoot({shot = "power", m = 1.1}, 1.0))
		"blades": skill.blades({m = 0.5, cnt = 8, el = D.elem}, 1.0)
		"blink": if last: FX.smoke(global_position + Vector3.UP); global_position = loc_().ground(last.global_position - (last.global_position - global_position).normalized() * -1.5); face_now(last.global_position); _deal(last, 1.2, facing(), 3.0, true, D.elem, "stun"); RFX.slash(visual, c, 1.1, 2.6, 0.8)
		"exec": if last: _deal(last, 1.0 + 2.2 * (1.0 - last.hp / last.max_hp), facing(), 4.0, true, "void_", "")
		"chain": skill.lightning({m = 0.9, cnt = 4, el = "volt", fx = "stun"}, 1.0)
		"beam": var a := global_position + Vector3.UP * 1.2 + facing() * 0.6; RFX.beam(a, a + facing() * 11.0, c, 0.22, 0.2); skill.line(a, facing(), 11.0, 0.9, 1.7, D.elem, "burn")
		"heal": heal(mhp * 0.06); FX.particles(global_position + Vector3.UP, "glow", Color("#a0ffb0"), 14, 0.9, 1.6, 0.2)
		"slow": skill.slow(0.35, 2.0)
		"pull": for e: Foe in loc_().enemies(): var to := global_position + facing() * 2.5 - e.global_position; if to.length() < 8.0: e.kb = to * 2.6; e.stagger(0.6)
	fx = ""
func _shoot(m: Dictionary, cm: float) -> void:
	Foe.note("shot"); var foe := foe_near(20.0); var o := global_position + Vector3.UP * 1.3 + facing() * 0.6; var dir := (foe.global_position + Vector3.UP * (1.1 if foe.fly <= 0.0 else foe.fly) - o).normalized() if foe else facing(); var big: bool = m.shot in ["power", "orb"]; var sp := 26.0 if m.shot in ["arrow", "power"] else 17.0
	RiftShot.fire(self, o, dir * sp, {m = m.m * cm, el = D.elem if m.shot != "arrow" else "phys", kind = m.shot, boom = 1.9 if m.shot == "orb" else 0.0, home = 3.0, tgt = foe, basic = true, fx = {"fire": "burn", "ice": "chill", "volt": "", "void_": "", "light": ""}.get(D.elem, "") if big else ""}); Sound.at("arrow" if m.shot in ["arrow", "power"] else "orb", self, -5.0, 1.3)

func dodge() -> void:
	if locked or dead or air or inv_t > 0.0 and dodge_v != Vector3.ZERO or stamina < 18.0 or stun_t > 0.0: return
	stamina -= 18.0; var iv := _stick(); var dir := Basis(Vector3.UP, cam.yaw) * Vector3(iv.x, 0, iv.y) if iv.length() > 0.2 else -facing(); dir = dir.normalized()
	if iv.length() > 0.2: visual.rotation.y = atan2(dir.x, dir.z)
	dodge_v = dir * (8.4 if hid != "kai" else 10.0) * hasted(); busy = 0.40; inv_t = 0.36; dodge_t = 0.0; strike = -1.0; buf = ""; blocking = false; visual.play("dodge", 0.05, 1.2, true); Sound.at("dodge", self, -4.0)
func use(i: int) -> void:
	if locked or dead or air or stun_t > 0.0: return
	if busy > 0.0 and strike > 0.0: return
	var s: Dictionary = RiftData.SKILLS[D.skills[i]]
	if cds[i] > 0.0: return
	if energy < s.e: RiftHud.instance.message("Не хватает энергии"); Sound.sfx("deny", -10.0); return
	energy -= s.e; cds[i] = float(s.cd) * (1.0 - S.cdr / 100.0) * (1.0 - 0.04 * (sk[i] - 1)); cdm[i] = cds[i]; Profile.stat("casts"); if s.has("ult"): Profile.stat("ults"); RiftRun.bark(hid, 1)
	combat_t = 4.0; blocking = false; dodge_v = Vector3.ZERO; skill.cast(s, sk[i])

func heal(v: float) -> void: hp = minf(mhp, hp + v); hp_ch.emit()
## Удар врага. from — кто бьёт; unb — нельзя заблокировать
func hurt(v: float, dir: Vector3) -> void: strike_by(v, dir, null, false)
func strike_by(v: float, dir: Vector3, from: Foe, unb: bool, eff := "") -> void:
	if dead or locked: return
	if inv_t > 0.0:
		if dodge_t < 0.24 and dodge_v != Vector3.ZERO: _perfect()
		return
	if blocking and not unb and (from == null or facing().dot(-dir) > -0.2):
		if block_t < 0.24: _parry(from); return
		stamina -= v * 1.1; v *= clampf(D.blk - 0.06 * tr_("guard"), 0.03, 1.0); Sound.at("block", self, -2.0); FX.spark(global_position + Vector3.UP * 1.2 + facing() * 0.5, Color("#ffe0a0"), 8); kb = dir * 2.0
		if stamina <= 0.0: blocking = false; want_block = false; stun_t = 0.7; visual.play("stun", 0.1); RFX.text(global_position + Vector3.UP * 2.2, "БЛОК ПРОБИТ", UI.BLOOD); Sound.at("shatter", self)
		if v < 1.0: return
		_lose(v, false); return
	v *= 100.0 / (100.0 + S.def * 4.0)
	if shield > 0.0:
		var a := minf(shield, v); shield -= a; v -= a; FX.spark(global_position + Vector3.UP * 1.2, Color("#a0e0ff"), 8); Sound.at("shield", self, -8.0, 1.4)
		if shield <= 0.0: Sound.at("shatter", self); if shield_sk.has("boom"): _area(global_position, 4.5, shield_sk.boom, "stun", "void_", 7.0, true); FX.burst(global_position + Vector3.UP, 4.5, Color("#c0a0ff"))
		if v < 1.0: return
	if eff == "chill": slow_t = 2.5
	kb = dir * 5.0; _lose(v, true)
func _lose(v: float, flinch: bool) -> void:
	hp -= v; taken += v; hits = 0; combat_t = 5.0; inv_t = 0.35; cam.shake(0.13); Settings.buzz(50); Sound.at("hurt", self, -4.0, 1.0 if D.cls in ["Охотник", "Хранительница", "Легендарный"] else 0.72); hp_ch.emit(); if RiftHud.instance: RiftHud.instance.flash()
	if hp <= 0.0:
		if phoenix: phoenix = false; hp = mhp * 0.5; inv_t = 2.5; FX.burst(global_position + Vector3.UP, 6.0, Color("#ffb050")); RFX.text(global_position + Vector3.UP * 2.3, "ФЕНИКС", Color("#ffb050")); _area(global_position, 6.0, 2.0, "burn", "fire", 8.0, true); Sound.at("light", self); return
		hp = 0.0; dead = true; blocking = false; Engine.time_scale = 1.0; visual.set_rate(1.0); visual.play("death", 0.1, 1.0, true); visual.emotion("pain"); died.emit()
	elif flinch and busy <= 0.0: visual.play("hit", 0.05, 1.3, true); busy = 0.26; strike = -1.0
	elif hp < mhp * 0.3 and _late <= 0.0: _late = 1.0; RiftRun.bark(hid, 3)
func _parry(from: Foe) -> void:
	Profile.stat("parries"); inv_t = 0.5; counter_t = 1.6; energy = minf(men, energy + 14.0); stamina = minf(100.0, stamina + 25.0); visual.play("parry", 0.04, 1.2, true); busy = 0.22; Sound.at("parry", self, 2.0); FX.spark(global_position + Vector3.UP * 1.3 + facing() * 0.6, Color("#fff4c0"), 18); RFX.light(global_position + Vector3.UP * 1.4 + facing(), Color("#fff0c0"), 5.0, 6.0, 0.25); RFX.text(global_position + Vector3.UP * 2.25, "ОТРАЖЕНИЕ", Color("#fff0b0")); Settings.buzz(35)
	if from: from.stagger(1.5 if not from.k.has("ph") else 0.9); from.poise -= from.max_hp * 0.05
	slowmo(0.35, 0.35)
func _perfect() -> void:
	if counter_t > 1.0: return
	Profile.stat("perfects"); counter_t = 1.3; energy = minf(men, energy + 10.0); RFX.text(global_position + Vector3.UP * 2.25, "ИДЕАЛЬНО", Color("#a0e8ff")); Sound.at("slow", self, -6.0, 1.3); slowmo(0.4, 0.45)
func slowmo(k: float, t: float) -> void:
	if auto: return
	Engine.time_scale = k; get_tree().create_timer(t, true, false, true).timeout.connect(func() -> void: if absf(Engine.time_scale - k) < 0.02: Engine.time_scale = 1.0)
func revive() -> void: dead = false; busy = 0.0; hp = mhp; energy = men; visual.play("idle", 0.0, 1.0, true); visual.emotion(""); inv_t = 3.0; hp_ch.emit()
func lock(on: bool) -> void:
	locked = on; busy = 0.0; strike = -1.0; buf = ""; want_block = false; blocking = false; move_to = Vector3.INF; if on: visual.play("idle")

func _find_near() -> void:
	near = null; var best := 2.5
	for n: Node3D in get_tree().get_nodes_in_group("rift_use"): if n.call("can_use"): var p := n.global_position - global_position; var q := Vector2(p.x, p.z).length(); if q < best and absf(p.y) < 2.4: best = q; near = n
func interact() -> void:
	if locked or dead or busy > 0.0 or not is_instance_valid(near): return
	face_now(near.global_position); visual.play("interact", 0.15, 1.4, true); busy = 0.5; var n := near; get_tree().create_timer(0.3).timeout.connect(func() -> void: if is_instance_valid(n): n.call("use", self))
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("attack"): press("L")
	elif e.is_action_pressed("heavy"): press("H")
	elif e.is_action_pressed("dodge"): dodge()
	elif e.is_action_pressed("jump"): jump()
	elif e.is_action_pressed("interact"): interact()
	elif e.is_action_pressed("block"): want_block = true
	elif e.is_action_released("block"): want_block = false
	else: for i in 4: if e.is_action_pressed("skill%d" % (i + 1)): use(i)
