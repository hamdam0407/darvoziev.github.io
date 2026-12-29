class_name FloorMirror
extends SubViewport
## Отражение в мокром асфальте и гладком полу: вторая камера смотрит на мир «из-под пола» в маленький кадр.
## Рисуется без теней, сглаживания и свечения; на низком качестве и при нехватке кадров выключается.
const SKIP := 1 << 18      ## слой «не отражать»: сам пол
const ONLY := 1 << 16     ## слой, который видит только отражение: крупная склейка мира, лампы, персонажи
const SUN := 1 << 17       ## слой солнца: отражению не нужны его тени
var y := 0.0
var mats: Array[ShaderMaterial] = []
var _cam: Camera3D
func _init() -> void: name = "Mirror"; process_priority = 1000
func setup(loc: Location, height: float) -> void:
	y = height; positional_shadow_atlas_size = 0; msaa_3d = Viewport.MSAA_DISABLED; mesh_lod_threshold = 8.0; use_occlusion_culling = false; render_target_update_mode = SubViewport.UPDATE_ALWAYS; loc.add_child(self)
	_cam = Camera3D.new(); add_child(_cam); _cam.cull_mask = ONLY; _cam.current = true
	if loc.weather and loc.weather.env.environment: var e: Environment = loc.weather.env.environment.duplicate(); e.glow_enabled = false; e.adjustment_enabled = false; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; _cam.environment = e
	for m in mats: m.set_shader_parameter("mirror", get_texture())
	apply()
func apply() -> void:
	var on := Settings.mirror(); render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED; set_process(on)
	for m in mats: m.set_shader_parameter("mirror_k", 1.0 if on else 0.0)
	var v := Vector2(get_tree().root.size) * (0.42 if Settings.quality > 1 else 0.3); size = Vector2i(maxi(64, int(v.x)), maxi(64, int(v.y)))
func _process(_d: float) -> void:
	var c := get_tree().root.get_camera_3d()
	if c == null: return
	var t := c.global_transform; var r := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_cam.global_transform = Transform3D(Basis(r.call(t.basis.x), -r.call(t.basis.y), r.call(t.basis.z)), Vector3(t.origin.x, 2.0 * y - t.origin.y, t.origin.z)); _cam.fov = c.fov; _cam.near = c.near; _cam.far = minf(c.far, 160.0); _cam.keep_aspect = c.keep_aspect
