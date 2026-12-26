class_name LookModifier
extends SkeletonModifier3D
## Доворот шеи, головы и глаз на собеседника поверх захвата движения.
var target: Node3D
var amount := 1.0
var _w := 0.0
var _dir := Vector2.ZERO
var _saccade := Vector2.ZERO
var _t := 0.0

func _process_modification_with_delta(d: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	var head := sk.find_bone("head"); var neck := sk.find_bone("neck_01"); var el := sk.find_bone("eye_l"); var er := sk.find_bone("eye_r")
	if head < 0: return
	_t -= d
	if _t < 0.0: _t = randf_range(0.6, 2.6); _saccade = Vector2(randf_range(-0.07, 0.07), randf_range(-0.04, 0.04))
	var want := 0.0; var ang := Vector2.ZERO
	if is_instance_valid(target) and target.is_inside_tree():
		var tp: Vector3 = target.call("eye_pos") if target.has_method("eye_pos") else target.global_position
		var hp := sk.global_transform * sk.get_bone_global_pose(head); var l := (sk.global_basis.orthonormalized() * sk.get_bone_global_pose(sk.find_bone("spine_03")).basis.orthonormalized()).inverse() * (tp - hp.origin)
		ang = Vector2(atan2(l.x, l.z), -atan2(l.y, Vector2(l.x, l.z).length()))
		if absf(ang.x) < 1.9: want = amount
		ang = Vector2(clampf(ang.x, -1.15, 1.15), clampf(ang.y, -0.5, 0.5))
	_w = lerpf(_w, want, 1.0 - exp(-4.0 * d)); _dir = _dir.lerp(ang, 1.0 - exp(-6.0 * d))
	if _w > 0.01:
		for p: Array in [[neck, 0.32], [head, 0.46]]:
			var k: float = p[1] * _w; sk.set_bone_pose_rotation(p[0], Quaternion(Vector3.UP, _dir.x * k) * Quaternion(Vector3.RIGHT, _dir.y * k) * sk.get_bone_pose_rotation(p[0]).slerp(Quaternion.IDENTITY, 0.45 * _w))
	var e := _dir * 0.22 * _w + _saccade
	for b in [el, er]: if b >= 0: sk.set_bone_pose_rotation(b, Quaternion(Vector3.UP, e.x) * Quaternion(Vector3.RIGHT, e.y))
