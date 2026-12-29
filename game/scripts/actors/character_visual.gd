class_name CharacterVisual
extends Node3D
## Внешний вид персонажа: анимации, мимика, моргание, губы, взгляд, эффекты.
const EMO := {"": {}, "neutral": {}, "smile": {smile = 0.55}, "sad": {sad = 0.8}, "angry": {angry = 0.9}, "surprise": {surprise = 0.9, open = 0.15}, "fear": {surprise = 0.7, sad = 0.7, open = 0.1}, "tender": {smile = 0.28, sad = 0.3}, "smirk": {smile = 0.4, angry = 0.35}, "pain": {angry = 0.7, sad = 0.7, open = 0.25}}
var id := ""
var anim: AnimationPlayer
var skeleton: Skeleton3D
var head: MeshInstance3D
var look: LookModifier
var talking := false
var is_wolf := false
var _emo := {}
var _shape := {}
var _blink := 1.0
var _t := 0.0
var _cur := ""
var _meshes: Array[MeshInstance3D] = []
var _attach := {}
var rate := 1.0            ## общий темп анимаций (замедление времени, ускорение)
var _sp := 1.0

static func make(char_id: String) -> CharacterVisual:
	var v := CharacterVisual.new(); v.id = char_id; v.name = "Visual"; return v

func _ready() -> void:
	var n: Node3D = load("res://characters/%s.scn" % id).instantiate(); add_child(n); is_wolf = id == "wolf"
	anim = n.get_node("Anim"); skeleton = n.find_children("*", "Skeleton3D", true, false)[0]
	for m in n.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
		if m.name == "Head": head = m
		(m as MeshInstance3D).extra_cull_margin = 0.5
	if not is_wolf: look = LookModifier.new(); skeleton.add_child(look)
	if head: for i in head.mesh.get_blend_shape_count(): _shape[str(head.mesh.get_blend_shape_name(i))] = 0.0
	play("idle", 0.0); anim.seek(randf() * anim.current_animation_length)

func play(a: String, blend := 0.22, speed := 1.0, restart := false) -> void:
	if not anim.has_animation(a): a = "idle"
	_sp = speed
	if a == _cur and not restart: anim.speed_scale = speed * rate; return
	_cur = a; anim.speed_scale = speed * rate; if restart: anim.stop(true)
	anim.play(a, blend)
func set_rate(r: float) -> void: if not is_equal_approx(r, rate): rate = r; anim.speed_scale = _sp * r
func current() -> String: return _cur
func length(a: String) -> float: return anim.get_animation(a).length if anim.has_animation(a) else 0.5
func emotion(e: String) -> void: _emo = EMO.get(e, {})
func bone_pos(b: String) -> Vector3: return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(b)).origin
func eye_pos() -> Vector3: return bone_pos("b_Head_05") if is_wolf else bone_pos("head") + Vector3.UP * 0.06

func _process(d: float) -> void:
	_t += d
	if head == null: return
	_blink -= d
	var target := {}
	for k: String in _shape: target[k] = float(_emo.get(k, 0.0))
	if talking:
		var o := absf(sin(_t * 11.0) * 0.5 + sin(_t * 17.3 + 1.0) * 0.35 + sin(_t * 6.1) * 0.25)
		if Sound.speaking(): # рот открывается по громкости самой реплики
			var bus := AudioServer.get_bus_index("Voice"); var vol := db_to_linear(AudioServer.get_bus_volume_db(bus))
			if vol > 0.05: o = clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(bus, 0)) / vol * 3.2, 0.0, 1.0)
		target["open"] = float(target.get("open", 0.0)) + clampf(o, 0.0, 1.0) * 0.24; target["round"] = clampf(sin(_t * 7.7), 0.0, 1.0) * 0.16
	for k: String in _shape:
		if k == "blink": continue
		_shape[k] = lerpf(_shape[k], target[k], 1.0 - exp(-(22.0 if k in ["open", "round"] else 6.0) * d)); head.set("blend_shapes/" + k, _shape[k])
	head.set("blend_shapes/blink", 1.0 - absf(_blink / 0.09) if _blink < 0.0 and _blink > -0.18 else 0.0)
	if _blink < -0.18: _blink = randf_range(1.6, 5.0) if randf() > 0.15 else 0.08

## Предмет в руке
func attach(slot: String, prop: String, bone := "hand_r", pos := Vector3.ZERO, rot := Vector3.ZERO, scale_ := 1.0) -> void:
	detach(slot)
	if prop == "": return
	var b := BoneAttachment3D.new(); b.bone_name = bone; skeleton.add_child(b)
	var m := MeshInstance3D.new(); m.mesh = load("res://art/meshes/%s.res" % prop); m.position = pos; m.rotation_degrees = rot; m.scale = Vector3.ONE * scale_; b.add_child(m); _attach[slot] = b
## Щит на внешней стороне предплечья: место считается по костям, поэтому подходит любому телосложению
func shield(prop := "w_shield") -> void:
	var a := skeleton.find_bone("lowerarm_l"); var b := skeleton.find_bone("hand_l")
	if a < 0 or b < 0: return
	var ra := skeleton.get_bone_global_rest(a); var arm := ra.affine_inverse() * skeleton.get_bone_global_rest(b).origin; var y := -arm.normalized(); var out := ra.basis.inverse() * Vector3.RIGHT; out = (out - y * out.dot(y)).normalized()
	attach("off", prop, "lowerarm_l", arm * 0.78 + out * 0.105, Basis(y.cross(out), y, out).get_euler() * 180.0 / PI)
func detach(slot: String) -> void:
	if _attach.has(slot): _attach[slot].queue_free(); _attach.erase(slot)

## Плавное растворение (порождения Мглы) или мерцание
func shader_param(p: String, v: Variant) -> void:
	for m in _meshes:
		for i in m.mesh.get_surface_count():
			var mt := m.get_surface_override_material(i)
			if mt is ShaderMaterial and (mt as ShaderMaterial).shader.resource_path.ends_with("shade.gdshader"): m.set_instance_shader_parameter(p, v)
func ghost(v: float) -> void: for m in _meshes: m.transparency = v
