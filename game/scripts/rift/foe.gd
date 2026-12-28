class_name Foe
extends Enemy
## Противники и боссы Разлома. Роли: grunt, guard (блокирует), dodger (уклоняется), shooter (держит дистанцию), brute, beast, caster, boss.
## Запоминают манеру игрока (habit) и подстраиваются: щит против лёгких серий, уклонение от выстрелов, рывок к стрелку.
static var habit := {L = 0.0, H = 0.0, shot = 0.0}
var id := ""
var lvl := 1
var tier := 0
var champ := false      # усиленный враг
var clone := false
var fly := 0.0
var held := 0.0
var slam := 0.0
var slam_by: Hero
var air_y := 0.0
var frozen := 0.0
var chill := 0.0
var stun := 0.0
var burn := 0.0
var burn_v := 0.0
var poise := 100.0
var guard_t := 0.0
var broken := 0.0
var inv := 0.0
var ts := 1.0
var bossy := false
var act := ""
var act_t := 0.0
var _w := 0.0
var _dir := Vector3.ZERO
var _done := false
var _n := 0
var _seen := false
var _ov := Color(0, 0, 0, 0)
var _spot := Vector3.ZERO
var _low := false
var _react := 0.0
var _stuck := 0.0
var _last_p := Vector3.ZERO

