extends "res://dev/bake_world.gd"
## Миры Разлома: godot --headless --path game res://dev/bake_rift.tscn [-- id ...]
## Каждый мир: старт, три зоны (a, b, c), арена босса, тайник. Метки используются движком заданий:
##   a b c boss — центры зон; npc — собеседник; sec — тайник; chest1-3 — сундуки; gen1-3 — цели разрушения и защиты;
##   col1-8 — предметы для сбора; brk* — разрушаемые предметы; lore1-3 — записи.
const LIST := ["w_city", "w_king", "w_wood", "w_lab", "w_ice", "w_lava", "w_temple", "w_station", "w_hub"]
var Z := {}   # имя зоны -> [x, z, радиус]
func _go() -> void:
	await get_tree().process_frame
	var want := OS.get_cmdline_user_args(); N.frequency = 0.02
	for f: String in LIST:
		if want.size() > 0 and not f in want: continue
		rng.seed = hash(f); N.seed = 11 + LIST.find(f); H = Callable(); trunks = {}; paths = []; Z = {}; frame = "metal"; rock_tex = "rock"; mtn = [Color(0.32, 0.36, 0.42), Color(0.8, 0.86, 0.94)]; call("b_" + f); await _save(f)
	get_tree().quit()

## Расстояние до ближайшей открытой площадки или тропы (0 — внутри)
func open_(x: float, z: float) -> float:
	var d := maxf(0.0, pd(x, z) - 2.6)
	for k: String in Z: d = minf(d, maxf(0.0, Vector2(x - Z[k][0], z - Z[k][1]).length() - float(Z[k][2])))
	return d
func zones(a: Vector3, b: Vector3, c: Vector3, boss: Vector3, st: Vector3, sec: Vector3) -> void:
	Z = {start = [st.x, st.y, st.z], a = [a.x, a.y, a.z], b = [b.x, b.y, b.z], c = [c.x, c.y, c.z], boss = [boss.x, boss.y, boss.z], sec = [sec.x, sec.y, sec.z]}
	var j := Vector2(a.x, a.y)
	var v := func(q: Vector3) -> Vector2: return Vector2(q.x, q.y)
	paths = [[v.call(st), j], [j, v.call(b)], [j, v.call(c)], [j, v.call(boss)], [v.call(b), v.call(boss)], [v.call(b), v.call(sec)]]
func hills(amp: float, S := 120.0, edge := 9.0) -> void:
	H = func(x: float, z: float) -> float:
		var o := open_(x, z); var k := smoothstep(0.0, 11.0, o); var e := smoothstep(S * 0.36, S * 0.48, maxf(absf(x), absf(z)))
		return k * (absf(N.get_noise_2d(x * 1.4, z * 1.4)) * amp + amp * 0.18 + N.get_noise_2d(x * 5.0, z * 5.0) * amp * 0.12) + e * edge * k
func splat_(rk := 0.55) -> Callable:
	return func(x: float, z: float) -> Color:
		var sl := absf(h(x + 1, z) - h(x - 1, z)) + absf(h(x, z + 1) - h(x, z - 1)); var o := 9.0
		for k: String in Z: o = minf(o, Vector2(x - Z[k][0], z - Z[k][1]).length() - float(Z[k][2]) * 0.8)
		return Color(clampf(0.95 - pd(x, z) * 0.3, 0.0, 1.0), clampf(sl * rk - 0.4, 0.0, 1.0), smoothstep(1.5, -1.5, o))
func in_(z: String, a: float, r: float) -> Vector2: return Vector2(Z[z][0] + sin(a) * r, Z[z][1] + cos(a) * r)
func zp(n: String, z: String, deg: float, r: float, yaw := 0.0, sc := 1.0) -> void: var q := in_(z, deg_to_rad(deg), r); p(n, q.x, q.y, yaw, INF, sc)
## Служебные метки заданий, одинаковые для всех миров
func marks() -> void:
	mk("start", Z.start[0], Z.start[1], rad_to_deg(atan2(Z.a[0] - Z.start[0], Z.a[1] - Z.start[1])))
	for k: String in ["a", "b", "c", "boss", "sec"]: mk(k, Z[k][0], Z[k][1])
	var q := in_("start", 2.2, 3.0); mk("npc", q.x, q.y, 0); var i := 0
	for k: String in ["a", "b", "c"]:
		i += 1; var r: float = Z[k][2]; q = in_(k, i * 1.9 + 0.4, r * 0.55); mk("gen%d" % i, q.x, q.y); q = in_(k, i * 2.3 + 2.0, r * 0.78); mk("chest%d" % i, q.x, q.y, rad_to_deg(atan2(Z[k][0] - q.x, Z[k][1] - q.y))); q = in_(k, i * 1.1 + 4.2, r * 0.7); mk("lore%d" % i, q.x, q.y)
		for j in 2: q = in_(k, i * 0.7 + j * 2.7 + 1.0, r * 0.62); mk("col%d" % (i * 2 - 1 + j), q.x, q.y)
	q = in_("boss", 1.0, float(Z.boss[2]) * 0.6); mk("col7", q.x, q.y); mk("col8", Z.sec[0] + 1.0, Z.sec[1] + 0.8); var n := 0
	for k: String in ["start", "a", "b", "c", "boss", "sec"]:
		for j in (2 if k in ["start", "sec"] else 5): n += 1; q = in_(k, n * 2.4, float(Z[k][2]) * (0.82 if j % 2 == 0 else 0.7)); mk("brk%d" % n, q.x, q.y, n * 47)

