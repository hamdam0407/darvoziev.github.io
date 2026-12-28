class_name Breakable
extends StaticBody3D
## Разрушаемый предмет: разлетается на обломки, роняет монеты. boomy — взрывается. fixed — цель задания (генератор и т.п.).
signal broken
const COLS := {crate_s = "#8a6238", barrel = "#6a4a30", bpot = "#a8683e", urn = "#b88a4a", gcrystal = "#6ae0ff", vend = "#4a5a8a", generator = "#5a6a7a", crate = "#8a6238", server = "#4a5464", tank = "#5a8a8a", shroom_a = "#8a5ab0"}
var prop := "crate_s"
var hp := 20.0
var mhp := 20.0
var fixed := false
var boomy := false
var gone := false
var sc := 1.0
var _m: MeshInstance3D
var _y := 0.0
func _ready() -> void:
	add_to_group("breakable"); collision_layer = 16; collision_mask = 0; mhp = hp; _m = MeshInstance3D.new(); _m.mesh = load("res://art/meshes/%s.res" % prop); _m.scale = Vector3.ONE * sc; add_child(_m); Batcher.one_shadow(_m); var bb := _m.mesh.get_aabb(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = bb.size * sc * 0.85; c.shape = b; c.position = bb.get_center() * sc; add_child(c)
	if boomy: var g := RFX.quad("glow", Color(1, 0.3, 0.1, 0.55), Vector2.ONE * 1.5, false); g.position.y = bb.size.y * 0.6 * sc; add_child(g)
	if fixed: var r := RFX.quad("ring", Color(1, 0.75, 0.3, 0.9), Vector2.ONE * 3.2); r.position.y = 0.08; add_child(r); r.create_tween().set_loops().tween_property(r, "rotation:y", TAU, 6.0).from(0.0)
func lift() -> void: _y = 1.0; collision_layer = 0
func hurt(v: float, dir: Vector3, by_foe := false) -> void:
	if gone or fixed and by_foe: return
	hp -= v; FX.spark(global_position + Vector3.UP * 0.6, Color(COLS.get(prop, "#aaaaaa")), 6); var t := create_tween(); t.tween_property(_m, "rotation:z", 0.09 * signf(dir.x + 0.01), 0.04); t.tween_property(_m, "rotation:z", 0.0, 0.12)
	if fixed: FX.number(global_position + Vector3.UP * 1.6, v, false); if hp > 0.0: Sound.at("hit", self, -8.0, 0.7)
	if hp <= 0.0: gone = true; _break(by_foe)
func _break(by_foe: bool) -> void:
	remove_from_group("breakable"); var p := global_position; RFX.debris(p, Color(COLS.get(prop, "#aaaaaa")), 9 if not fixed else 16, 0.24 * sc if not fixed else 0.4); Sound.at("smash_" if prop not in ["gcrystal"] else "shatter", self, -3.0)
	if fixed or boomy: RFX.boom(p + Vector3.UP * 0.7, 3.0, Color("#ff9a4a")); Sound.at("boom", self, -1.0)
	if boomy:
		var pl := Location.current.player as Hero
		for e: Foe in Location.current.enemies(): if e.global_position.distance_to(p) < 3.4: e.take(pl.S.atk * 2.2, (e.global_position - p).normalized(), 7.0, true, false, "fire", "burn", true)
		if pl.global_position.distance_to(p) < 2.6: pl.strike_by(pl.mhp * 0.1, (pl.global_position - p).normalized(), null, false)
	if not by_foe and not fixed: Profile.stat("breaks"); if randf() < 0.55: Loot.drop(p, "coin", randi_range(1, 3))
	if not by_foe and not fixed and randf() < 0.12: Loot.drop(p, "heart", 1)
	broken.emit(); queue_free()