func _ready() -> void:
	bossy = RiftData.BOSS.has(id); k = (RiftData.BOSS[id] if bossy else RiftData.FOES[id]).duplicate(); setup(k.get("vis", id)); fly = k.get("fly", 0.0); visual.scale = Vector3.ONE * float(k.sc) * (1.14 if champ else 1.0); visual.position.y = fly * 0.45 if fly > 0.0 else 0.0
	collision_layer = 8; collision_mask = 1 | 8; add_to_group("enemy"); home = global_position; var p: float = RiftData.DIFF[tier][1]; max_hp = float(k.hp) * (3.4 if bossy else 1.7) * (1.0 + 0.15 * (lvl - 1)) * p * (2.4 if champ else 1.0) * (0.12 if clone else 1.0); hp = max_hp
	k.d = float(k.dmg) * 1.3 * (1.0 + 0.105 * (lvl - 1)) * (1.0 + (p - 1.0) * 0.55) * (1.25 if champ else 1.0) * (0.45 if clone else 1.0); k.dfn = float(k.def) + lvl * 0.4; poise = max_hp * 0.17; radius = 0.6 if k.get("vis", id) == "wolf" else 0.32 * float(k.sc); cd = randf_range(0.6, 1.8); spin = [-1.0, 1.0].pick_random(); aggro = 15.0
	if visual.is_wolf: (get_child(1) as CollisionShape3D).position.y = 0.86
	elif float(k.sc) > 1.2: ((get_child(1) as CollisionShape3D).shape as CapsuleShape3D).radius = 0.42
	if k.has("wpn"): visual.attach("weapon", k.wpn, "hand_r", Vector3(-0.02, -0.08, 0.05), Vector3(180, 0, 60) if not str(k.wpn).begins_with("w_staff") else Vector3(0, 0, 80), 1.15)
	if k.has("shield"): visual.attach("off", "w_shield", "lowerarm_l", Vector3(0.05, -0.14, 0.03), Vector3(0, 90, 0), 1.0)
	if champ or bossy: Hero.aura(visual, Color(k.col), 2 if bossy else 1)
	if clone: visual.ghost(0.45)
	RFX.wave(global_position, 1.6, Color(k.col), 0.5); FX.particles(global_position + Vector3.UP, "glow", Color(k.col), 18, 0.7, 2.0, 0.22, 1.5); visual.scale *= 0.05; create_tween().tween_property(visual, "scale", Vector3.ONE * float(k.sc) * (1.14 if champ else 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not bossy: _make_bar(); _bar.position.y = (2.15 if not visual.is_wolf else 1.5) * float(k.sc) + fly * 0.5
func col() -> Color: return Color(k.col)
func h() -> Hero: return Location.current.player as Hero
func floating() -> bool: return k.has("hover")
func busy_() -> bool: return st in [S.WIND, S.RECOVER]
static func note(key: String) -> void:
	for q: String in habit: habit[q] *= 0.93
	habit[key] = minf(8.0, habit[key] + 1.0)
func mv(v: Vector3, d: float) -> void: apply_move(v * ts, d)

func _physics_process(d0: float) -> void:
	if dead: apply_move(Vector3.ZERO, d0); return
	frozen -= d0; stun -= d0; chill -= d0; broken -= d0; inv -= d0; _react -= d0; ts = 1.0; if RiftSkills.slowed > 0.0: ts = RiftSkills.slow_k * (2.0 if bossy else 1.0)
	if chill > 0.0: ts *= 0.6
	if frozen > 0.0: ts = 0.0
	visual.set_rate(maxf(ts, 0.0001)); var d := d0 * ts; _paint(d0)
	if burn > 0.0: burn -= d0; _burn(d0)
	if dead: return
	if _in_air(d0): return
	if frozen > 0.0: mv(Vector3.ZERO, d0); return
	t -= d; cd -= d; _tele -= d; guard_t -= d; var pl := h()
	if pl == null or pl.locked: mv(Vector3.ZERO, d0); _idle_anim(); return
	var foe_p := aim_at(); var to := foe_p.global_position - global_position; to.y = 0.0; var dist := to.length()
	if visual.look: visual.look.target = pl
	if stun > 0.0: _token(false); visual.play("stun", 0.15); mv(Vector3.ZERO, d0); st = S.CIRCLE; t = 0.2; return
	if pl.dead: st = S.IDLE; mv(Vector3.ZERO, d0); visual.play("victory" if bossy else "idle"); return
	if Location.current.id == "w_lava" and global_position.y < -0.75 and not bossy: take(max_hp * 0.4 * d0, Vector3.ZERO, 0.0, false, false, "fire", "", true)
	if dead: return
	match st:
		S.IDLE:
			_idle_anim(); mv(Vector3.ZERO, d0)
			if dist < aggro: _wake()
		S.CHASE:
			face_dir(to, d); _react_to(pl, dist)
			if k.has("ph") and "blink" in k.ph[phase] and _tele < 0.0 and dist > 6.0: _start("blink"); return
			var rng := ranged(); if dist < (8.5 if rng else float(k.reach) + 1.3): st = S.CIRCLE; t = randf_range(0.2, 0.9)
			elif bossy and cd <= 0.0 and dist < 14.0: _choose(dist)
			_go(nav_dir(foe_p.global_position), float(k.spd) * (1.35 if habit.shot > 5.0 and not rng else 1.0), d0); _unstick(d0, foe_p.global_position)
		S.CIRCLE: _circle(pl, to, dist, d0, d)
		S.WIND: _act(pl, to, dist, d0, d)
		S.RECOVER:
			_idle_anim(); mv(Vector3.ZERO, d0); if t < 0.0: st = S.CIRCLE; t = randf_range(0.4, 1.0)
		S.STAGGER:
			mv(Vector3.ZERO, d0); if t < 0.0: st = S.CIRCLE; t = 0.4; cd = maxf(cd, 0.35)
func ranged() -> bool: return k.get("ai", "boss") in ["shooter", "caster"]
## Кого атаковать: героя или его призванного союзника, если тот ближе
func aim_at() -> Node3D:
	var pl := h(); var b: Node3D = pl; var q := global_position.distance_to(pl.global_position) * (0.65 if bossy else 1.0)
	for a: Node3D in get_tree().get_nodes_in_group("rift_taunt"): var z := global_position.distance_to(a.global_position) * 1.1; if z < q: q = z; b = a
	return b
func _unstick(d: float, to: Vector3) -> void:
	# застрял за препятствием — перейти к ближайшей точке сетки у игрока
	_stuck += d; if _stuck < 2.5: return
	_stuck = 0.0; if global_position.distance_to(_last_p) < 0.5: FX.smoke(global_position + Vector3.UP, Color(col(), 0.5), 8); global_position = Location.current.ground(NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, to + (global_position - to).normalized() * 4.0))
	_last_p = global_position
func _wake() -> void:
	if st != S.IDLE: return
	st = S.CHASE; Sound.at("growl" if visual.is_wolf else ("wraith" if floating() else "alert"), self, -4.0)
	for e: Foe in Location.current.enemies(): if e != self and e.st == S.IDLE and e.global_position.distance_to(global_position) < 9.0: e.st = S.CHASE
func _idle_anim() -> void: visual.play("hover" if floating() or fly > 0.0 else ("idle" if visual.is_wolf else "guard"))
func _go(dir: Vector3, v: float, d: float, strafe := false) -> void:
	mv(dir * v, d)
	if floating() or fly > 0.0: visual.play("hover")
	elif visual.is_wolf: visual.play("run" if v > 2.5 else "walk", 0.2, v / (5.0 if v > 2.5 else 1.4))
	elif strafe: visual.play("walk", 0.2, 0.9)
	else: locomotion(v)
	if not floating() and fly <= 0.0: footsteps(d, v, -20.0 if not bossy else -8.0)

func _circle(pl: Hero, to: Vector3, dist: float, d0: float, d: float) -> void:
	face_dir(to, d, 11.0); _react_to(pl, dist)
	if guard_t > 0.0: visual.play("block", 0.1); mv(Vector3.ZERO, d0); if guard_t < 0.12 and dist < 2.4 and randf() < 0.5: cd = 0.0
	if guard_t > 0.0: return
	var rng := ranged(); var keep := 8.0 if rng else (2.4 + float(k.reach) * 0.25 if not bossy else float(k.reach) + 0.4); var side := to.normalized().cross(Vector3.UP) * spin; var pull := clampf(dist - keep, -1.0, 1.0); if rng and habit.L > 4.0: pull = clampf(dist - 10.0, -1.0, 1.0)
	_go((side * (0.9 if not bossy else 0.5) + to.normalized() * pull * (1.4 if pull < 0.0 else 1.0)).normalized(), minf(float(k.spd) * (0.5 if not rng else 0.8), 2.4), d0, true)
	if dist > keep + 5.0: st = S.CHASE
	if t < 0.0: t = randf_range(0.7, 1.6); if randf() < 0.45: spin = -spin
	if cd <= 0.0 and (bossy or _token(true)): _choose(dist)
## Ответ на действия игрока: блок, отскок
func _react_to(pl: Hero, dist: float) -> void:
	if _react > 0.0 or pl.strike <= 0.0 and pl.busy <= 0.0: return
	_react = 0.45; var ai: String = k.get("ai", "boss"); var L: float = habit.L; var far := pl.cur.has("shot") and dist > 4.0
	if ai in ["guard"] and pl.strike > 0.0 and (dist < 3.4 or far) and randf() < 0.28 + 0.06 * L: guard_t = randf_range(0.6, 1.2); st = S.CIRCLE; t = 1.0; visual.play("block", 0.08)
	elif ai in ["dodger", "beast"] and pl.strike > 0.0 and (dist < 3.0 or far) and randf() < 0.24 + 0.05 * (L + habit.shot):
		var s := (global_position - pl.global_position).normalized().cross(Vector3.UP) * spin; kb = s * 11.0; inv = 0.3; Sound.at("dodge", self, -8.0)
		if not visual.is_wolf: visual.play("dodge", 0.05, 1.3, true)
	elif ai == "boss" and phase >= 1 and randf() < 0.10 + 0.03 * L and dist < 3.4 and pl.strike > 0.0: guard_t = 0.7; st = S.CIRCLE; t = 0.8

func _choose(dist: float) -> void:
	var L: Array = k.ph[phase] if bossy else k.atk; var ok: Array = []
	for a: String in L:
		var melee: bool = RiftData.MOVE.has(a) or a in ["claw", "bite"]
		if melee and dist < float(k.reach) + 3.0:
			ok.append(a)
			if bossy: ok.append(a)
		elif not melee and (dist > 3.0 or a in ["slam", "nova", "roots", "rain", "blink", "clone", "shot5", "shot3", "shot"]): if a != "slam" or dist < 5.0: ok.append(a)
	ok = ok.filter(func(a: String) -> bool: return a != act or L.size() < 2); if ok.is_empty(): cd = 0.3; _token(false); st = S.CHASE; return
	if "clone" in ok and get_tree().get_nodes_in_group("enemy").size() > 4: ok.erase("clone")
	if ok.is_empty(): cd = 0.3; return
	_start(ok.pick_random())
func anim_(a: String, dur: float) -> void:
	# растянуть анимацию так, чтобы удар пришёлся на момент dur
	var hit := float(Hero.HIT.get(a, visual.length(a) * 0.5)); visual.play(a, 0.12, clampf(hit / maxf(0.05, dur), 0.35, 3.0), true)
func _start(a: String) -> void:
	st = S.WIND; act = a; act_t = 0.0; _done = false; _n = 0; _seen = false; var pl := h(); var f := (0.9 - 0.12 * phase) if bossy else (1.0 if tier == 0 else 0.88); _dir = aim_at().global_position - global_position; _dir.y = 0.0; _dir = _dir.normalized(); _spot = pl.global_position; var c := Color(1, 0.16, 0.1)
	match a:
		"claw": _w = 0.55 * f; anim_("claw", _w)
		"bite": _w = 0.5 * f; visual.play("run", 0.1, 1.5)
		"slam": _w = 0.95 * f; anim_("smash", _w); _spot = Location.current.ground(global_position + _dir * float(k.reach) * 0.7); RFX.warn(_spot, 2.5 * float(k.sc), _w)
		"charge": _w = 0.85 * f; visual.play("guard", 0.1, 2.0); RFX.warn_line(global_position, _dir, 1.7, 11.0, _w)
		"shot", "shot3", "shot5": _w = 0.7 * f; anim_("cast1", _w); FX.particles(global_position + Vector3.UP * (1.2 + fly * 0.4), "glow", col(), 14, 0.6, 1.0, 0.3)
		"rain": _w = 0.7 * f; anim_("ult", 0.9)
		"nova": _w = 1.15 * f; anim_("smash", _w); RFX.warn(global_position, 5.6, _w); RFX.text(global_position + Vector3.UP * 2.6 * float(k.sc), "ПРЫГАЙ!", c, 64)
		"line": _w = 0.9 * f; anim_("smash", _w); RFX.warn_line(global_position, _dir, 2.0, 12.0, _w)
		"roots": _w = 1.0 * f; anim_("cast1", 0.5); _spot = Location.current.ground(pl.global_position + pl.velocity * 0.35); RFX.warn(_spot, 1.9, _w)
		"beam": _w = 1.0 * f; anim_("cast1", 0.8); RFX.warn_line(global_position, _dir, 1.2, 15.0, _w)
		"leap": _w = 0.45 * f; visual.play("jump", 0.1, 0.8, true)
		"blink": _w = 0.4; visual.play("cast1", 0.1, 1.5, true); FX.smoke(global_position + Vector3.UP, Color(col(), 0.6), 10); _tele = randf_range(6.0, 9.0)
		"clone": _w = 0.8; anim_("ult", 0.8)
		"hole": _w = 1.0; anim_("ult", 0.9); RFX.warn(_spot, 4.6, _w, Color("#a040ff"))
		_: _w = 0.62 * f * (1.25 if RiftData.MOVE[a].has("heavy") else 1.0); anim_(RiftData.MOVE[a].a, _w)
	if a in ["claw", "bite", "p1", "p3", "k1", "k2", "s1", "s2", "s3", "s4"]: FX.particles(visual.bone_pos("hand_r") if not visual.is_wolf else global_position + Vector3.UP, "glow", Color("#ff5a3a"), 7, 0.35, 0.9, 0.34) # вспышка перед ударом
	t = _w; Sound.at("growl" if visual.is_wolf else "swing", self, -7.0, 0.7)
func _finish(rec := 0.45) -> void: st = S.RECOVER; t = rec; _token(false); cd = (randf_range(0.5, 1.3) - 0.2 * phase) if bossy else randf_range(1.1, 2.6) * (1.0 - 0.15 * tier); _go_floor()
func _go_floor() -> void: air_y = 0.0; visual.position.y = fly * 0.45 if fly > 0.0 else 0.0
func _hurt_pl(m: float, dir: Vector3, unb := false, eff := "") -> void:
	if _seen: return
	_seen = true; h().strike_by(float(k.d) * m, dir, self, unb, eff if eff != "" else ("chill" if k.has("chill") else ""))
func _hit_circle(p: Vector3, r: float, m: float, unb := true, eff := "") -> void:
	var pl := h(); var v := pl.global_position - p; var up := v.y; v.y = 0.0
	if v.length() < r + 0.2 and up < 1.0: h().strike_by(float(k.d) * m, v.normalized() if v.length() > 0.1 else facing(), self, unb, eff)
	for a: RiftAlly in get_tree().get_nodes_in_group("rift_taunt"): if a.global_position.distance_to(p) < r + 0.3: a.hit(float(k.d) * m)

func _act(pl: Hero, to: Vector3, dist: float, d0: float, d: float) -> void:
	act_t += d; var wound := act_t >= _w; var c := col()
	match act:
		"charge":
			if not wound: face_now(global_position + _dir); mv(Vector3.ZERO, d0)
			else:
				visual.play("run", 0.05, 2.0); mv(_dir * 15.0, d0); FX.particles(global_position + Vector3.UP * 0.5, "glow", c, 2, 0.4, 0.8, 0.5)
				if dist < 1.5 + radius: _hurt_pl(1.5, _dir, false)
				for b: Breakable in get_tree().get_nodes_in_group("breakable"): if b.global_position.distance_to(global_position) < 1.5: b.hurt(999, _dir, true)
				if is_on_wall() and bossy and act_t > _w + 0.15: stagger(1.6); cd = 0.8; RFX.text(global_position + Vector3.UP * 2.4, "ОГЛУШЁН", UI.GOLD)
				elif act_t > _w + 0.72 or is_on_wall() and act_t > _w + 0.15: _finish(0.7)
		"leap":
			if not wound: face_dir(to, d); mv(Vector3.ZERO, d0); _spot = Location.current.ground(pl.global_position)
			else:
				if not _done: _done = true; RFX.warn(_spot, 2.3, 0.6); visual.play("plunge", 0.1, 0.8, true); _dir = _spot - global_position
				var q := (act_t - _w) / 0.6; visual.position.y = maxf(0.0, sin(q * PI) * 2.6); mv(Vector3(_dir.x, 0, _dir.z) / 0.6, d0)
				if q >= 1.0: _hit_circle(global_position, 2.3, 1.3, true); RFX.wave(global_position, 2.4, c); RFX.boom(global_position + Vector3.UP * 0.3, 1.6, c); Sound.at("quake", self, -5.0); _finish(0.55)
		"beam":
			if not wound: face_dir(_dir, d); mv(Vector3.ZERO, d0)
			elif act_t < _w + 1.5:
				if not _done: _done = true; Sound.at("beam", self, 0.0)
				var want := atan2(to.x, to.z); var yw := atan2(_dir.x, _dir.z); yw = rotate_toward(yw, want, d * (0.75 + 0.2 * phase)); _dir = Vector3(sin(yw), 0, cos(yw)); face_now(global_position + _dir); mv(Vector3.ZERO, d0); _n -= 1
				if _n <= 0: _n = 3; var a := global_position + Vector3.UP * 1.1 + _dir * 0.7; RFX.beam(a, a + _dir * 15.0, c, 0.28, 0.02)
				var f := to.dot(_dir); if f > 0.0 and f < 15.0 and (to - _dir * f).length() < 0.75 and pl.global_position.y - global_position.y < 1.4: pl.strike_by(float(k.d) * 0.7, _dir, self, true)
			else: _finish(0.6)
		"rain":
			mv(Vector3.ZERO, d0); face_dir(to, d); var n := (5 + 3 * phase) if bossy else 4
			if wound and act_t > _w + _n * 0.2 and _n < n: _n += 1; _fall(pl.global_position + (pl.velocity * 0.4 if _n % 2 == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))))
			if _n >= n: _finish(0.5)
		"hole":
			mv(Vector3.ZERO, d0)
			if wound:
				if not _done: _done = true; var q := RFX.quad("ring", Color(c, 0.9), Vector2.ONE * 9.0); Location.current.add_child(q); q.global_position = _spot + Vector3.UP * 0.12; q.create_tween().tween_property(q, "scale", Vector3.ONE * 0.1, 2.4); q.create_tween().tween_property(q, "rotation:y", 9.0, 2.4); RFX.fade(q, q.mesh.material, 0.3, 2.2); Sound.at("hole", self)
				var v := _spot - pl.global_position; v.y = 0.0; if v.length() < 9.0 and pl.inv_t <= 0.0: pl.kb = v.normalized() * 4.2
				if act_t > _w + 2.4: _hit_circle(_spot, 3.6, 1.8, true); RFX.boom(_spot + Vector3.UP, 3.6, c); Sound.at("boom", self); _finish(0.7)
		_:
			if not wound:
				if act_t < _w * 0.75 and act not in ["slam", "line", "nova"]: face_dir(to, d, 6.0)
				var rush := Vector3.ZERO; if act in ["p1", "p3", "k1", "k2", "s1", "s2", "s3", "s4", "claw", "bite"] and act_t > _w - 0.32 and dist > 1.1 + radius: rush = facing() * (8.0 if visual.is_wolf else (6.5 if bossy else 5.0))
				mv(rush, d0)
			else:
				if not _done: _done = true; _release(pl, to, dist)
				mv(Vector3.ZERO, d0)
				if act_t > _w + 0.32 and st == S.WIND: _finish(0.35 if bossy else 0.5)