# ================= МИРЫ =================
func b_w_city() -> void:
	loc("w_city", "Неон-Сити", false, "stone", "r_city"); zones(Vector3(0, 16, 12), Vector3(-26, -4, 10), Vector3(26, 2, 10), Vector3(0, -30, 15), Vector3(0, 42, 7), Vector3(-42, -18, 5))
	terrain(120.0, 4.0, func(_x: float, _z: float) -> Color: return Color(0, 0, 1), "asphalt", "asphalt", "panel", 0.22)
	var kinds := ["tower_a", "tower_b", "tower_c", "tower_d"]; var used: Array = []; var i := 0
	for gx in range(-6, 7): for gz in range(-6, 7):
		var x := gx * 9.0 + rng.randf_range(-1.5, 1.5); var z := gz * 9.0 + rng.randf_range(-1.5, 1.5); if open_(x, z) < 8.6: continue
		var bad := false; for u: Vector2 in used: if absf(u.x - x) < 14.6 and absf(u.y - z) < 13.6: bad = true; break
		if bad: continue
		used.append(Vector2(x, z)); var to := Vector2(0, 0) - Vector2(x, z); var yaw := 90.0 * roundf(rad_to_deg(atan2(to.x, to.y)) / 90.0); p(kinds[(i + rng.randi() % 2) % 4], x, z, yaw, 0.0, rng.randf_range(0.92, 1.05)); i += 1
	for a in 26: var q := Vector2(sin(a * TAU / 26), cos(a * TAU / 26)) * (76.0 + 9.0 * (a % 3)); p(kinds[a % 4], q.x, q.y, 90 * (a % 4), -1.0, 1.35 + 0.35 * (a % 3))
	p("neongate", 0, 29, 0); p("neongate", 0, -13.5, 0); p("hoload", 0, 16); zp("hoload", "b", 40, 7.5, 220); zp("hoload", "c", -60, 7.5, 120)
	for q: Array in [["a", 60], ["a", 150], ["a", 235], ["a", 330], ["b", 0], ["b", 200], ["c", 20], ["c", 200], ["boss", 45], ["boss", 135], ["boss", 225], ["boss", 315], ["start", 90], ["start", 270], ["sec", 0]]: zp("streetneon", q[0], q[1], float(Z[q[0]][2]) * 0.94, q[1] + 180)
	for q: Array in [["a", 95, 20], ["a", 270, 80], ["b", 120, 10], ["b", 300, 70], ["c", 60, 100], ["c", 250, -20], ["start", 40, 30], ["boss", 90, 0], ["boss", 270, 180]]: zp("hovercar", q[0], q[1], float(Z[q[0]][2]) * 0.8, q[2])
	for q: Array in [["a", 120], ["a", 200], ["b", 60], ["b", 250], ["c", 130], ["c", 310], ["boss", 20], ["boss", 160], ["boss", 200], ["boss", 340]]: zp("barrier", q[0], q[1], float(Z[q[0]][2]) * 0.55, q[1] + 90)
	for q: Array in [["a", 300], ["b", 170], ["c", 170], ["start", 200], ["sec", 90]]: zp("vend", q[0], q[1], float(Z[q[0]][2]) * 0.9, q[1] + 180)
	# улица из деталей: фонари вдоль тротуаров, провода поперёк, машины у бордюра, ларьки, урны, кадки
	var clear := func(x: float, z: float, r: float) -> bool: return used.all(func(u: Vector2) -> bool: return absf(u.x - x) > 7.2 + r or absf(u.y - z) > 6.7 + r)
	for i2 in 9: var z := 46.0 - i2 * 10.5; for s: float in [-1.0, 1.0]: if absf(z + 1) > 8.5 and clear.call(s * 7.9, z + s * 2.6, 0.2): p("streetneon", s * 7.9, z + s * 2.6, -90 * s)
	for i2 in 7: var x := -46.0 + i2 * 15.0; for s: float in [-1.0, 1.0]: if absf(x) > 9.5 and clear.call(x + s * 3, -1 + s * 6.9, 0.2): p("streetneon", x + s * 3, -1 + s * 6.9, 180 if s > 0 else 0)
	for q: Array in [[36, 0], [33, 1], [25, 0], [20, 1], [11, 0], [-11, 1], [-19, 0], [-40, 1]]: p(["wires_b", "wires_a"][q[1]], 0, q[0], 0, 0.0)
	for q: Array in [[-33, 0], [-17, 1], [18, 0], [32, 1]]: p(["wires_b", "wires_a"][q[1]], q[0], -1, 90, 0.0)
	p("trafficlight", 7.7, 6.4, 0); p("trafficlight", -7.7, -8.2, 180)
	var cars := ["car_a", "car_b", "car_c", "car_d"]
	for q: Array in [[5.9, 36.5, 0], [-5.9, 33, 180], [-5.9, 47, 180], [5.9, 47.5, 0], [-30, 3.9, 90], [-40, -5.9, -90], [36, 3.9, 90], [30, -5.9, -90], [40, -5.9, -90], [-19.5, 3.9, 90]]: p(cars[(i + int(q[1])) % 4 if q[1] > 0 else (i + 2) % 4], q[0], q[1], q[2]); i += 1
	for q: Array in [[9.3, 23, -90], [-9.4, 9, 90], [-23, 7.6, 180], [28, -9.6, 0]]: if clear.call(q[0], q[1], 0.8): p("stall", q[0], q[1], q[2])
	for q: Array in [[8.6, 31], [-8.6, 21], [8.8, 12], [-34, 6.6], [22, 6.8], [-15, -8.2], [9, -17], [-9, -40]]: if clear.call(q[0], q[1], 0.5): p("bin", q[0], q[1], i * 47); i += 1
	for q: Array in [[-8.7, 27.5, 90], [8.7, 17, 90], [-27, 7, 0], [30, 7, 0], [-22, -8.4, 0], [8.7, -21, 90]]: if clear.call(q[0], q[1], 0.9): p("planter", q[0], q[1], q[2])
	for s: float in [-1.0, 1.0]: for k in 4: p("bollard", s * 7.6, 7.4 + k * 1.5 if s < 0 else -9.0 - k * 1.5)
	marks()
