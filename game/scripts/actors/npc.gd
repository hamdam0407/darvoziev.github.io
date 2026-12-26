class_name NPC
extends Actor
## Житель города или герой: стоит, гуляет, смотрит на игрока, вступает в разговор.
var talk_scene := ""
var title := ""
var idle_anim := "idle"
var home := Vector3.ZERO
var wander := 0.0
var scripted := false    # управляется кат-сценой
var _wait := 2.0
var follow: Node3D
var fighter: Companion

func _ready() -> void:
	home = global_position; collision_layer = 4; add_to_group("npc")
	visual.play(idle_anim, 0.0)

func interact_text() -> String: return "Поговорить: %s" % title
func can_interact() -> bool: return talk_scene != "" and not scripted
func interact() -> void: Director.run(talk_scene, self)

func _physics_process(d: float) -> void:
	var pl := Location.current.player if Location.current else null
	if pl and not scripted: visual.look.target = pl if global_position.distance_to(pl.global_position) < 4.5 else null
	var v := 0.0
	if fighter and not scripted:
		fighter.tick(d); return
	if move_to != Vector3.INF:
		var flat := move_to - global_position; flat.y = 0.0
		if flat.length() < 0.35:
			move_to = Vector3.INF; var cb := on_arrive; on_arrive = Callable(); if cb.is_valid(): cb.call()
		else: var dir := nav_dir(move_to); face_dir(dir, d); v = speed; apply_move(dir * speed, d)
	elif wander > 0.0 and not scripted:
		_wait -= d
		if _wait < 0.0: _wait = randf_range(4.0, 11.0); walk_to(home + Vector3(randf_range(-wander, wander), 0, randf_range(-wander, wander)), Callable(), 1.2)
	if v == 0.0:
		apply_move(Vector3.ZERO, d)
		if not scripted: visual.play(idle_anim)
	else: locomotion(v); footsteps(d, v, -20.0)
