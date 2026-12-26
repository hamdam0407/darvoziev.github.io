class_name Companion
extends RefCounted
## Боевой напарник: следует за Верой, выбирает врага, атакует. Ильмар быстр, Дан бьёт сильнее.
var npc: NPC
var cd := 1.0
var busy := 0.0
var strike := -1.0
var target: Enemy
var power := 14.0
var quick := 1.0

func _init(n: NPC, id: String) -> void: npc = n; power = 13.0 if id == "ilmar" else 17.0; quick = 1.35 if id == "ilmar" else 1.0

func tick(d: float) -> void:
	var pl := Location.current.player; cd -= d; busy -= d
	if not is_instance_valid(target) or target.dead: target = Location.current.nearest_enemy(npc.global_position, 14.0)
	if strike > 0.0:
		strike -= d
		if strike <= 0.0 and is_instance_valid(target) and target.global_position.distance_to(npc.global_position) < 2.6: target.hurt(power * (1.0 + Game.level * 0.06), npc.facing(), false); Sound.at("hit", npc)
	if busy > 0.0: npc.apply_move(Vector3.ZERO, d); return
	var goal: Vector3; var stop := 0.0
	if target: goal = target.global_position; stop = 1.6
	else: goal = pl.global_position - pl.facing() * 0.6 + pl.visual.global_basis.x * 1.3; stop = 1.4
	var dist := npc.global_position.distance_to(goal)
	if target and dist < 2.0:
		npc.face_dir(target.global_position - npc.global_position, d, 14.0); npc.apply_move(Vector3.ZERO, d)
		if cd <= 0.0:
			var a: String = ["attack1", "attack2"].pick_random(); npc.visual.play(a, 0.08, quick, true); busy = npc.visual.length(a) / quick; strike = busy * 0.5; cd = randf_range(1.1, 1.9) / quick; Sound.at("swing", npc, -4.0)
		else: npc.visual.play("guard")
		return
	if dist > 22.0 and target == null: npc.global_position = pl.global_position - pl.facing() * 2.0 + Vector3.UP * 0.2; return
	if dist > stop:
		var v := clampf((dist - stop) * 2.0, 1.4, 5.6 if npc.char_id == "ilmar" else 4.8); var dir := npc.nav_dir(goal); npc.face_dir(dir, d); npc.apply_move(dir * v, d); npc.locomotion(v); npc.footsteps(d, v, -20.0)
	else: npc.apply_move(Vector3.ZERO, d); npc.visual.play("guard" if target else "idle")