func b_w_king() -> void:
	loc("w_king", "Павшее королевство", false, "grass", "r_king"); zones(Vector3(0, 14, 12), Vector3(-28, 0, 10), Vector3(27, -2, 10), Vector3(0, -26, 15), Vector3(0, 42, 7), Vector3(-44, -20, 5)); hills(7.0)
	terrain(120.0, 1.7, splat_(), "grass", "dirt", "cobble", 0.35); p("keep", 0, -45.5, 0, 0.0)
	p("ruintower", -15, 26, 40); p("ruintower", 17, 24, 200); p("ruintower", -38, 11, 90); p("ruintower", 38, 7, -60); p("ruinarch", 0, 29.5); p("ruinarch", -14.5, 7, 62); p("ruinarch", 14, 6, -60); p("ruinarch", 0, -10.5); p("kingstatue", 0, 14)
	for q: Array in [["a", 50], ["a", 130], ["a", 215], ["a", 310], ["b", 20], ["b", 150], ["b", 260], ["c", 70], ["c", 180], ["c", 330], ["boss", 60], ["boss", 110], ["boss", 250], ["boss", 300], ["sec", 200]]: zp("ruinwall", q[0], q[1], float(Z[q[0]][2]) * 1.04, q[1])
	for q: Array in [["a", 20], ["a", 340], ["boss", 40], ["boss", 320], ["boss", 90], ["boss", 270], ["start", 60], ["start", 300]]: zp("banner", q[0], q[1], float(Z[q[0]][2]) * 0.86, q[1] + 180)
	for i in 16: zp(["grave", "grave_cross"][i % 2], "c", i * 24.0, 5.0 + (i % 3) * 1.6, i * 24.0 + 180)
	zp("campfire", "a", 90, 7); zp("campfire", "b", 200, 6); zp("campfire", "boss", 180, 9)
	for i in 26: var a := rng.randf() * TAU; var r := rng.randf_range(18, 54); var x := sin(a) * r; var z := cos(a) * r; if open_(x, z) > 2.0 and z > -36: p(["rock_a", "rock_b", "deadtree", "rock_c"][i % 4], x, z, rng.randf() * 360)
	scatter(["deadtree", "oak", "birch_b"], 70, 112.0, func(x: float, z: float) -> bool: return open_(x, z) > 4.0 and not (z < -34 and absf(x) < 19), 0.8, 1.2, true); scatter(["bush", "bush_red"], 90, 112.0, func(x: float, z: float) -> bool: return open_(x, z) > 1.2 and not (z < -34 and absf(x) < 19)); scatter(["tuft"], 700, 110.0, func(x: float, z: float) -> bool: return open_(x, z) < 9.0 and pd(x, z) > 1.8, 0.7, 1.3, false, true); mountains(170, 80); marks()