## Момент удара
func _release(pl: Hero, to: Vector3, dist: float) -> void:
	var c := col(); var o := global_position + Vector3.UP * (1.25 + fly * 0.35)
	match act:
		"slam": _hit_circle(_spot, 2.5 * float(k.sc), 1.35, true); RFX.wave(_spot, 2.6 * float(k.sc), c); RFX.boom(_spot + Vector3.UP * 0.2, 1.8, c); RFX.debris(_spot, Color(0.35, 0.33, 0.31), 6, 0.25); Sound.at("quake", self, -3.0)
		"nova": if not pl.air: _hit_circle(global_position, 5.6, 1.5, true)
		"line": _spikes(global_position, _dir); var f := to.dot(_dir); if f > -0.5 and f < 12.0 and (to - _dir * f).length() < 1.25 and not pl.air: _hurt_pl(1.3, _dir, true, "chill" if k.weak == "fire" and k.has("chill") or id == "golem_ice" else "")
		"roots": _hit_circle(_spot, 1.9, 1.1, true, "chill"); for i in 7: var a := i * 0.9; h().skill._spike(_spot + Vector3(sin(a), 0, cos(a)) * 1.2)
		"shot": _shot(o, _aim(o, pl), 1.0)
		"shot3": for i in 3: _shot(o, _aim(o, pl).rotated(Vector3.UP, (i - 1) * 0.24), 0.85)
		"shot5": for i in 5 + phase * 2: _shot(o, _aim(o, pl).rotated(Vector3.UP, (i - (4 + phase * 2) / 2.0) * 0.26), 0.8)
		"blink": var a := randf() * TAU; var p := pl.global_position - pl.facing() * 2.2 if randf() < 0.6 else pl.global_position + Vector3(sin(a), 0, cos(a)) * 3.0; FX.smoke(global_position + Vector3.UP, Color(c, 0.6), 12); global_position = h().skill.safe(p, global_position); FX.smoke(global_position + Vector3.UP, Color(c, 0.6), 12); Sound.at("teleport", self); face_now(pl.global_position); act = ""; _start("claw" if "claw" in k.ph[phase] or id == "nulla" else ("s1" if k.has("wpn") else "p3"))
		"clone": for i in 2: RiftRun.instance.spawn(id, global_position + facing().cross(Vector3.UP) * (2.5 if i == 0 else -2.5), lvl, tier, false, true)
		_:
			var heavy := bossy or act in ["p3", "s3", "s4"]; if not visual.is_wolf: RFX.slash(visual, Color(1, 0.5, 0.4, 0.8), 1.1, float(k.reach) * 1.05, randf_range(-0.6, 0.6))
			if dist < float(k.reach) + 0.45 + radius * 0.5 and facing().dot(to.normalized()) > 0.3 and pl.global_position.y - global_position.y < 1.5: _hurt_pl(1.0 if not heavy else 1.15, to.normalized())
			for a: RiftAlly in get_tree().get_nodes_in_group("rift_taunt"): if a.global_position.distance_to(global_position) < float(k.reach) + 0.8: a.hit(float(k.d))
	if act == "nova": FX.burst(global_position + Vector3.UP * 0.3, 5.6, c); RFX.wave(global_position, 5.8, c, 0.5); Sound.at("boom", self)
