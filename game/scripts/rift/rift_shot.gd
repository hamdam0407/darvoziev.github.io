class_name RiftShot
extends Node3D
## Снаряд героя или врага: стрела, сгусток, волна, клинок. Поддерживает наведение, пробивание, взрыв.
var o := {}
var v := Vector3.ZERO
var who: Actor
var foe_side := false
var life := 3.0
var seen := {}
var c := Color.WHITE
var back := false
static func fire(from: Actor, p: Vector3, vel: Vector3, opt: Dictionary) -> RiftShot:
	var s := RiftShot.new(); s.who = from; s.v = vel; s.o = opt; s.foe_side = from is Foe; s.life = opt.get("life", 2.2); s.c = opt.get("col", RiftData.ELEM[opt.get("el", "phys")][1]); s.back = opt.get("back", false); Location.current.add_child(s); s.global_position = p; return s
func _ready() -> void:
	var k: String = o.get("kind", "orb"); var big: float = 1.6 if k in ["power", "orb"] and not foe_side else 1.0
	if k in ["arrow", "power"]:
		var m: MeshInstance3D = MeshInstance3D.new(); m.mesh = load("res://art/meshes/arrow.res"); m.rotation.x = PI / 2; m.scale = Vector3.ONE * (1.2 if k == "arrow" else 1.7); add_child(m); var t := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.10 * big, 1.6 * big); q.orientation = PlaneMesh.FACE_Y; q.material = RFX.mat("glow", Color(c, 0.8)); t.mesh = q; t.position.z = -0.7; add_child(t)
	elif k == "blade": var m: MeshInstance3D = MeshInstance3D.new(); m.mesh = load("res://art/meshes/w_dagger2.res"); m.rotation.x = PI / 2; m.scale = Vector3.ONE * 1.3; add_child(m)
	elif k == "wave": var m: MeshInstance3D = RFX.quad("slash", Color(c, 0.95), Vector2(3.0, 1.3)); m.rotation.y = PI; add_child(m)
	else:
		var s := Sprite3D.new(); s.texture = load("res://art/textures/glow.png"); s.pixel_size = 0.0075 * big * float(o.get("size", 1.0)); s.modulate = c; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; add_child(s); var w: Sprite3D = s.duplicate(); w.modulate = Color.WHITE; w.scale = Vector3.ONE * 0.45; add_child(w)
	if k in ["orb", "bolt", "power"] and Settings.quality > 0:
		var p := CPUParticles3D.new(); p.amount = maxi(5, int(16 * Settings.density())); p.lifetime = 0.45; p.local_coords = false; p.spread = 180; p.gravity = Vector3.ZERO; p.initial_velocity_max = 0.5; var q := QuadMesh.new(); q.size = Vector2.ONE * 0.24 * big; var m := RFX.mat("glow", Color(c, 0.7)); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; p.mesh = q; var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); p.scale_amount_curve = cv; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p)
	if Settings.quality > 1 and k != "arrow": var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 4.0; l.light_energy = 1.4; add_child(l)
	_aim()
func _aim() -> void: if v.length_squared() > 0.01: rotation.y = atan2(v.x, v.z); rotation.x = -asin(clampf(v.normalized().y, -1, 1)); rotation.z = 0.0
func _physics_process(d: float) -> void:
	var pl := Location.current.player as Hero
	if foe_side and pl and RiftSkills.slowed > 0.0: d *= RiftSkills.slow_k
	life -= d
	if life <= 0.0 or not is_instance_valid(who): _end(); return
	if back and life < float(o.get("life", 2.2)) * 0.5 and is_instance_valid(who): v = (who.global_position + Vector3.UP - global_position).normalized() * v.length(); if global_position.distance_to(who.global_position + Vector3.UP) < 0.8: queue_free(); return
	var tg: Node3D = pl if foe_side else (o.tgt if o.has("tgt") and is_instance_valid(o.tgt) else null)
	if tg and o.get("home", 0.0) > 0.0 and not back:
		var h: float = maxf(1.1, tg.fly) if tg is Foe else 1.0; v = v.lerp((tg.global_position + Vector3.UP * h - global_position).normalized() * v.length(), 1.0 - exp(-float(o.home) * d))
	if not o.get("ghost", false):
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + v * d * 1.4, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			if hit.collider is Breakable and not foe_side: (hit.collider as Breakable).hurt(float((who as Hero).S.atk) * float(o.m), v.normalized())
			elif o.get("kind", "") == "wave" and hit.normal.y > 0.6: global_position.y += 0.3; return
			global_position = hit.position; _end(); return
	global_position += v * d; _aim(); var r: float = o.get("wide", 0.55)
	if foe_side:
		if pl and not pl.dead and global_position.distance_to(pl.global_position + Vector3.UP) < r + 0.25:
			if pl.inv_t > 0.0 and pl.dodge_v != Vector3.ZERO:
				if not seen.has(pl): seen[pl] = 1; pl.strike_by(o.dmg, v.normalized(), null, false)
			elif pl.inv_t <= 0.0:
				if pl.blocking and pl.block_t < 0.24: _reflect(pl); return
				pl.strike_by(o.dmg, v.normalized(), null, false, o.get("fx", "")); _end()
		return
	var hr := who as Hero
	for e: Foe in Location.current.enemies():
		if seen.has(e): continue
		var p := e.global_position; var y := global_position.y - p.y; var hd := Vector2(global_position.x - p.x, global_position.z - p.z).length()
		if hd < r + e.radius and y > -0.4 and y < 2.4 * float(e.k.get("sc", 1.0)) + e.fly:
			seen[e] = 1; var eff: String = o.get("fx", ""); hr._deal(e, o.m, Vector3(v.x, 0, v.z).normalized(), 2.0, o.has("boom") and float(o.boom) > 0.0, o.get("el", "phys"), eff, not o.has("basic")); if o.has("leech"): hr.heal(hr.S.atk * float(o.m) * float(o.leech))
			Sound.at("punch", e, -6.0, 1.3); if not o.get("pierce", false) and not back: _end(); return
	for b: Breakable in get_tree().get_nodes_in_group("breakable"): if not seen.has(b) and b.global_position.distance_to(global_position - Vector3.UP * 0.5) < r + 0.5: seen[b] = 1; b.hurt(hr.S.atk * float(o.m), v.normalized())
func _reflect(pl: Hero) -> void:
	# отражённый блоком снаряд летит обратно
	var src := who; pl._parry(null); foe_side = false; seen = {}; v = -v * 1.7; o = {m = 2.0, el = o.get("el", "phys"), home = 6.0, tgt = src}; who = pl; life = 2.0
func _end() -> void:
	if o.has("boom") and float(o.boom) > 0.0:
		RFX.boom(global_position, o.boom, c); Sound.at("boom" if o.get("el", "") != "ice" else "ice", self, -5.0)
		if not foe_side and is_instance_valid(who): (who as Hero)._area(global_position - Vector3.UP * 0.8, o.boom, float(o.m) * 0.6, o.get("fx", ""), o.get("el", "phys"), 5.0, true)
	else: FX.spark(global_position, c, 6)
	queue_free()