func b_w_wood() -> void:
	loc("w_wood", "Чаролесье", false, "leaves", "r_wood"); zones(Vector3(0, 14, 12), Vector3(-27, -2, 10), Vector3(28, 0, 10), Vector3(0, -30, 15), Vector3(0, 42, 7), Vector3(-44, -20, 5)); hills(5.5); rock_tex = "moss"
	terrain(120.0, 1.7, splat_(), "moss", "forest", "moss", 0.3)
	p("rootarch", 0, 29.5); p("rootarch", -14.5, 6.5, 60); p("rootarch", 15, 7.5, -62); p("rootarch", 0, -11.5); p("rootarch", -37, -12, 40)
	for i in 7: zp("runestone", "boss", i * 51.4 + 25, 13.4, i * 51.4 + 205)
	for i in 5: zp("runestone", "a", i * 72 + 36, 10.6, i * 72 + 216)
	for q: Array in [["a", 0, 11.2], ["b", 40, 8.6], ["b", 180, 9.0], ["b", 300, 8.8], ["c", 80, 9.0], ["c", 210, 8.8], ["c", 330, 9.2], ["boss", 0, 14.4], ["boss", 180, 14.6], ["start", 90, 6], ["sec", 200, 4], ["sec", 60, 4.2]]: zp("shroom_a", q[0], q[1], q[2], q[1], rng.randf_range(0.8, 1.5))
	p("spring", -44, -22.5); zp("crystal", "c", 0, 7.6, 0, 1.0); zp("crystal", "b", 120, 7.8, 0, 0.9)
	scatter(["mtree_a", "mtree_b"], 95, 116.0, func(x: float, z: float) -> bool: return open_(x, z) > 4.0, 0.75, 1.25, true); scatter(["shroom_b"], 170, 112.0, func(x: float, z: float) -> bool: return open_(x, z) > 0.4 and open_(x, z) < 12, 0.6, 1.6); scatter(["glowflower"], 420, 112.0, func(x: float, z: float) -> bool: return pd(x, z) > 1.7 and open_(x, z) < 9, 0.8, 1.5, false, true); scatter(["fern"], 520, 112.0, func(x: float, z: float) -> bool: return open_(x, z) > 0.2, 0.8, 1.7, false, true); marks()
func b_w_ice() -> void:
	loc("w_ice", "Ледяные вершины", false, "snow", "r_ice"); zones(Vector3(0, 14, 12), Vector3(-28, 2, 10), Vector3(28, -4, 10), Vector3(0, -30, 15), Vector3(0, 42, 7), Vector3(-44, -18, 5)); hills(11.0, 120.0, 16.0); rock_tex = "ice"
	terrain(120.0, 1.7, splat_(0.4), "icesnow", "icesnow", "ice", 0.25); p("icearch", 0, 29); p("icearch", -14.5, 8, 64); p("icearch", 15, 5, -58); p("icearch", 0, -12); p("longboat", 30, -8, 30); p("cabin", -34, 5.5, 110)
	for i in 14: zp("icespike", "boss", i * 25.7 + 12, 15.2, i * 60, rng.randf_range(0.8, 1.6))
	for q: Array in [["a", 40, 11.4], ["a", 140, 11.6], ["a", 220, 11.4], ["a", 320, 11.8], ["b", 60, 9.6], ["b", 200, 9.8], ["c", 90, 10], ["c", 200, 9.6], ["c", 320, 9.8], ["sec", 30, 4.6], ["sec", 210, 4.6], ["start", 80, 6.4]]: zp("icespike", q[0], q[1], q[2], q[1], rng.randf_range(0.6, 1.2))
	zp("campfire", "b", 300, 5); zp("campfire", "start", 270, 3.5); zp("crystal", "sec", 180, 2.6, 0, 1.2)
	for i in 6: zp("standing", "a", i * 60 + 10, 8.4, i * 60 + 190)
	scatter(["fir_s", "fir_b", "fir_s"], 110, 114.0, func(x: float, z: float) -> bool: return open_(x, z) > 4.5, 0.8, 1.4, true); scatter(["rock_a", "rock_b", "rock_c"], 60, 112.0, func(x: float, z: float) -> bool: return open_(x, z) > 2.0, 0.7, 1.6); mountains(180, 130); marks()