func _aim(o: Vector3, pl: Hero) -> Vector3: return (aim_at().global_position + Vector3.UP * 1.1 + pl.velocity * 0.12 - o).normalized()
func _shot(o: Vector3, dir: Vector3, m: float) -> void: RiftShot.fire(self, o + dir * 0.5, dir * (12.0 if not bossy else 14.0), {dmg = float(k.d) * m, col = col(), home = 0.7, kind = "orb", life = 3.0, fx = "chill" if k.has("chill") else "", size = 1.3}); Sound.at("orb", self, -7.0)
func _fall(p: Vector3) -> void:
	p = Location.current.ground(p); RFX.warn(p, 1.7, 0.85); await _wait(0.55)
	if not is_inside_tree() or dead: return
	RFX.beam(p, p + Vector3.UP * 14.0, col(), 0.35, 0.22); await _wait(0.3)
	if not is_inside_tree() or dead: return
	_hit_circle(p, 1.7, 0.95, true); RFX.boom(p + Vector3.UP * 0.3, 1.6, col()); Sound.at("boom", self, -9.0, 1.2)
func _spikes(p: Vector3, dir: Vector3) -> void:
	Sound.at("quake", self, -4.0)
	for i in 8:
		var q := Location.current.ground(p + dir * (1.4 + i * 1.35))
		if k.weak == "fire": h().skill._spike(q)
		else: RFX.boom(q, 1.1, col()); RFX.debris(q, Color(0.3, 0.27, 0.25), 2, 0.3)

