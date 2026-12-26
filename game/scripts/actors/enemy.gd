class_name Enemy
extends Actor
## Искусственный интеллект противников: дозор → тревога → погоня → кружение → замах → удар → восстановление.
signal defeated(e: Enemy)
const KINDS := {
	shade = {name = "Порождение Мглы", vis = "shade", hp = 46.0, dmg = 11.0, speed = 2.6, reach = 1.7, cd = [1.6, 3.0], xp = 14, anim = "claw", scale = 0.92},
	stalker = {name = "Туманный ловчий", vis = "shade", hp = 32.0, dmg = 9.0, speed = 4.4, reach = 1.7, cd = [1.0, 2.0], xp = 16, anim = "attack1", scale = 0.78},
	caller = {name = "Зовущий", vis = "shade", hp = 38.0, dmg = 12.0, speed = 1.8, reach = 11.0, cd = [2.4, 3.6], xp = 20, anim = "cast", scale = 1.0, ranged = true},
	wolf = {name = "Дикий волк", vis = "wolf", hp = 40.0, dmg = 12.0, speed = 5.0, reach = 1.9, cd = [1.3, 2.6], xp = 14, anim = "run", scale = 1.0},
	kassia = {name = "Кассия", vis = "kassia", hp = 230.0, dmg = 15.0, speed = 5.2, reach = 1.9, cd = [0.7, 1.7], xp = 120, anim = "attack1", scale = 1.0, boss = true, yields = true},
	severin = {name = "Северин Аргаст", vis = "severin", hp = 280.0, dmg = 17.0, speed = 5.0, reach = 2.0, cd = [0.7, 1.6], xp = 150, anim = "attack3", scale = 1.0, boss = true, yields = true},
	mistress = {name = "Хозяйка Мглы", vis = "mistress", hp = 420.0, dmg = 17.0, speed = 3.0, reach = 2.4, cd = [1.0, 2.1], xp = 300, anim = "claw", scale = 1.12, boss = true},
}
enum S {IDLE, CHASE, CIRCLE, WIND, RECOVER, STAGGER, DEAD}
static var attackers := 0
var kind := "shade"
var k := {}
var hp := 40.0
var max_hp := 40.0
var dead := false
var radius := 0.3
var st := S.IDLE
var t := 0.0
var cd := 1.0
var spin := 1.0
var phase := 0
var aggro := 12.0
var home := Vector3.ZERO
var _tok := false
var _bar: Sprite3D
var _barv: SubViewport
var _hurt := 0.0
var _struck := false
var _shots := 0
var _dash := Vector3.ZERO
var _tele := 6.0

func _ready() -> void:
	k = KINDS[kind]; setup(k.vis); visual.scale = Vector3.ONE * float(k.scale); collision_layer = 8; collision_mask = 1 | 8; add_to_group("enemy"); home = global_position
	max_hp = float(k.hp) * (1.0 + (Game.level - 1) * 0.07); hp = max_hp; radius = 0.6 if k.vis == "wolf" else 0.3; cd = randf_range(0.6, 2.0); spin = [-1.0, 1.0].pick_random()
	if k.vis == "wolf": (get_child(1) as CollisionShape3D).position.y = 0.86
	if k.vis in ["shade", "mistress"]: visual.play("hover"); FX.smoke(global_position + Vector3.UP, Color(0.03, 0.05, 0.08, 0.9), 18); visual.shader_param("dissolve", 1.0); create_tween().tween_method(func(v: float) -> void: visual.shader_param("dissolve", v), 1.0, 0.0, 0.9)
	if not k.get("boss", false): _make_bar()

func _make_bar() -> void:
	_bar = Sprite3D.new(); var im := Image.create(64, 6, false, Image.FORMAT_RGBA8); im.fill(Color("#d8514a")); _bar.texture = ImageTexture.create_from_image(im); _bar.pixel_size = 0.012; _bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _bar.no_depth_test = true; _bar.region_enabled = true; _bar.visible = false; add_child(_bar); _bar.position.y = 1.5 if k.vis == "wolf" else 2.15
func _upd_bar() -> void:
	if _bar: _bar.visible = hp < max_hp and not dead; _bar.region_rect = Rect2(0, 0, maxf(1.0, 64.0 * hp / max_hp), 6)

