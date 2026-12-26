class_name Projectile
extends Node3D
## Сгусток Мглы: летит, слегка доворачивая на цель; от него можно уклониться.
var v := Vector3.ZERO
var dmg := 10.0
var life := 4.0
var pl: Player
static func fire(from: Enemy, to: Player, dmg_: float, ang: float) -> void:
	var p := Projectile.new(); p.dmg = dmg_; p.pl = to; Location.current.add_child(p); p.global_position = from.global_position + Vector3.UP * 1.3 + from.facing() * 0.6
	p.v = (to.global_position + Vector3.UP - p.global_position).normalized().rotated(Vector3.UP, ang) * 7.0; Sound.at("orb", from)
func _ready() -> void:
	var s := Sprite3D.new(); s.texture = load("res://art/textures/glow.png"); s.pixel_size = 0.008; s.modulate = Color("#6ac8ff"); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; add_child(s); var c: Sprite3D = s.duplicate(); c.modulate = Color(1, 1, 1); c.scale = Vector3.ONE * 0.4; add_child(c)
	if Settings.quality > 0: var l := OmniLight3D.new(); l.light_color = Color("#6ac8ff"); l.omni_range = 4.0; l.light_energy = 1.5; add_child(l)
func _physics_process(d: float) -> void:
	life -= d
	if life < 0.0 or not is_instance_valid(pl): queue_free(); return
	var want := (pl.global_position + Vector3.UP - global_position).normalized() * v.length(); if life > 2.6: v = v.lerp(want, 1.0 - exp(-1.2 * d))
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + v * d * 1.5, 1)
	if get_world_3d().direct_space_state.intersect_ray(q): FX.spark(global_position, Color("#6ac8ff"), 6); queue_free(); return
	global_position += v * d
	if global_position.distance_to(pl.global_position + Vector3.UP) < 0.65 and not pl.dead:
		if pl.inv_t <= 0.0: pl.hurt(dmg, v.normalized()); FX.spark(global_position, Color("#6ac8ff")); queue_free()
