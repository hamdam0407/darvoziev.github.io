class_name MirrorPuzzle
extends Node3D
## Луч света и три поворотных зеркала. Отражение считается честно, шаг поворота — 45°.
signal solved
const PATH := {m3 = Vector3(0, 0, -3), m1 = Vector3(-8, 0, -8), m2 = Vector3(8, 0, -8)}
const ORDER := ["m3", "m1", "m2"]
const START := {m3 = 6, m1 = 5, m2 = 6}
const SRC := Vector3(0, 1.45, 7.5)
const END := Vector3(0, 1.45, -19)
var mir := {}
var _beams: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D
var done := false

func setup(loc: Location, solved_already: bool) -> void:
	_mat = StandardMaterial3D.new(); _mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _mat.albedo_color = Color(0.65, 0.88, 1.0, 0.75); _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _mat.disable_fog = true
	for n: Interactable in loc.get_node("Interact").get_children(): if n.kind == "mirror": mir[n.target] = n; n.rotation.y = right_yaw(n.target) + (0.0 if solved_already else START[n.target] * PI / 4.0)
	done = solved_already; update()

static func right_yaw(id: String) -> float:
	var i := ORDER.find(id); var a: Vector3 = SRC if i == 0 else PATH[ORDER[i - 1]]; var b: Vector3 = END if i == 2 else PATH[ORDER[i + 1]]; var c: Vector3 = PATH[id]
	a.y = 0; b.y = 0; var n := ((b - c).normalized() - (c - a).normalized()).normalized(); return atan2(n.x, n.z)

func aligned(id: String) -> bool: return absf(wrapf((mir[id] as Node3D).rotation.y - right_yaw(id), -PI, PI)) < 0.05
func update() -> void:
	for b in _beams: b.queue_free()
	_beams.clear(); var from := SRC; var dir := Vector3(0, 0, -1)
	for i in 3:
		var id: String = ORDER[i]; var c: Vector3 = PATH[id] + Vector3.UP * 1.45; _beam(from, c); var n: Vector3 = (mir[id] as Node3D).global_basis.z
		if n.dot(dir) > -0.02: return # луч упал на тыльную сторону
		from = c
		if not aligned(id): var r := dir.bounce(n); _beam(c, c + r * 7.0); return
		var to := END if i == 2 else (PATH[ORDER[i + 1]] as Vector3) + Vector3.UP * 1.45; dir = (to - c).normalized()
	_beam(from, END); if not done: done = true; solved.emit()
func _beam(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.045; c.bottom_radius = 0.045; c.height = a.distance_to(b); c.radial_segments = 8; c.rings = 1; m.mesh = c; m.material_override = _mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	var y := (b - a).normalized(); var x := y.cross(Vector3.UP).normalized(); m.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0); _beams.append(m)