func b_w_lava() -> void:
	loc("w_lava", "Пепельный кратер", false, "stone", "r_lava"); zones(Vector3(0, 14, 12), Vector3(-28, 0, 10), Vector3(28, 0, 10), Vector3(0, -30, 15), Vector3(0, 42, 7), Vector3(-44, -20, 5)); rock_tex = "basalt"; mtn = [Color(0.10, 0.075, 0.07), Color(0.30, 0.17, 0.12)]
	H = func(x: float, z: float) -> float:
		var o := open_(x, z); var e := smoothstep(42.0, 56.0, maxf(absf(x), absf(z))); var b := N.get_noise_2d(x * 2.2, z * 2.2) * 5.0 - 2.4; b = lerpf(b, 7.0 + N.get_noise_2d(x * 4, z * 4) * 5.0, e); return lerpf(0.0, b, smoothstep(0.0, 5.5, o))
	terrain(120.0, 1.7, splat_(0.5), "ash", "ash", "basalt", 0.3)
	var lv := MeshInstance3D.new(); lv.name = "Lava"; var pm := PlaneMesh.new(); pm.size = Vector2(118, 118); lv.mesh = pm; var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/lava.gdshader"); lm.set_shader_parameter("tex", load("res://art/textures/lava.png")); lm.set_shader_parameter("noise", load("res://art/textures/noise.png")); ResourceSaver.save(lm, "res://art/materials/lava_flow.tres"); lv.material_override = load("res://art/materials/lava_flow.tres"); lv.position.y = -1.15; root_.add_child(lv)
	for q: Array in [["a", 30, 11.5], ["a", 100, 12], ["a", 215, 12], ["a", 330, 11.5], ["b", 30, 10], ["b", 190, 10], ["b", 280, 10.4], ["c", 70, 10.4], ["c", 170, 10], ["c", 330, 10], ["start", 90, 7], ["start", 270, 7], ["sec", 30, 5], ["sec", 220, 5]]: zp(["basalt_a", "basalt_b"][int(q[1]) % 2], q[0], q[1], q[2], q[1], rng.randf_range(0.8, 1.3))
	for i in 10: zp("basalt_a", "boss", i * 36 + 18, 16, i * 40, rng.randf_range(0.9, 1.7))
	p("ribs", 28, -1, 60); p("forge", -28, -7.5, 0); p("forge", -35.5, 1, 90); zp("brazier", "a", 60, 8); zp("brazier", "a", 180, 8.5); zp("brazier", "a", 300, 8)
	for i in 4: zp("brazier", "boss", i * 90 + 45, 12)
	scatter(["basalt_b", "rock_c"], 60, 108.0, func(x: float, z: float) -> bool: return open_(x, z) > 3.5 and h(x, z) > -0.8, 0.7, 1.6); scatter(["deadtree"], 26, 108.0, func(x: float, z: float) -> bool: return open_(x, z) > 2.0 and h(x, z) > -0.6, 0.7, 1.1, true); mountains(150, 95); marks()
