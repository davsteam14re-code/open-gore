class_name Player
extends CharacterBody3D
## Jogador: movimento em 3a/1a pessoa, camera livre, ragdoll, arsenal, interacao e lanterna.

signal ragdoll_state(active: bool)

const WALK_SPEED := 3.2
const RUN_SPEED := 6.4
const ACCEL := 11.0
const JUMP_VELOCITY := 4.6

var humanoid: Humanoid
var camera_rig: CameraController
var weapons: WeaponManager
var interactor: Interactor
var flashlight: SpotLight3D

var _gravity := 9.8
var _foot_distance := 0.0
var _flash_rig: Node3D
var _flash_on := false


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	add_to_group("player")

	humanoid = Humanoid.new()
	humanoid.name = "Humanoid"
	humanoid.is_player = true
	humanoid.config = GameState.character_config.duplicate()
	add_child(humanoid)
	humanoid.ragdoll_changed.connect(_on_ragdoll_changed)

	camera_rig = CameraController.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.setup(self, humanoid)

	weapons = WeaponManager.new()
	weapons.name = "Weapons"
	add_child(weapons)
	weapons.setup(self, humanoid, camera_rig)
	weapons.recoil_fired.connect(func(amount: float) -> void: camera_rig.add_recoil(amount * 1.5))

	interactor = Interactor.new()
	interactor.name = "Interactor"
	add_child(interactor)
	interactor.setup(camera_rig.get_camera(), self)
	interactor.camera_provider = camera_rig

	_build_flashlight()
	var char_fill := OmniLight3D.new()
	char_fill.name = "CharacterFill"
	char_fill.light_color = Color(1.0, 0.93, 0.86)
	char_fill.light_energy = 0.7
	char_fill.omni_range = 2.9
	char_fill.omni_attenuation = 1.6
	char_fill.shadow_enabled = false
	char_fill.position = Vector3(0, 1.25, 0.45)
	add_child(char_fill)
	GameState.register_player(self)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_flashlight() -> void:
	_flash_rig = Node3D.new()
	_flash_rig.name = "FlashlightRig"
	_flash_rig.top_level = true
	get_tree().current_scene.add_child(_flash_rig)
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(1.0, 0.93, 0.8)
	flashlight.light_energy = 3.2
	flashlight.spot_range = 24.0
	flashlight.spot_angle = 30.0
	flashlight.spot_attenuation = 0.9
	flashlight.shadow_enabled = true
	flashlight.visible = false
	_flash_rig.add_child(flashlight)


func _process(_delta: float) -> void:
	if _flash_rig:
		var cam := camera_rig.get_camera()
		_flash_rig.global_transform = cam.global_transform
	if humanoid and not humanoid.ragdoll.active:
		if Input.is_action_pressed("fire") and not interactor.has_held():
			weapons.handle_trigger(true, false)


func _physics_process(delta: float) -> void:
	if humanoid == null:
		return
	if humanoid.ragdoll.active or camera_rig.mode == CameraController.Mode.FREE:
		humanoid.set_locomotion(0.0)
		return

	var move_basis := camera_rig.get_move_basis()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (move_basis.x * input.x + move_basis.z * input.y).normalized()
	dir.y = 0.0

	var target_speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	var target := dir * target_speed
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	horizontal = horizontal.move_toward(target, ACCEL * maxf(1.0, target_speed) * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	move_and_slide()

	var speed := Vector2(velocity.x, velocity.z).length()
	humanoid.set_locomotion(speed)

	if speed > 0.25:
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-delta * 12.0))

	var cam := camera_rig.get_camera()
	humanoid.set_look_target(cam.global_position - cam.global_basis.z * 10.0)

	if is_on_floor() and speed > 0.5:
		_foot_distance += speed * delta
		var step := 1.1 if speed < 4.5 else 1.55
		if _foot_distance >= step:
			_foot_distance = 0.0
			AudioManager.play_3d("footstep", global_position, -14.0, randf_range(0.8, 1.15))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ragdoll"):
		humanoid.request_ragdoll()
	elif event.is_action_pressed("camera_mode"):
		camera_rig.cycle_mode()
	elif event.is_action_pressed("free_camera"):
		camera_rig.toggle_free()
		interactor.enabled = camera_rig.mode != CameraController.Mode.FREE
	elif event.is_action_pressed("flashlight"):
		toggle_flashlight()
	elif event.is_action_pressed("xray"):
		humanoid.set_xray(not humanoid.is_xray())
		GameState.notify("RAIO-X " + ("ATIVADO" if humanoid.is_xray() else "DESATIVADO"))
	elif event.is_action_pressed("slowmo"):
		Engine.time_scale = 1.0 if Engine.time_scale < 1.0 else 0.3
		GameState.notify("CÂMERA LENTA " + ("ATIVA" if Engine.time_scale < 1.0 else "DESATIVADA"))
	elif event.is_action_pressed("interact"):
		interactor.interact()
	elif event.is_action_pressed("reload"):
		weapons.reload()
	elif event.is_action_pressed("weapon_next"):
		weapons.cycle(1)
	elif event.is_action_pressed("weapon_prev"):
		weapons.cycle(-1)
	elif event.is_action_pressed("fire"):
		if interactor.has_held():
			interactor.throw_held(-camera_rig.get_camera().global_basis.z)
		else:
			weapons.handle_trigger(true, true)
	elif event.is_action_released("fire"):
		weapons.handle_trigger(false, false)
	else:
		for i in range(1, 9):
			if event.is_action_pressed("slot_%d" % i):
				var ids := weapons._weapon_ids()
				if i - 1 < ids.size():
					weapons.equip(ids[i - 1])
				break


func toggle_flashlight() -> void:
	_flash_on = not _flash_on
	flashlight.visible = _flash_on
	AudioManager.play_2d("switch", -6.0)


func set_world_gravity(g: float) -> void:
	_gravity = g


func _on_ragdoll_changed(active: bool) -> void:
	ragdoll_state.emit(active)
	if active:
		if camera_rig.mode == CameraController.Mode.FIRST:
			camera_rig.cycle_mode()
		humanoid.visible = true
		humanoid.set_head_visible(true)
		GameState.notify("[G] Levantar")
	else:
		var hips := humanoid.ragdoll.get_hips_position()
		global_position = Vector3(hips.x, maxf(0.05, hips.y - 0.9), hips.z)
		velocity = Vector3.ZERO