func floating() -> bool: return k.vis in ["shade", "mistress"]
func _idle_anim() -> void: visual.play("hover" if floating() else ("idle" if k.vis == "wolf" else "guard"))
func _token(on: bool) -> bool:
	if on and not _tok:
		if attackers >= 2: return false
		attackers += 1; _tok = true
	elif not on and _tok: attackers -= 1; _tok = false
	return true
func _exit_tree() -> void: _token(false)

func _physics_process(d: float) -> void:
	if dead: apply_move(Vector3.ZERO, d); return
	t -= d; cd -= d; _tele -= d
	if _hurt > 0.0: _hurt = maxf(0.0, _hurt - d * 5.0); visual.shader_param("hurt", _hurt * 0.6)
	var pl := Location.current.player
	if pl == null or pl.locked: apply_move(Vector3.ZERO, d); _idle_anim(); return
	var tgt: Node3D = pl; var to := tgt.global_position - global_position; to.y = 0.0; var dist := to.length()
	if visual.look: visual.look.target = pl
	if pl.dead: st = S.IDLE; aggro = 0.0
	match st:
		S.IDLE:
			_idle_anim(); apply_move(Vector3.ZERO, d)
			if dist < aggro: st = S.CHASE; Sound.at("growl" if k.vis == "wolf" else "wraith", self, -2.0)
		S.CHASE:
			face_dir(to, d); var v := float(k.speed)
			if kind == "mistress" and _tele < 0.0 and dist > 5.0: _blink_near(pl); return
			if k.get("ranged", false) and dist < 5.0: st = S.CIRCLE; t = 1.2; return
			if dist < (float(k.reach) + 1.4 if not k.get("ranged", false) else 9.0): st = S.CIRCLE; t = randf_range(0.3, 1.2)
			_go(nav_dir(pl.global_position), v, d)
		S.CIRCLE:
			face_dir(to, d); var rng: bool = k.get("ranged", false)
			var keep := 7.5 if rng else 2.6; var side := to.normalized().cross(Vector3.UP) * spin; var dir := (side + to.normalized() * clampf((dist - keep), -1.0, 1.0)).normalized(); _go(dir, minf(float(k.speed) * 0.45, 1.8), d, true)
			if dist > keep + 4.5: st = S.CHASE
			if t < 0.0: t = randf_range(0.8, 1.8); if randf() < 0.4: spin = -spin
			if cd <= 0.0 and _token(true): _wind(dist)
		S.WIND:
			if t > 0.0: face_dir(to, d, 5.0 if t > 0.18 else 1.0)
			var rush := Vector3.ZERO
			if not k.get("ranged", false) and t < 0.28 and dist > 1.2: rush = facing() * (7.5 if k.vis == "wolf" else 4.6)
			apply_move(rush, d)
			if t <= 0.0 and not _struck: _struck = true; _hit(pl, dist)
			if t < -0.35: st = S.RECOVER; t = 0.45; _token(false); cd = randf_range(k.cd[0], k.cd[1]) * (0.7 if phase >= 1 else 1.0)
		S.RECOVER:
			_idle_anim(); apply_move(Vector3.ZERO, d); if t < 0.0: st = S.CIRCLE; t = 1.0
		S.STAGGER:
			apply_move(Vector3.ZERO, d); if t < 0.0: st = S.CIRCLE; t = 0.6; cd = maxf(cd, 0.4)

func _go(dir: Vector3, v: float, d: float, strafe := false) -> void:
	apply_move(dir * v, d)
	if floating(): visual.play("hover")
	elif k.vis == "wolf": visual.play("run" if v > 2.5 else "walk", 0.2, v / (5.0 if v > 2.5 else 1.4))
	elif strafe: visual.play("walk", 0.2, 0.9)
	else: locomotion(v)
	if not floating(): footsteps(d, v, -18.0)