func b_w_temple() -> void:
	loc("w_temple", "Храмы Солнца", false, "dirt", "r_temple"); zones(Vector3(0, 16, 13), Vector3(-28, 0, 10), Vector3(28, 0, 10), Vector3(0, -20, 15), Vector3(0, 43, 7), Vector3(-46, -18, 5)); hills(5.0, 120.0, 7.0); rock_tex = "sandstone"; mtn = [Color(0.55, 0.42, 0.28), Color(0.82, 0.68, 0.48)]
	terrain(120.0, 1.7, splat_(), "sand", "sand", "blocks", 0.4); p("pyramid", 0, -52, 0, 0.0, 1.05)
	for i in 5: for s: float in [-1.0, 1.0]: p("tcolumn" if (i + int(s)) % 3 != 0 else "tcolbroken", s * 5.4, 30.0 - i * 5.6, 0 if s > 0 else 180)
	for i in 8: zp("tcolumn" if i % 3 != 2 else "tcolbroken", "boss", i * 45 + 22, 13.6, i * 45)
	p("sphinx", -10, -4, 25); p("sphinx", 10, -4, -25)
	for q: Array in [["b", 0, 7.5], ["c", 0, 7.5], ["start", 120, 6], ["start", 240, 6]]: zp("obelisk", q[0], q[1], q[2])
	for q: Array in [["b", 70], ["b", 160], ["b", 290], ["c", 80], ["c", 200], ["c", 290]]: zp("tcolbroken", q[0], q[1], 8.6, q[1])
	for q: Array in [["a", 90, 9.5], ["a", 270, 9.5], ["b", 120, 5], ["b", 240, 5], ["c", 120, 5], ["c", 240, 5], ["boss", 45, 10], ["boss", 135, 10], ["boss", 225, 10], ["boss", 315, 10], ["sec", 0, 3]]: zp("brazier", q[0], q[1], q[2])
	scatter(["rock_a", "rock_d"], 40, 110.0, func(x: float, z: float) -> bool: return open_(x, z) > 2.5 and not (z < -36 and absf(x) < 18), 0.7, 1.5); scatter(["tuft"], 160, 110.0, func(x: float, z: float) -> bool: return open_(x, z) > 0.6, 0.6, 1.0, false, true); mountains(175, 60); marks()

func strip(pos: Array, ht: float) -> void: for q: Array in pos: p(q[2] if q.size() > 2 else "ceillamp", q[0], q[1], q[3] if q.size() > 3 else 0.0, ht - 0.12)
func b_w_lab() -> void:
	loc("w_lab", "Подземелья «Омни»", true, "stone", "r_lab"); root_.ambient = Color("#7f9aa8"); root_.ambient_energy = 1.15; root_.fog = Color("#1a3a40"); root_.fog_density = 0.010
	Z = {start = [0, 34, 5], a = [0, 17.8, 8], b = [-20.2, 17.8, 8], c = [20.2, 17.8, 8], boss = [0, -7.4, 13], sec = [-20.2, 2.6, 4]}; var cl := "color_2a343c"
	room(0, 34, 14, 12, 5, "labtile", "labtile", "panel", [["n", 0, 4, 3.4]], cl); room(0, 17.8, 20, 20, 6, "labtile", "panel", "panel", [["s", 0, 4, 3.4], ["w", 0, 4, 3.4], ["e", 0, 4, 3.4], ["n", 0, 5, 4]], cl); room(-20.2, 17.8, 20, 18, 5, "labtile", "labtile", "panel", [["e", 0, 4, 3.4], ["n", 0, 2.4, 2.4]], cl); room(20.2, 17.8, 20, 18, 5, "panel", "grate", "panel", [["w", 0, 4, 3.4]], cl); room(0, -7.4, 30, 30, 10, "panel", "grate", "panel", [["s", 0, 5, 4]], cl); room(-20.2, 2.6, 10, 12, 4, "labtile", "labtile", "panel", [["s", 0, 2.4, 2.4]], cl)
	for x: float in [-1.0, 1.0]:
		for i in 3: p("server", x * 6.2, 30.5 + i * 2.6, -90 * x)
		for i in 4: if absf(10.6 + i * 4.8 - 17.8) > 2.6: p("tank", x * 8.4, 10.6 + i * 4.8, -90 * x)
		for i in 5: p("pipes", x * 14.5, -19 + i * 5.4, -90 * x)
		p("console", x * 3.6, 37.8, 180); p("console", x * 5.0, -20.6, 0); p("tank", x * 11.5, -20, 0); p("tank", x * 11.5, 5.4, 180)
	p("reactor", 0, -18.4)
	for i in 5: p("cryo", -28.6, 10.6 + i * 3.4, 90)
	p("console", -20, 25.6, 180); p("console", -17, 25.6, 180); p("cryo", -13, 10.4, -90); p("tank", -24, 10.2)
	for i in 6: p("server", 13.6 + i * 2.4, 25.8, 180)
	for i in 4: p("server", 29.4, 11.5 + i * 3.6, -90)
	p("reactor", 22, 16.5, 0, 0.0, 0.62); p("console", 16, 9.6); p("console", 25, 9.6); p("pipes", 20.4, 9.1)
	p("tank", -24.2, -1.6); p("tank", -16.2, -1.6); p("console", -20.2, -2.8); p("gcrystal", -23.8, 5.8, 0, 0.0, 1.4)
	strip([[0, 34], [-3, 14], [3, 21.5], [-20, 14], [-20, 21], [16, 14, "redlamp"], [25, 21, "redlamp"], [-8, 0], [8, 0], [-8, -13, "redlamp"], [8, -13, "redlamp"], [-20.2, 3, "redlamp"]], 5.0); marks()
