class_name Loot
extends Node3D
## Монеты, кристаллы и сферы здоровья: подпрыгивают и притягиваются к герою.
static var bag := {coin = 0, gem = 0}
var kind := "coin"
var v := Vector3.ZERO
var t := 0.0
var val := 1
static func drop(p: Vector3, k: String, n: int, val_ := 1) -> void:
	for i in mini(n, 14): var l := Loot.new(); l.kind = k; l.val = val_; l.v = Vector3(randf_range(-2, 2), randf_range(3.5, 5.5), randf_range(-2, 2)); Location.current.add_child(l); l.global_position = p + Vector3.UP * 0.6
func _ready() -> void:
	var c: Color = {coin = Color("#ffc84a"), gem = Color("#6ad8ff"), heart = Color("#ff5a6a"), energy = Color("#7a9aff")}[kind]
	if kind in ["coin", "gem"]: var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/%s.res" % kind); m.scale = Vector3.ONE * (1.5 if kind == "coin" else 1.2); add_child(m); m.create_tween().set_loops().tween_property(m, "rotation:y", TAU, 1.1).from(0.0)
	add_child(RFX.quad("glow", Color(c, 0.8 if kind in ["heart", "energy"] else 0.35), Vector2.ONE * (0.55 if kind in ["heart", "energy"] else 0.6), false))
func _physics_process(d: float) -> void:
	t += d; var pl := Location.current.player as Hero; if pl == null: return
	if t < 0.65: v.y -= 13.0 * d; global_position += v * d; global_position.y = maxf(global_position.y, pl.global_position.y - 1.5); return
	var to := pl.global_position + Vector3.UP * 0.9 - global_position; global_position += to.normalized() * minf(to.length(), (4.0 + t * 9.0) * d)
	if to.length() < 0.5 or t > 5.0:
		match kind:
			"coin": var g := int(ceil(val * (1.0 + pl.S.gold / 100.0))); bag.coin += g; Profile.earn(g); Sound.sfx("coin", -13.0)
			"gem": bag.gem += val; Profile.earn(0, val); Sound.sfx("pickup", -8.0)
			"heart": pl.heal(pl.mhp * 0.08); Sound.sfx("heal", -10.0)
			"energy": pl.energy = minf(pl.men, pl.energy + 15.0)
		queue_free()