func _wind(_dist: float) -> void:
	st = S.WIND; _struck = false; var a: String = k.anim
	if k.get("boss", false) and kind != "mistress": a = ["attack1", "attack2", "attack3"].pick_random()
	if kind == "mistress" and (phase >= 1 and randf() < 0.45): a = "cast"
	var sp := 1.0; var w := visual.length(a) * 0.52
	if k.vis == "wolf": visual.play("run", 0.1, 1.5); t = 0.55
	else: sp = 0.75 if not k.get("boss", false) else 0.9 + phase * 0.12; visual.play(a, 0.1, sp, true); t = w / sp
	if k.vis != "wolf": FX.particles(visual.bone_pos("hand_r"), "glow", Color("#ff6a4a"), 5, 0.35, 0.8, 0.3) # предупреждение об ударе
	Sound.at("growl" if k.vis == "wolf" else "swing", self, -5.0, 0.7); set_meta("anim", a)

func _hit(pl: Player, dist: float) -> void:
	if k.get("ranged", false) or (kind == "mistress" and get_meta("anim") == "cast"):
		var n := 1 if kind != "mistress" else 3 + phase * 2
		for i in n: Projectile.fire(self, pl, float(k.dmg), (i - (n - 1) / 2.0) * 0.28)
		return
	var to := pl.global_position - global_position; to.y = 0.0
	if dist < float(k.reach) + 0.35 and facing().dot(to.normalized()) > 0.35: pl.hurt(float(k.dmg) * (1.0 + (Game.level - 1) * 0.05), to.normalized())

func _blink_near(pl: Player) -> void:
	_tele = randf_range(5.0, 8.0) - phase; FX.smoke(global_position + Vector3.UP); var a := randf() * TAU; global_position = pl.global_position + Vector3(sin(a), 0.1, cos(a)) * 3.2; FX.smoke(global_position + Vector3.UP); Sound.at("wraith", self); face_now(pl.global_position); st = S.CIRCLE; t = 0.4; cd = 0.35

func hurt(v: float, dir: Vector3, strong := false, crit := false, holy := false) -> void:
	if dead: return
	if holy and floating(): v *= 1.5
	hp -= v; _hurt = 1.0; FX.number(global_position + Vector3.UP * 1.7, v, crit); FX.spark(global_position + Vector3.UP * 1.15, Color("#9fd8ff") if floating() else Color("#ff8a5a")); _upd_bar(); aggro = 60.0
	if st == S.IDLE: st = S.CHASE
	kb = dir * (4.5 if strong else 2.0) * (0.35 if k.get("boss", false) else 1.0)
	if k.get("boss", false):
		var f := hp / max_hp; var np := 0 if f > 0.66 else (1 if f > 0.33 else 2)
		if np > phase: phase = np; _phase()
	if hp <= 0.0: _die(); return
	if (strong and not k.get("boss", false)) or (holy and randf() < 0.6): st = S.STAGGER; t = 0.7; _token(false); if k.vis != "wolf": visual.play("hit", 0.05, 0.8, true)

func _phase() -> void:
	Sound.at("wraith", self, 4.0, 0.7); FX.burst(global_position + Vector3.UP, 5.0, Color("#6ab8e8")); st = S.STAGGER; t = 0.9; _token(false)
	var pl := Location.current.player; if pl.global_position.distance_to(global_position) < 5.0: pl.kb = (pl.global_position - global_position).normalized() * 9.0
	if kind == "mistress": for i in 1 + phase: Location.current.spawn_enemy("stalker" if phase == 1 else "shade", global_position + Vector3(randf_range(-5, 5), 0.2, randf_range(-5, 5)), true)

func _die() -> void:
	dead = true; hp = 0.0; st = S.DEAD; _token(false); _upd_bar(); collision_layer = 0; Game.add_xp(int(k.xp)); defeated.emit(self)
	if k.get("yields", false): visual.play("kneel", 0.3); return
	Sound.at("die", self); if visual.look: visual.look.target = null
	if floating(): visual.play("death", 0.1, 1.4, true); FX.smoke(global_position + Vector3.UP, Color(0.04, 0.07, 0.11, 0.9), 24); create_tween().tween_method(func(v: float) -> void: visual.shader_param("dissolve", v), 0.0, 1.2, 1.0).finished.connect(queue_free)
	else: visual.anim.pause(); var tw := create_tween(); tw.tween_property(visual, "rotation:z", 1.45, 0.35).set_ease(Tween.EASE_OUT); tw.tween_interval(1.2); tw.tween_property(visual, "position:y", -1.2, 1.4); tw.tween_callback(queue_free)
	if randf() < 0.3: Location.current.drop("tea", global_position)