func b_w_station() -> void:
	loc("w_station", "Станция «Гелиос»", false, "stone", "r_station"); root_.ambient = Color("#8a98b8")
	Z = {start = [0, 36, 4.5], a = [0, 7.8, 9], b = [-23.2, 7.8, 8.5], c = [23.2, 7.8, 8.5], boss = [0, -21.4, 14], sec = [-23.2, -10.4, 4]}; var cl := "color_3a4452"; var gl := "tankglass"
	room(0, 36, 12, 10, 4.5, "hull", "panel", "hull", [["n", 0, 4, 3.2]], cl); room(0, 25.0, 6, 11.8, 4, "hull", "grate", gl, [["s", 0, 4, 3.2], ["n", 0, 4, 3.2]], cl); room(0, 7.8, 24, 22.2, 7, "hull", "panel", gl, [["s", 0, 4, 3.2], ["w", 0, 4, 3.4], ["e", 0, 4, 3.4], ["n", 0, 5, 4]], cl)
	room(-23.2, 7.8, 22, 20, 5, "hull", "panel", "hull", [["e", 0, 4, 3.4], ["n", 0, 2.4, 2.4]], cl); room(23.2, 7.8, 22, 20, 6, "hull", "grate", gl, [["w", 0, 4, 3.4]], cl); room(-23.2, -10.4, 10, 16, 4, "panel", "labtile", gl, [["s", 0, 2.4, 2.4]], cl)
	# мостик: стены из окон в космос
	var g := Geo.new(); var fl: Array = []
	for i in 7: for j in 7: var x0 := -16.1 + i * 4.6; var z0 := -36.0 + j * 4.6; var t := Geo.new(); t.q("panel", Vector3(x0, 0, z0 + 4.6), Vector3(x0 + 4.6, 0, z0 + 4.6), Vector3(x0 + 4.6, 0, z0), Vector3(x0, 0, z0), 2.4); put(t, "Bridge", [[Vector3(x0 + 2.3, -0.1, z0 + 2.3), Vector3(4.6, 0.2, 4.6)]])
	for i in 6: p("spacewin", -13.4 + i * 5.36, -36.0, 0); p("spacewin", -16.2, -33.4 + i * 5.3, 90); p("spacewin", 16.2, -33.4 + i * 5.3, 90)
	for s: float in [-1.0, 1.0]: g.box("hull", Vector3(s * 9.3, 3.5, -3.9), Vector3(13.6, 7, 0.3), 2.4); fl.append([Vector3(s * 9.3, 3.5, -3.9), Vector3(13.6, 7, 0.3)])
	g.box("hull", Vector3(0, 5.5, -3.9), Vector3(5.2, 3, 0.3), 2.4); g.box("hull", Vector3(0, 3.6, -36), Vector3(32, 0.4, 0.6), 2.4)
	for s: float in [-1.0, 1.0]: g.box("hull", Vector3(s * 16.2, 3.6, -20), Vector3(0.6, 0.4, 32), 2.4)
	put(g, "BridgeWall", fl)
	for s: float in [-1.0, 1.0]: cbox(Vector3(s * 16.4, 4, -20), Vector3(0.4, 8, 33))
	cbox(Vector3(0, 4, -36.3), Vector3(33, 8, 0.4))
	for s: float in [-1.0, 1.0]:
		p("console", s * 4.4, -33.6, 0); p("console", s * 8.0, -32.6, s * -20); p("server", s * 4.6, 39.6, 180); p("streetneon", s * 11.0, 16.4, 180, 0.0, 0.9); p("streetneon", s * 11.0, -0.8, 0, 0.0, 0.9); p("streetneon", s * 14.4, -6.0, 0, 0.0, 0.9); p("streetneon", s * 14.4, -34.2, 0, 0.0, 0.9); p("generator", s * 10.6, 3.8); p("crate_s", s * 10.6, 12.2, 20)
	p("hoload", 0, 7.8)
	for i in 5: p("cryo", -32.6, 1.0 + i * 3.4, 90)
	p("cryo", -14.0, 15.6, -90); p("tank", -20, 16.6, 180); p("tank", -26, 16.6, 180); p("console", -29, 16.8, 180)
	p("antenna", 30, 14, 200, 0.0, 0.9); p("solar", 23, 15.4, 180, 0.0, 0.8); p("reactor", 24, 7.4, 0, 0.0, 0.7)
	for i in 4: p("server", 15.6 + i * 2.6, -1.4, 0)
	p("console", 32.8, 5, -90); p("gcrystal", -26.6, -16.2, 0, 0.0, 1.6); p("console", -20.4, -17.0, 0)
	strip([[0, 36], [0, 27], [0, 22], [-20, 4], [-26, 11], [19, 4, "redlamp"], [27, 11, "redlamp"], [-23, -10, "redlamp"]], 4.4)
	for q: Array in [[0, -40, 46, 4], [38, -20, 22, 30], [-40, -30, 18, 24]]: var b := Geo.new(); b.box("hull", Vector3(q[0], -7, q[1]), Vector3(q[2], 5, q[3]), 3.0); put(b, "Hull")
	var pl := MeshInstance3D.new(); pl.name = "Planet"; var sm := SphereMesh.new(); sm.radius = 90; sm.height = 180; sm.radial_segments = 64; sm.rings = 32; pl.mesh = sm; var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/planet.gdshader"); pm.set_shader_parameter("noise", load("res://art/textures/noise.png")); ResourceSaver.save(pm, "res://art/materials/planet.tres"); pl.material_override = load("res://art/materials/planet.tres"); pl.position = Vector3(60, -40, -210); pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root_.add_child(pl); marks()