# --- получение урона ---
func hurt(v: float, dir: Vector3, strong := false, crit := false, _holy := false) -> void: take(v, dir, 2.0, strong, crit, "phys", "", false)
func take(v: float, dir: Vector3, kk: float, strong: bool, crit: bool, el: String, eff: String, magic: bool) -> float:
	if dead or inv > 0.0: return 0.0
	var pl := h(); var p := global_position + Vector3.UP * (1.7 * float(k.sc) + fly * 0.4)
	if guard_t > 0.0 and facing().dot(-dir) > 0.1:
		if strong or magic: guard_t = 0.0; stagger(0.9); RFX.text(p, "ЗАЩИТА ПРОБИТА", UI.GOLD, 48); Sound.at("shatter", self, -4.0)
		else: v *= 0.15; Sound.at("block", self, -3.0); FX.spark(global_position + Vector3.UP * 1.2 + facing() * 0.5, Color("#ffe0a0"), 8); guard_t = maxf(guard_t, 0.3); if habit.L > 5.0 and not bossy and randf() < 0.35: guard_t = 0.0; pl.kb = -dir * 6.0; _start(k.atk[0])
	v *= 100.0 / (100.0 + float(k.dfn) * 2.6); if el == k.weak: v *= 1.45
	if broken > 0.0: v *= 1.3
	if frozen > 0.0 and strong and eff != "freeze": v *= 1.4; frozen = 0.0; Sound.at("shatter", self, -2.0); RFX.debris(global_position + Vector3.UP, Color(0.7, 0.9, 1.0), 8, 0.2)
	hp -= v; _hurt = 1.0; FX.number(p, v, crit); if el == k.weak and randf() < 0.3: RFX.text(p + Vector3.UP * 0.35, "УЯЗВИМОСТЬ", RiftData.ELEM[el][1], 36)
	FX.spark(global_position + Vector3.UP * (1.15 + fly * 0.4), RiftData.ELEM[el][1] if el != "phys" else Color(k.col), 8); _upd_bar(); aggro = 60.0; if st == S.IDLE: _wake()
	kb += dir * kk * (0.2 if bossy else (0.55 if k.get("ai", "") == "brute" else 1.0)); kb = kb.limit_length(12.0)
	match eff:
		"burn": burn = 4.0; burn_v = maxf(burn_v, pl.S.atk * 0.14)
		"chill": chill = 3.0
		"freeze": chill = 2.5; frozen = 1.9 if not bossy else 0.0
		"stun": poise -= v * 0.5; stun = maxf(stun, 1.2) if not bossy else 0.0
	if bossy: poise -= v; if poise <= 0.0 and hp > 0.0: poise = max_hp * 0.17; broken = 3.2; stagger(3.0); RFX.text(p, "ЗАЩИТА СЛОМЛЕНА", UI.GOLD, 72); Sound.at("shatter", self, 2.0)
	if hp <= 0.0: _die(); return v
	if bossy:
		var f := hp / max_hp; var np := 0 if f > 0.66 else (1 if f > 0.33 else 2)
		if np > phase and not clone: phase = np; _phase()
	elif strong and k.get("ai", "") != "brute" or not busy_() and k.get("ai", "") != "brute" or kk >= 6.0: stagger(0.5 if strong else 0.28)
	return v
