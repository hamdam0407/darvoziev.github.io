class_name Interactable
extends Node3D
## Объект взаимодействия: переход, предмет, осмотр, сюжетная точка.
@export_enum("portal", "item", "scene", "examine", "bed", "mirror") var kind := "examine"
@export var label := "Осмотреть"
@export var target := ""       ## локация для перехода либо id сцены/предмета
@export var spawn := "start"
@export var cond := ""         ## условие доступности (см. Game.check)
@export_multiline var text := ""
@export var uid := ""          ## уникальный id для одноразовых предметов
@export var reach := 0.4
@export var prop := ""         ## модель из art/meshes
var story := false              ## создан сюжетом
var on_use := Callable()
var _g: Sprite3D
var _m: MeshInstance3D
var _t := 0.0

func _ready() -> void:
	add_to_group("interact"); set_meta("reach", reach)
	if uid != "" and Game.taken.has(uid): queue_free(); return
	if prop != "" and ResourceLoader.exists("res://art/meshes/%s.res" % prop): _m = MeshInstance3D.new(); _m.mesh = load("res://art/meshes/%s.res" % prop); add_child(_m)
	if kind != "portal":
		_g = Sprite3D.new(); _g.texture = load("res://art/textures/glow.png"); _g.pixel_size = 0.0022 if not story else 0.0045; _g.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _g.modulate = Color(1, 0.85, 0.5, 0.8) if not story else Color(0.6, 0.87, 1.0, 0.9); _g.position.y = 0.45 if prop != "" else 0.1; add_child(_g)
func _process(d: float) -> void:
	_t += d
	if _g: _g.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 2.6)); _g.visible = can_interact()
	if _m and kind == "item": _m.rotation.y += d * 0.8
func can_interact() -> bool: return cond == "" or Game.check(cond)
func interact_text() -> String: return label
func interact() -> void:
	if on_use.is_valid(): on_use.call(self); return
	match kind:
		"portal": Director.travel(target, spawn); Sound.sfx("door", -4.0)
		"item":
			Sound.sfx("pickup"); Game.give(target); if uid != "": Game.taken[uid] = true
			Director.item_taken(target); queue_free()
		"scene": Director.run(target)
		"bed": Director.rest()
		"mirror": rotation.y += PI / 4.0; Sound.sfx("stone"); Director.mirror_turned()
		_: HUD.instance.examine(label, text); if uid != "" and not Game.taken.has(uid): Game.taken[uid] = true; Game.add_xp(5)
