extends Node
## Captura screenshot real do jogo.
## Uso: godot --path . res://tools/capture_runner.tscn -- --scene=<path> --out=<png> [--frames=120] [--size=1280x720] [--screen=maps] [--ui=inventory]

var _frames := 0
var _target := 120
var _out := "user://capture.png"


func _ready() -> void:
	var scene_path := "res://scenes/menus/main_menu.tscn"
	var size := Vector2i.ZERO
	var screen := ""
	var ui := ""
	var time_hour := -1.0
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--scene="):
			scene_path = a.substr(8)
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--frames="):
			_target = int(a.substr(9))
		elif a.begins_with("--size="):
			var parts := a.substr(7).split("x")
			if parts.size() == 2:
				size = Vector2i(int(parts[0]), int(parts[1]))
		elif a.begins_with("--screen="):
			screen = a.substr(9)
		elif a.begins_with("--ui="):
			ui = a.substr(5)
		elif a.begins_with("--time="):
			time_hour = float(a.substr(7))
	if scene_path.contains("medium_city"):
		GameState.current_map = "medium_city"
	elif scene_path.contains("test_room"):
		GameState.current_map = "test_room"
	var packed: PackedScene = load(scene_path)
	if packed == null:
		print("CAPTURE ERROR: cena nao encontrada ", scene_path)
		get_tree().quit(1)
		return
	var inst := packed.instantiate()
	add_child(inst)
	if size != Vector2i.ZERO:
		get_window().size = size
	if screen != "" and inst.has_method("_show_screen"):
		inst.call_deferred("_show_screen", screen)
	if ui == "inventory":
		await get_tree().create_timer(0.4).timeout
		var h = inst.get("hud")
		if h and h.get("_inventory"):
			h._inventory.open()
	elif ui == "firstperson":
		await get_tree().create_timer(0.4).timeout
		var p = inst.get("player")
		if p:
			p.camera_rig.set_mode(CameraController.Mode.FIRST)
	elif ui == "ragdoll":
		await get_tree().create_timer(0.4).timeout
		var p = inst.get("player")
		if p:
			p.humanoid.toggle_ragdoll()
	elif ui == "pause":
		await get_tree().create_timer(0.4).timeout
		GameState.toggle_pause()
	elif ui == "panel":
		await get_tree().create_timer(0.4).timeout
		if inst.has_method("open_panel"):
			inst.open_panel()
	elif ui == "gore":
		await get_tree().create_timer(0.4).timeout
		var ds: Array = inst.get_dummies() if inst.has_method("get_dummies") else []
		if not ds.is_empty():
			var d = ds[0]
			d.apply_damage(70.0, d.global_position + Vector3(0, 1.3, -0.2), Vector3.FORWARD)
	elif ui == "balance":
		await get_tree().create_timer(0.4).timeout
		if inst.has_method("demo_balance"):
			inst.demo_balance()
	elif ui == "xray":
		await get_tree().create_timer(0.4).timeout
		var px = inst.get("player")
		if px:
			px.humanoid.set_xray(true)
	if time_hour >= 0.0:
		var dn = inst.get("day_night")
		if dn:
			dn.time_of_day = time_hour
			dn._apply()
	print("CAPTURE READY ", scene_path)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= _target:
		set_process(false)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURED ", _out, " err=", err, " size=", img.get_size(), " fps=", Engine.get_frames_per_second())
		get_tree().quit(0 if err == OK else 1)
