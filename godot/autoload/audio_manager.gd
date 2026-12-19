extends Node
## Autoload: sintese/cache de audio, pools de players 2D/3D, musica e ambiente.

var _cache: Dictionary = {}
var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _ui_pool: Array[AudioStreamPlayer] = []
var _ui_next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("UI")
	Settings.apply_audio()
	Settings.settings_changed.connect(func() -> void: Settings.apply_audio())

	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)

	_ambient = AudioStreamPlayer.new()
	_ambient.bus = "SFX"
	add_child(_ambient)

	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "UI"
		add_child(p)
		_ui_pool.append(p)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func get_stream(id: String) -> AudioStreamWAV:
	if not _cache.has(id):
		_cache[id] = SfxSynth.create(id)
	return _cache[id]


func play_2d(id: String, volume_db: float = 0.0, pitch: float = 1.0, bus: String = "SFX") -> void:
	var p := AudioStreamPlayer.new()
	p.stream = get_stream(id)
	p.bus = bus
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func play_ui(id: String, volume_db: float = -6.0) -> void:
	var p := _ui_pool[_ui_next]
	_ui_next = (_ui_next + 1) % _ui_pool.size()
	p.stream = get_stream(id)
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.96, 1.04)
	p.play()


func play_3d(id: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0, max_distance: float = 45.0) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(id)
	p.bus = "SFX"
	p.position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 8.0
	p.max_distance = max_distance
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	scene.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func play_music(id: String = "music_menu", volume_db: float = -10.0) -> void:
	var s := get_stream(id)
	if _music.stream == s and _music.playing:
		return
	_music.stream = s
	_music.volume_db = -40.0
	_music.play()
	var t := create_tween()
	t.tween_property(_music, "volume_db", volume_db, 1.0)


func stop_music(fade: float = 1.0) -> void:
	if not _music.playing:
		return
	var t := create_tween()
	t.tween_property(_music, "volume_db", -50.0, fade)
	t.tween_callback(_music.stop)


func play_ambient(id: String = "ambient", volume_db: float = -18.0) -> void:
	var s := get_stream(id)
	if _ambient.stream == s and _ambient.playing:
		return
	_ambient.stream = s
	_ambient.volume_db = -40.0
	_ambient.play()
	var t := create_tween()
	t.tween_property(_ambient, "volume_db", volume_db, 1.5)


func stop_ambient() -> void:
	_ambient.stop()
