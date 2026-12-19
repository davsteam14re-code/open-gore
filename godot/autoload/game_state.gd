extends Node
## Autoload: estado global do jogo, transicoes de cena, mapa atual, inventario e personagem.

signal mode_changed(mode: int)
signal notification(text: String)
signal player_spawned(player: Node)
signal map_changed(map_id: String)

enum Mode { MENU, PLAYING, PAUSED }

const MAPS := {
	"test_room": {
		"name_key": "test_room_name",
		"desc_key": "test_room_desc",
		"scene": "res://scenes/environments/test_room.tscn",
		"tag": "LAB / PHYSICS",
		"tag_en": "LAB / PHYSICS",
	},
	"medium_city": {
		"name_key": "city_name",
		"desc_key": "city_desc",
		"scene": "res://scenes/environments/medium_city.tscn",
		"tag": "OPEN WORLD / URBANO",
		"tag_en": "OPEN WORLD / URBAN",
	},
}

var mode: Mode = Mode.MENU
var current_map := "test_room"
var inventory: Inventory = null
var player: Node = null
var equipped_weapon := "pistol_9mm"
var character_config := {
	"name": "SUJEITO 07",
	"skin": "c98d6b",
	"hair": "2e221a",
	"shirt": "8a2f3d",
	"jacket": "3d4452",
	"pants": "3a3f48",
	"head_scale": 1.0,
	"body_scale": 1.0,
}
var stats := {"ragdolls": 0, "shots": 0, "gore_events": 0}

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	inventory = Inventory.new()
	inventory.add_starting_items()
	load_character_config()
	_build_fade()


func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 128
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)


func start_game(map_id: String = "") -> void:
	if map_id != "" and MAPS.has(map_id):
		current_map = map_id
	map_changed.emit(current_map)
	mode = Mode.PLAYING
	mode_changed.emit(mode)
	var path: String = MAPS[current_map]["scene"]
	goto_scene(path)


func goto_scene(path: String, fade: bool = true) -> void:
	if _transitioning:
		return
	_transitioning = true
	if fade:
		await _fade_to(1.0, 0.3)
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Falha ao carregar cena: %s (%s)" % [path, err])
		_transitioning = false
		await _fade_to(0.0, 0.3)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if fade:
		await _fade_to(0.0, 0.5)
	_transitioning = false


func _fade_to(alpha: float, duration: float) -> void:
	if _fade_rect == null:
		return
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", alpha, duration)
	await tween.finished


func return_to_menu() -> void:
	if _transitioning:
		return
	mode = Mode.MENU
	get_tree().paused = false
	mode_changed.emit(mode)
	goto_scene("res://scenes/menus/main_menu.tscn")


func toggle_pause() -> void:
	if mode == Mode.PLAYING:
		mode = Mode.PAUSED
		get_tree().paused = true
	elif mode == Mode.PAUSED:
		mode = Mode.PLAYING
		get_tree().paused = false
	else:
		return
	mode_changed.emit(mode)


func set_paused(paused: bool) -> void:
	if paused and mode == Mode.PLAYING:
		toggle_pause()
	elif not paused and mode == Mode.PAUSED:
		toggle_pause()


func notify(text: String) -> void:
	notification.emit(text)


func register_player(p: Node) -> void:
	player = p
	player_spawned.emit(p)


func is_playing() -> bool:
	return mode == Mode.PLAYING


# ---------------------------------------------------------------- personagem

func load_character_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://character.cfg") != OK:
		return
	for key in character_config.keys():
		character_config[key] = cfg.get_value("character", key, character_config[key])


func save_character_config() -> void:
	var cfg := ConfigFile.new()
	for key in character_config.keys():
		cfg.set_value("character", key, character_config[key])
	cfg.save("user://character.cfg")
