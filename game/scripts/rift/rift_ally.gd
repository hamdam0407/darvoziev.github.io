class_name RiftAlly
extends Node3D
## Призванные союзники (волк, дрон), питомцы и объекты, которые нужно защитить (core).
signal lost
var kind := "wolf"
var h: Hero
var mul := 0.8
var life := 15.0
var hp := 60.0
var mhp := 60.0
var cd := 0.8
var pet := false
var prop := ""
var _v: CharacterVisual
var _m: Node3D
var _t := 0.0
var _bar: MeshInstance3D
var _y := 0.0
func _ready() -> void:
	if kind == "core":
		add_to_group("rift_taunt"); var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/%s.res" % (prop if prop != "" else "pillar_hub")); add_child(m); var r := RFX.quad("ring", Color(0.4, 0.8, 1.0, 0.8), Vector2.ONE * 5.0); r.position.y = 0.08; add_child(r); _bar = RFX.quad("", Color(0.4, 0.85, 1.0, 0.9), Vector2(2.0, 0.14), false, false); _bar.position.y = 2.9; add_child(_bar); return
	if pet: life = 1e9
	if kind in ["wolf", "pet_cub"]:
		_v = CharacterVisual.make("wolf"); add_child(_v); _v.scale = Vector3.ONE * (1.0 if not pet else 0.55)
		if not pet: _v.call_deferred("ghost", 0.45); RFX.overlay(_v, Color(0.1, 0.35, 0.6, 0.7))
	else:
		_m = Node3D.new(); add_child(_m); _m.position.y = 1.7; var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/%s.res" % (kind if pet else "pet_drone")); m.scale = Vector3.ONE * ({"pet_wisp": 0.42}.get(kind, 0.9) if pet else 1.7); _m.add_child(m)
		if kind == "pet_wisp": _m.add_child(RFX.quad("glow", Color(0.45, 1.0, 0.85, 0.75), Vector2.ONE * 0.75, false))
	if not pet: add_to_group("rift_taunt"); mhp = h.mhp * 0.6; hp = mhp
func hit(v: float) -> void:
	if pet or hp <= 0.0: return
	hp -= v; FX.spark(global_position + Vector3.UP, Color("#8ad0ff"), 6)
	if hp > 0.0: return
	lost.emit()
	if kind == "core": RFX.boom(global_position + Vector3.UP, 4.0, Color("#ff7a4a")); Sound.at("boom", self); remove_from_group("rift_taunt")
	else: _bye()
func _bye() -> void: FX.particles(global_position + Vector3.UP * 0.8, "glow", Color("#8ad0ff"), 18, 0.7, 2.0, 0.22); queue_free()
func _physics_process(d: float) -> void:
	_t += d
	if kind == "core": _bar.scale.x = maxf(0.02, hp / mhp); return
	if not is_instance_valid(h): queue_free(); return
	if not pet: life -= d
	if life <= 0.0: _bye(); return
	if h.locked: _follow(d, h.global_position + _slot()); return
	cd -= d; var e := Location.current.nearest_enemy(global_position, 11.0 if not pet else 9.0) as Foe
	if e and h.global_position.distance_to(global_position) > 14.0: e = null
	match kind:
		"wolf", "pet_cub":
			if e:
				var to := e.global_position - global_position; to.y = 0.0
				if to.length() > 1.5: _run(d, to.normalized(), 6.5)
				else: _v.play("idle"); _face(to); if cd <= 0.0: cd = 0.9; _v.play("run", 0.05, 2.0); h._deal(e, mul if not pet else 0.3 + 0.03 * h.sk[0], to.normalized(), 2.0, false, "phys", "chill" if not pet else "", true); Sound.at("growl", self, -12.0, 1.3 if not pet else 1.8)
			else: _follow(d, h.global_position + _slot())
		_:
			_follow(d, h.global_position + _slot())
			if kind == "pet_wisp" and cd <= 0.0: cd = 6.0; if h.hp < h.mhp and h.fighting(): h.heal(h.mhp * 0.025); FX.particles(h.global_position + Vector3.UP, "glow", Color("#9affb8"), 8, 0.7, 1.0, 0.16)
			if e and kind in ["drone", "pet_drone"] and cd <= 0.0: cd = 0.55 if not pet else 1.5; var o := _m.global_position; RiftShot.fire(h, o, (e.global_position + Vector3.UP * maxf(1.0, e.fly) - o).normalized() * 22.0, {m = mul if not pet else 0.3, el = "volt", kind = "bolt", size = 0.7, tgt = e, home = 4.0}); Sound.at("orb", self, -14.0, 1.8)
func _slot() -> Vector3: var b := h.visual.global_basis.orthonormalized(); return b.x * (-1.0 if pet else 1.3) - b.z * (0.7 if pet else 0.9)
func _face(v: Vector3) -> void: if v.length_squared() > 0.01: rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 0.2)
func _run(d: float, dir: Vector3, s: float) -> void: _face(dir); global_position += dir * s * d; _snap(); _v.play("run" if s > 2.5 else "walk", 0.2, s / 5.0 if s > 2.5 else 1.0)
func _snap() -> void: var g := Location.current.ground(global_position + Vector3.UP * 0.2); global_position.y = lerpf(global_position.y, g.y, 0.3)
func _follow(d: float, p: Vector3) -> void:
	var to := p - global_position; if to.length() > 13.0: global_position = p; return
	if _v:
		to.y = 0.0
		if to.length() > 0.6: _run(d, to.normalized(), clampf(to.length() * 2.5, 1.0, 7.5))
		else: _v.play("idle"); _snap()
	else: global_position = global_position.lerp(p, 1.0 - exp(-5.0 * d)); _face(h.facing() if to.length() < 0.8 else to); _m.position.y = 1.65 + sin(_t * 2.2) * 0.12; _m.rotation.z = sin(_t * 1.3) * 0.12