func stagger(s: float) -> void:
	if dead: return
	st = S.STAGGER; t = s; guard_t = 0.0; _token(false); _go_floor(); if not visual.is_wolf: visual.play("hit" if s < 1.0 else "stun", 0.05, 1.0, s < 1.0)
func _burn(d: float) -> void:
	_low = not _low; hp -= burn_v * d * (1.45 if k.weak == "fire" else 1.0); if randf() < d * 7.0: FX.particles(global_position + Vector3.UP * randf_range(0.4, 1.6), "glow", Color("#ff8a3a"), 3, 0.5, 0.6, 0.3, 2.0)
	if burn <= 0.0: burn_v = 0.0
	_upd_bar(); if hp <= 0.0: _die()
## Телекинез: подъём в воздух и удар о землю
func _in_air(d: float) -> bool:
	if held > 0.0: held -= d; air_y = lerpf(air_y, 2.1 if not bossy else 0.7, 1.0 - exp(-7.0 * d)); visual.position.y = air_y + fly * 0.45; visual.play("fall", 0.2); velocity = Vector3.ZERO; _token(false); st = S.STAGGER; t = 0.4; return true
	if air_y > 0.0 and act != "leap":
		air_y -= 17.0 * d; visual.position.y = maxf(0.0, air_y) + fly * 0.45
		if air_y <= 0.0:
			_go_floor(); if slam > 0.0 and is_instance_valid(slam_by): var s := slam; slam = 0.0; RFX.wave(global_position, 1.8, Color("#b46aff")); Sound.at("quake", self, -5.0); slam_by._deal(self, s, facing(), 1.0, true, "void_", "stun", true)
		return true
	return false
