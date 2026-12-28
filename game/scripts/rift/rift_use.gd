class_name RiftUse
extends Node3D
## Предмет, с которым можно взаимодействовать: сундук, запись мира, воспоминание, предмет задания, выход.
signal used(n: RiftUse)
var kind := "chest"
var label := ""
var prop := ""
var tag := ""
var auto := false          ## подбирается касанием
var on := true
var _lid: MeshInstance3D
func _ready() -> void:
	add_to_group("rift_use"); var c := Color("#ffd27a")
	match kind:
		"chest": _mesh("chest", 1.0, false); _lid = MeshInstance3D.new(); _lid.mesh = load("res://art/meshes/chestlid.res"); add_child(_lid); Batcher.one_shadow(_lid); _lid.position = Vector3(0, 0.62, -0.32) if _lid.mesh.get_aabb().position.y > -0.2 else Vector3.ZERO; label = "Открыть сундук"
		"lore": _mesh("runestone" if prop == "" else prop, 0.55 if prop == "" else 1.0, false); label = "Прочесть"; c = Color("#8ad0ff")
		"secret": _mesh("portalring", 0.5, false); label = "Воспоминание"; c = Color("#ff5ac0")
		"item": _mesh(prop, 1.0 if prop == "crate_s" else 2.0, true); c = Color("#8affd0")
		"exit": _mesh("portalring", 0.9, false); label = "Вернуться на Перекрёсток"; c = Color("#a08aff")
	var g := RFX.quad("glow", Color(c, 0.4), Vector2.ONE * (1.7 if kind != "item" else 1.2), false); g.position.y = 0.6; add_child(g); var r := RFX.quad("ring", Color(c, 0.55), Vector2.ONE * 1.7); r.position.y = 0.07; add_child(r)
	if kind in ["secret", "exit"]: var b := RFX.quad("rune", Color(c, 0.7), Vector2.ONE * 1.9, false); b.position.y = 1.2; add_child(b)
	if kind == "item": var lb := RFX.quad("glow", Color(c, 0.22), Vector2(0.5, 9.0), false); lb.position.y = 4.0; add_child(lb)
func _mesh(p: String, s: float, spin: bool) -> void:
	var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/%s.res" % p); m.scale = Vector3.ONE * s; add_child(m); Batcher.one_shadow(m); if spin: m.position.y = 0.5; m.create_tween().set_loops().tween_property(m, "rotation:y", TAU, 2.4).from(0.0)
func can_use() -> bool: return on and not auto
func _physics_process(_d: float) -> void:
	if not auto or not on or Location.current == null or Location.current.player == null: return
	var v := Location.current.player.global_position - global_position; if Vector2(v.x, v.z).length() < 1.5 and absf(v.y) < 2.5: use(Location.current.player as Hero)
func use(_h: Hero) -> void:
	if not on: return
	on = false
	if kind == "chest": Sound.at("chest", self); if _lid: create_tween().tween_property(_lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	used.emit(self)
	if kind == "item": Sound.sfx("pickup", -4.0); FX.particles(global_position + Vector3.UP * 0.8, "glow", Color("#8affd0"), 16, 0.6, 2.2, 0.2); queue_free()
