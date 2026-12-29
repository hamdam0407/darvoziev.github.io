class_name CameraRig
extends Node3D
## Камера от третьего лица с обходом препятствий и режим кинематографических кадров.
var cam: Camera3D
var target: Player
var yaw := 0.0
var pitch := -0.18
var dist := 3.4
var cine := false
var far := 0.0          ## дополнительное удаление (бой с боссом)
var _d := 3.4
var _shake := 0.0
var _focus := Vector3.ZERO
var _idle := 0.0
var _tw: Tween
var _drift := Vector3.ZERO
var _cine_t := 0.0

func _ready() -> void:
	cam = Camera3D.new(); cam.fov = 58; cam.near = 0.08; cam.cull_mask = 0xFFFFF & ~FloorMirror.ONLY; add_child(cam); cam.current = true; top_level = true
func snap() -> void:
	_focus = target.global_position + Vector3.UP * 1.45; yaw = target.visual.global_rotation.y + PI; pitch = -0.14; _d = dist
func drag(v: Vector2) -> void:
	yaw -= v.x * 0.0052 * Settings.sens; pitch = clampf(pitch - v.y * 0.0042 * Settings.sens * (-1.0 if Settings.invert_y else 1.0), -1.05, 0.55); _idle = 0.0
func shake(v: float) -> void: _shake = maxf(_shake, v)

func _process(d: float) -> void:
	_shake = move_toward(_shake, 0.0, d * 0.5); cam.h_offset = randf_range(-1, 1) * _shake * 0.5; cam.v_offset = randf_range(-1, 1) * _shake * 0.5
	if cine:
		_cine_t += d; cam.global_position += _drift * d; return
	if not is_instance_valid(target): return
	_idle += d
	var loc := Location.current; var foe := loc.nearest_enemy(target.global_position, 13.0) if loc else null
	var want := (2.5 if loc and loc.indoor else 3.5) + (1.1 if foe else 0.0) + far
	dist = lerpf(dist, want, 1.0 - exp(-2.5 * d)); var spd := Vector2(target.velocity.x, target.velocity.z)
	if _idle > 1.4 and spd.length() > 1.5 and not foe: yaw = lerp_angle(yaw, atan2(spd.x, spd.y) + PI, (1.0 - exp(-0.9 * d)) * clampf(1.0 - absf(cos((atan2(spd.x, spd.y) - yaw) * 0.5)) * 0.0, 0, 1) * (0.0 if absf(wrapf(atan2(spd.x, spd.y) + PI - yaw, -PI, PI)) > 2.3 else 1.0))
	var f := target.global_position + Vector3.UP * 1.45
	if foe: f = f.lerp(foe.global_position + Vector3.UP * 1.3, 0.16)
	_focus = _focus.lerp(f, 1.0 - exp(-12.0 * d)); if _focus.distance_to(f) > 6.0: _focus = f
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var side := b.x * (0.32 if not foe else 0.1); var from := _focus + side; var to := from + b.z * dist
	var q := PhysicsRayQueryParameters3D.create(_focus, to, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q); var dd := dist
	if hit: dd = maxf(0.5, _focus.distance_to(hit.position) - 0.22)
	_d = dd if dd < _d else lerpf(_d, dd, 1.0 - exp(-4.0 * d)); cam.global_transform = Transform3D(b, from + b.z * _d); cam.fov = lerpf(cam.fov, 58.0, 1.0 - exp(-5.0 * d))
	target.visual.visible = _d > 0.75

# --- кат-сцены ---
func begin() -> void: cine = true; _drift = Vector3.ZERO
func end() -> void:
	cine = false; if _tw: _tw.kill()
	if is_instance_valid(target): target.visual.visible = true; snap()
func shot(pos: Vector3, at: Vector3, fov := 40.0, time := 0.0, drift := Vector3.ZERO) -> void:
	begin(); target.visual.visible = true; if _tw: _tw.kill()
	# кадр не должен проходить сквозь стену
	var q := PhysicsRayQueryParameters3D.create(at, pos, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and at.distance_to(hit.position) > 0.5: pos = hit.position + (at - pos).normalized() * 0.2
	var tr := Transform3D(Basis.looking_at(at - pos), pos); _drift = drift
	if time <= 0.0: cam.global_transform = tr; cam.fov = fov
	else: _tw = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); _tw.tween_property(cam, "global_transform", tr, time); _tw.tween_property(cam, "fov", fov, time)
