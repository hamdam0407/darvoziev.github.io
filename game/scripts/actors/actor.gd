class_name Actor
extends CharacterBody3D
## Общая основа игрока, NPC и врагов: перемещение, навигация, поворот, шаги.
var visual: CharacterVisual
var char_id := ""
var speed := 1.5
var move_to := Vector3.INF
var on_arrive := Callable()
var nav: NavigationAgent3D
var step_t := 0.0
var walk_anim := "walk"
var kb := Vector3.ZERO     # отбрасывание

func setup(id: String) -> void:
	char_id = id; visual = CharacterVisual.make(id); add_child(visual)
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.25; s.height = 1.7; c.shape = s; c.position.y = 0.86; add_child(c)
	nav = NavigationAgent3D.new(); nav.path_desired_distance = 0.45; nav.target_desired_distance = 0.4; nav.path_height_offset = 0.2; nav.radius = 0.35; add_child(nav)
	floor_snap_length = 0.45; floor_max_angle = deg_to_rad(52); collision_mask = 1

func eye_pos() -> Vector3: return visual.eye_pos()
func facing() -> Vector3: return visual.global_basis.z.normalized()
func face_dir(dir: Vector3, d: float, k := 9.0) -> void:
	if dir.length_squared() < 0.0001: return
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z) - rotation.y, 1.0 - exp(-k * d))
func face_now(p: Vector3) -> void: var v := p - global_position; if Vector2(v.x, v.z).length() > 0.01: visual.rotation.y = atan2(v.x, v.z) - rotation.y

func nav_dir(to: Vector3) -> Vector3:
	var n := to
	if NavigationServer3D.map_get_iteration_id(nav.get_navigation_map()) > 0:
		if nav.target_position.distance_squared_to(to) > 0.1: nav.target_position = to
		elif nav.is_navigation_finished() and Engine.get_physics_frames() % 20 == 0 and Vector2(global_position.x - to.x, global_position.z - to.z).length() > 1.0: nav.target_position = to + Vector3.UP * randf() * 0.01 # путь оборвался раньше цели — искать заново
		n = nav.get_next_path_position()
		if absf(n.y - global_position.y) > 0.3 and Vector2(n.x - global_position.x, n.z - global_position.z).length() < 0.4 and not nav.is_navigation_finished(): nav.path_desired_distance = 1.0; n = nav.get_next_path_position(); nav.path_desired_distance = 0.45
		if Vector2(n.x - global_position.x, n.z - global_position.z).length_squared() < 0.03: n = to
	var v := n - global_position; v.y = 0.0; return v.normalized()

func walk_to(p: Vector3, cb := Callable(), spd := 1.5) -> void: move_to = p; on_arrive = cb; speed = spd

func apply_move(v: Vector3, d: float) -> void:
	velocity.x = v.x + kb.x; velocity.z = v.z + kb.z; kb = kb.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * d))
	velocity.y = -0.5 if is_on_floor() else maxf(velocity.y - 18.0 * d, -30.0)
	move_and_slide()
	if is_on_wall() and is_on_floor() and v.length_squared() > 0.2: _step_up(v.normalized())
	if global_position.y < -40.0: global_position.y = 6.0; velocity = Vector3.ZERO

## Подъём на бордюры, ступени и пороги высотой до 42 см
func _step_up(dir: Vector3) -> void:
	var up := Vector3.UP * 0.42; var hit := KinematicCollision3D.new()
	if test_move(global_transform, up): return
	for k: float in [0.16, 0.34]:
		var fwd := dir * k
		if test_move(global_transform.translated(up), fwd): return
		if not test_move(global_transform.translated(up + fwd), -up, hit) or hit.get_normal().y < 0.62: continue
		var rise := 0.42 - hit.get_travel().length()
		if rise > 0.015: global_position += fwd * 0.7 + Vector3.UP * (rise + 0.01)
		return

func locomotion(v: float) -> void:
	if v < 0.15: visual.play("idle")
	elif v < 2.3: visual.play(walk_anim, 0.25, v / (1.3 if walk_anim != "sneak" else 0.5))
	else: visual.play("run", 0.25, v / 2.9)

func footsteps(d: float, v: float, db := -14.0) -> void:
	if v < 0.4: step_t = 0.2; return
	step_t -= d * clampf(v, 1.2, 4.5)
	if step_t <= 0.0:
		step_t = 0.78; var loc := Location.current
		Sound.at("step_" + (loc.surface_at(global_position) if loc else "stone"), self, db)
