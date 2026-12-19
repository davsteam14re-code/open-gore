class_name CameraController
extends Node3D
## Camera em 3 modos: terceira pessoa, primeira pessoa e camera livre (observacao).
## Segue o player por posicao global (top_level), sem herdar a rotacao do corpo.

signal mode_changed(mode: int)

enum Mode { THIRD, FIRST, FREE }

var player: CharacterBody3D
var humanoid: Humanoid
var mode := Mode.THIRD

var yaw := 0.0
var pitch := -8.0
var distance := 3.1
var free_speed := 9.0

var third_cam: Camera3D
var first_cam: Camera3D
var free_cam: Camera3D

var _recoil := 0.0
var _free_yaw := 0.0
var _free_pitch := 0.0
var _fov_base := 75.0


func _ready() -> void:
	top_level = true
	_build_cameras()


func setup(p: CharacterBody3D, h: Humanoid) -> void:
	player = p
	humanoid = h
	global_position = p.global_position + Vector3(0, 1.5, 0)
	if h:
		h.set_look_target(global_position - global_basis.z * 10.0)


func _build_cameras() -> void:
	third_cam = Camera3D.new()
	third_cam.name = "ThirdPersonCamera"
	third_cam.fov = _fov_base
	third_cam.far = Settings.render_distance
	third_cam.current = true
	add_child(third_cam)

	first_cam = Camera3D.new()
	first_cam.name = "FirstPersonCamera"
	first_cam.fov = _fov_base - 3.0
	first_cam.far = Settings.render_distance
	first_cam.current = false
	add_child(first_cam)


func _process(delta: float) -> void:
	if player == null:
		return
	_recoil = move_toward(_recoil, 0.0, delta * 26.0)
	if mode == Mode.FREE:
		_process_free(delta)
		return
	var pivot := player.global_position + Vector3(0, 1.5, 0)
	if humanoid and humanoid.ragdoll and humanoid.ragdoll.active:
		pivot = humanoid.ragdoll.get_hips_position() + Vector3(0, 0.45, 0)
	elif humanoid and mode == Mode.FIRST:
		pivot = humanoid.get_head_world_position()
	global_position = global_position.lerp(pivot, 1.0 - exp(-delta * 22.0))
	var look_basis := Basis.from_euler(Vector3(deg_to_rad(pitch + _recoil), deg_to_rad(yaw), 0))

	if mode == Mode.THIRD:
		var back := look_basis.z
		var desired := global_position + back * distance
		var from := global_position + Vector3(0, 0.15, 0)
		var q := PhysicsRayQueryParameters3D.create(from, desired, 1)
		if player:
			q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			desired = from + (desired - from).normalized() * maxf(0.35, from.distance_to(hit["position"]) - 0.18)
		third_cam.global_position = third_cam.global_position.lerp(desired, 1.0 - exp(-delta * 16.0))
		third_cam.look_at(global_position + Vector3(0, 0.12, 0), Vector3.UP)
		third_cam.current = true
		first_cam.current = false
	elif mode == Mode.FIRST:
		first_cam.global_position = global_position
		first_cam.global_basis = look_basis
		first_cam.current = true
		third_cam.current = false


func _process_free(delta: float) -> void:
	if free_cam == null:
		return
	var b := Basis.from_euler(Vector3(deg_to_rad(_free_pitch), deg_to_rad(_free_yaw), 0))
	var dir := Vector3.ZERO
	dir += -b.z * Input.get_axis("move_back", "move_forward")
	dir += b.x * Input.get_axis("move_left", "move_right")
	if Input.is_key_pressed(KEY_E):
		dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q):
		dir += Vector3.DOWN
	var speed := free_speed * (2.6 if Input.is_action_pressed("run") else 1.0)
	free_cam.global_position += dir * speed * delta
	free_cam.global_basis = b


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Settings.sensitivity * 0.007
		if mode == Mode.FREE:
			_free_yaw -= event.relative.x * sens
			_free_pitch = clampf(_free_pitch - event.relative.y * sens, -89.0, 89.0)
		else:
			yaw -= event.relative.x * sens
			var dy: float = event.relative.y * sens * (-1.0 if Settings.invert_y else 1.0)
			pitch = clampf(pitch - dy, -85.0, 85.0)


func cycle_mode() -> void:
	if mode == Mode.FREE:
		return
	mode = Mode.FIRST if mode == Mode.THIRD else Mode.THIRD
	_apply_mode()


func toggle_free() -> void:
	if mode == Mode.FREE:
		mode = Mode.THIRD
		if free_cam:
			free_cam.current = false
	else:
		mode = Mode.FREE
		if free_cam == null:
			free_cam = Camera3D.new()
			free_cam.name = "FreeCamera"
			free_cam.fov = _fov_base
			free_cam.far = Settings.render_distance
			get_tree().current_scene.add_child(free_cam)
		var src := get_camera()
		free_cam.global_transform = src.global_transform
		_free_yaw = yaw
		_free_pitch = pitch
		free_cam.current = true
	_apply_mode()


func set_mode(m: Mode) -> void:
	if m == Mode.FREE:
		if mode != Mode.FREE:
			toggle_free()
		return
	if mode == Mode.FREE:
		toggle_free()
	mode = m
	_apply_mode()


func _apply_mode() -> void:
	if humanoid:
		humanoid.set_head_visible(mode != Mode.FIRST)
		humanoid.visible = mode != Mode.FIRST
	third_cam.current = mode == Mode.THIRD
	first_cam.current = mode == Mode.FIRST
	if free_cam and mode == Mode.FREE:
		free_cam.current = true
	mode_changed.emit(mode)


func get_camera() -> Camera3D:
	match mode:
		Mode.FIRST: return first_cam
		Mode.FREE:
			if free_cam: return free_cam
			return third_cam
		_: return third_cam


func get_viewmodel_camera() -> Camera3D:
	return first_cam


func get_move_basis() -> Basis:
	var cam := get_camera()
	var forward := -cam.global_basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	return Basis(right, Vector3.UP, -forward)


func add_recoil(deg: float) -> void:
	_recoil += deg


func is_first_person() -> bool:
	return mode == Mode.FIRST


func mode_name() -> String:
	match mode:
		Mode.FIRST: return "PRIMEIRA PESSOA"
		Mode.FREE: return "CÂMERA LIVRE"
		_: return "TERCEIRA PESSOA"
