extends Node
## Autoload: preferencias persistentes + input map + aplicacao em runtime.

signal settings_changed
signal graphics_changed

const PATH := "user://settings.cfg"

var master_volume := 0.8
var music_volume := 0.55
var sfx_volume := 0.85
var graphics_preset := 1
var resolution := Vector2i(1600, 900)
var fullscreen := false
var fps_limit := 120
var sensitivity := 0.12
var invert_y := false
var shadow_quality := 2
var render_distance := 80.0
var language := "pt_BR"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	Loc.language = language
	apply_all()


# ---------------------------------------------------------------- input

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(btn: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	return e


func _action(name: String, events: Array) -> void:
	if InputMap.has_action(name):
		InputMap.erase_action(name)
	InputMap.add_action(name, 0.18)
	for e in events:
		InputMap.action_add_event(name, e)


func _setup_input() -> void:
	_action("move_forward", [_key(KEY_W), _key(KEY_UP)])
	_action("move_back", [_key(KEY_S), _key(KEY_DOWN)])
	_action("move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_action("move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_action("jump", [_key(KEY_SPACE)])
	_action("run", [_key(KEY_SHIFT)])
	_action("interact", [_key(KEY_E)])
	_action("fire", [_mouse(MOUSE_BUTTON_LEFT)])
	_action("aim", [_mouse(MOUSE_BUTTON_RIGHT)])
	_action("reload", [_key(KEY_R)])
	_action("ragdoll", [_key(KEY_G)])
	_action("camera_mode", [_key(KEY_V)])
	_action("free_camera", [_key(KEY_C)])
	_action("inventory", [_key(KEY_TAB)])
	_action("pause", [_key(KEY_ESCAPE)])
	_action("weapon_next", [_mouse(MOUSE_BUTTON_WHEEL_DOWN)])
	_action("weapon_prev", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	_action("flashlight", [_key(KEY_F)])
	_action("slot_1", [_key(KEY_1)])
	_action("slot_2", [_key(KEY_2)])
	_action("slot_3", [_key(KEY_3)])
	_action("slot_4", [_key(KEY_4)])
	_action("slot_5", [_key(KEY_5)])
	_action("slot_6", [_key(KEY_6)])
	_action("slot_7", [_key(KEY_7)])
	_action("slot_8", [_key(KEY_8)])
	_action("xray", [_key(KEY_X)])
	_action("slowmo", [_key(KEY_B)])


# ---------------------------------------------------------------- persistencia

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	graphics_preset = cfg.get_value("video", "graphics", graphics_preset)
	resolution = cfg.get_value("video", "resolution", resolution)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	fps_limit = cfg.get_value("video", "fps_limit", fps_limit)
	shadow_quality = cfg.get_value("video", "shadow_quality", shadow_quality)
	render_distance = cfg.get_value("video", "render_distance", render_distance)
	sensitivity = cfg.get_value("gameplay", "sensitivity", sensitivity)
	if is_equal_approx(sensitivity, 0.22):
		sensitivity = 0.12
	invert_y = cfg.get_value("gameplay", "invert_y", invert_y)
	language = cfg.get_value("gameplay", "language", language)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "graphics", graphics_preset)
	cfg.set_value("video", "resolution", resolution)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "fps_limit", fps_limit)
	cfg.set_value("video", "shadow_quality", shadow_quality)
	cfg.set_value("video", "render_distance", render_distance)
	cfg.set_value("gameplay", "sensitivity", sensitivity)
	cfg.set_value("gameplay", "invert_y", invert_y)
	cfg.set_value("gameplay", "language", language)
	cfg.save(PATH)


# ---------------------------------------------------------------- aplicacao

func apply_all() -> void:
	apply_audio()
	apply_window()
	apply_engine()
	settings_changed.emit()


func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, _vol_db(master_volume))
	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, _vol_db(music_volume))
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, _vol_db(sfx_volume))
	var ui_idx := AudioServer.get_bus_index("UI")
	if ui_idx >= 0:
		AudioServer.set_bus_volume_db(ui_idx, _vol_db(sfx_volume * 0.9))


func _vol_db(v: float) -> float:
	if v <= 0.001:
		return -80.0
	return linear_to_db(clampf(v, 0.0, 1.0))


func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(resolution)
		var screen := DisplayServer.window_get_current_screen()
		var screen_size := DisplayServer.screen_get_size(screen)
		DisplayServer.window_set_position((screen_size - resolution) / 2)


func apply_engine() -> void:
	Engine.max_fps = fps_limit if fps_limit > 0 else 0
	graphics_changed.emit()


func apply_graphics_to_viewport(viewport: Viewport) -> void:
	if viewport == null:
		return
	var msaa: int = [0, 1, 2, 2][clampi(graphics_preset, 0, 3)]
	viewport.msaa_3d = msaa as Viewport.MSAA
	var atlas: int = [1024, 2048, 4096, 4096][clampi(shadow_quality, 0, 3)]
	viewport.positional_shadow_atlas_size = atlas
	viewport.use_taa = graphics_preset >= 3


func set_value(key: String, value: Variant) -> void:
	match key:
		"master": master_volume = value
		"music": music_volume = value
		"sfx": sfx_volume = value
		"graphics": graphics_preset = value
		"resolution": resolution = value
		"fullscreen": fullscreen = value
		"fps_limit": fps_limit = value
		"sensitivity": sensitivity = value
		"invert_y": invert_y = value
		"shadow_quality": shadow_quality = value
		"render_distance": render_distance = value
		"language":
			language = value
			Loc.language = value
	save_settings()
	apply_all()


func _exit_tree() -> void:
	MaterialLibrary.clear_cache()
	ClothingCatalog.clear_cache()