func _paint(d: float) -> void:
	_hurt = maxf(0.0, _hurt - d * 7.0); var c := Color(0, 0, 0, 0)
	if frozen > 0.0: c = Color(0.25, 0.55, 0.8, 0.75)
	elif _hurt > 0.35: c = Color(0.75, 0.62, 0.55, 0.55)
	elif chill > 0.0: c = Color(0.08, 0.2, 0.34, 0.6)
	elif burn > 0.0: c = Color(0.4, 0.14, 0.02, 0.6)
	elif inv > 0.4: c = Color(0.3, 0.1, 0.4, 0.6)
	if c != _ov: _ov = c; RFX.overlay(visual, c)
func _phase() -> void:
	inv = 1.6; st = S.STAGGER; t = 1.5; stun = 0.0; frozen = 0.0; poise = max_hp * 0.17; _go_floor(); visual.play("angry", 0.15, 1.3, true); Sound.at("roar", self, 3.0, 0.8); FX.burst(global_position + Vector3.UP, 6.0, col()); RFX.wave(global_position, 7.0, col(), 0.7); RiftRun.instance.boss_phase(self)
	var pl := h(); if pl.global_position.distance_to(global_position) < 5.5: pl.kb = (pl.global_position - global_position).normalized() * 10.0
	for i in 1 + phase: RiftRun.instance.spawn(k.adds, global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), lvl, 0, false)