func b_w_hub() -> void:
	loc("w_hub", "Перекрёсток", false, "stone", "r_hub"); Z = {start = [0, 0, 6], a = [0, 0, 6]}; var f := Geo.new()
	for r: Array in [[0.0, 9.0], [9.0, 12.0]]:
		for i in 24: var a0 := i * TAU / 24; var a1 := (i + 1) * TAU / 24; var g0 := Vector3(sin(a0), 0, cos(a0)); var g1 := Vector3(sin(a1), 0, cos(a1)); f.q("slab", g0 * r[1], g1 * r[1], g1 * maxf(r[0], 0.01), g0 * maxf(r[0], 0.01), 2.4)
	for i in 24: var a0 := i * TAU / 24; var a1 := (i + 1) * TAU / 24; var g0 := Vector3(sin(a0), 0, cos(a0)); var g1 := Vector3(sin(a1), 0, cos(a1)); f.q("stonewall", g0 * 12.0 - Vector3.UP * 1.4, g1 * 12.0 - Vector3.UP * 1.4, g1 * 12.0, g0 * 12.0, 2.4); f.q("rock", Vector3(0, -11, 0), g1 * 2.0 - Vector3.UP * 9.0, g1 * 12.0 - Vector3.UP * 1.4, g0 * 12.0 - Vector3.UP * 1.4, 3.0)
	put(f, "Isle", [[Vector3(0, -0.1, 0), Vector3(24, 0.2, 24)]]); p("pedestal", 0, 0, 0, 0.0); p("portalring", 0, -8.2, 0, 0.0, 1.5)
	for i in 6: var a := i * TAU / 6 + TAU / 12; p("pillar_hub", sin(a) * 9.6, cos(a) * 9.6)
	for i in 4: var a := i * TAU / 4 + 0.78; p("brazier", sin(a) * 6.6, cos(a) * 6.6)
	var names := ["ruintower", "tower_c", "mtree_b", "icespike", "basalt_a", "obelisk", "antenna", "ruinarch", "tower_a"]
	for i in 9: # осколки миров, парящие вокруг острова
		var a := i * TAU / 9 + 0.2; var r := 34.0 + (i % 3) * 13.0; var y := -7.0 + (i * 5 % 7) * 2.4; var c := Vector3(sin(a) * r, y, cos(a) * r); var b := Geo.new()
		for k in 8: var a0 := k * TAU / 8; var a1 := (k + 1) * TAU / 8; var g0 := Vector3(sin(a0), 0, cos(a0)) * (6.4 + (k % 3)); var g1 := Vector3(sin(a1), 0, cos(a1)) * (6.4 + ((k + 1) % 8 % 3)); b.q("moss" if i in [2, 7] else ("panel" if i in [1, 6, 8] else ("icesnow" if i == 3 else ("ash" if i == 4 else ("sand" if i == 5 else "grass")))), c + g0, c + g1, c + g1 * 0.01, c + g0 * 0.01, 2.5); b.q("rock", c - Vector3.UP * 7.0, c - Vector3.UP * 7.0 + g1 * 0.02, c + g1, c + g0, 3.0)
		put(b, "Shard"); p(names[i], c.x, c.z, i * 77.0, c.y, 0.62 if names[i].begins_with("tower") else 1.0)
	mk("start", 0, 0, 0); mk("hero", 0, 0, 0); mk("neira", -2.6, -3.4, 25); mk("pet", 1.7, 0.9, 0); mk("cam", 0, 7, 0)
