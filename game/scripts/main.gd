class_name Main
extends Node
## Корневая сцена: мир, камера, интерфейс, главное меню с живым фоном.
var world: Node3D
var rig: CameraRig
var hud: HUD
var dlg: DialogueUI
var menu: GameMenu
var rift: RiftRun

func _ready() -> void:
	world = Node3D.new(); world.name = "World"; add_child(world); rig = CameraRig.new(); rig.name = "Camera"; add_child(rig); hud = HUD.new(); hud.name = "HUD"; add_child(hud); dlg = DialogueUI.new(); dlg.name = "Dialogue"; add_child(dlg); menu = GameMenu.new(); menu.name = "Menu"; add_child(menu)
	rift = RiftRun.new(); rift.name = "Rift"; rift.main = self; add_child(rift); add_child(RiftHud.new()); var rm := RiftMenu.new(); rm.main = self; add_child(rm)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE; rig.process_mode = Node.PROCESS_MODE_PAUSABLE; Director.main = self
	if OS.get_cmdline_user_args().has("--test") and ResourceLoader.exists("res://dev/playtest.gd"): add_child((load("res://dev/playtest.gd") as GDScript).new())
	else: show_menu()

func show_menu() -> void:
	Game.in_game = false; hud.set_play(false); Game.reset(); Director.env_over = "dusk_rain"; await Director.travel("town", "park", true); Director.env_over = ""
	if Director.loc() == null: return
	Director.pl().visual.visible = false; for e in get_tree().get_nodes_in_group("enemy"): e.queue_free()
	rig.shot(Vector3(-13.5, 2.3, 9.5), Vector3(4, 2.6, -8), 48.0, 0.0, Vector3(0.05, 0.004, 0.0)); Director.pl().visual.visible = false; Sound.music("menu"); menu.open_main(); hud.fade(0.0, 1.6)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: _back()
	elif w == NOTIFICATION_APPLICATION_PAUSED: # приложение свернули
		if rift and rift.active: Profile.save(); RiftMenu.instance.pause()
		if Game.in_game: Director.autosave(); if not Director.busy: menu.pause("quests")
func _unhandled_input(e: InputEvent) -> void: if e.is_action_pressed("pause"): _back()
func _back() -> void:
	if rift and rift.active: RiftMenu.instance.back()
	else: menu.back()