func _die() -> void:
	if dead: return
	dead = true; hp = 0.0; st = S.DEAD; _token(false); _upd_bar(); collision_layer = 0; RFX.overlay(visual, Color(0, 0, 0, 0)); visual.set_rate(1.0); _go_floor(); defeated.emit(self); if visual.look: visual.look.target = null
	Sound.at("die", self, 2.0 if bossy else -3.0, 0.6 if bossy else 1.0); var c := col()
	if bossy and not clone: visual.play("kneel" if id in ["b_city", "b_king", "nulla", "b_sun", "b_city2"] else "death", 0.3, 0.8, true); FX.burst(global_position + Vector3.UP, 8.0, c); RFX.boom(global_position + Vector3.UP, 4.0, c); return
	if visual.is_wolf: visual.anim.pause(); create_tween().tween_property(visual, "rotation:z", 1.45, 0.35).set_ease(Tween.EASE_OUT)
	else: visual.play("death", 0.08, 1.6, true)
	if fly > 0.0: create_tween().tween_property(visual, "position:y", -0.6, 0.5).set_ease(Tween.EASE_IN)
	var tw := create_tween(); tw.tween_interval(0.9); tw.tween_callback(func() -> void: FX.particles(global_position + Vector3.UP * 0.4, "glow", c, 20, 0.9, 1.4, 0.2, 2.0)); tw.tween_property(visual, "scale", Vector3.ONE * 0.02, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.tween_callback(queue_free)
## Ожидание, привязанное к узлу: если противник исчез, продолжения просто не будет
func _wait(t: float) -> void: var w := create_tween(); w.tween_interval(t); await w.finished
