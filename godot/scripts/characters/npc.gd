class_name NPC
extends CharacterBody3D
## NPC humanoide com estados independentes, comportamento reativo, ragdoll hibrido
## e otimizacao por distancia. Estados: idle, walk, run, sit, kneel, lie, ragdoll, recover.

const STATES := ["idle", "walk", "run", "sit", "kneel", "lie", "ragdoll", "recover"]

var humanoid: Humanoid
var state := "idle"
var home := Vector3.ZERO
var wander_radius := 6.0
var player: Node3D

var _timer := 0.0
var _target := Vector3.ZERO
var _hitbox: StaticBody3D
var _speed := 0.0
var _gravity := 9.8


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	add_child(cs)

	humanoid = Humanoid.new()
	humanoid.name = "Body"
	humanoid.outfit_preset = "dummy"
	add_child(humanoid)

	_hitbox = StaticBody3D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 8
	_hitbox.collision_mask = 0
	var hcs := CollisionShape3D.new()
	var hcap := CapsuleShape3D.new()
	hcap.radius = 0.27
	hcap.height = 1.55
	hcs.shape = hcap
	hcs.position = Vector3(0, 0.85, 0)
	_hitbox.add_child(hcs)
	humanoid.add_child(_hitbox)
	humanoid.ragdoll_changed.connect(_on_ragdoll_changed)
	humanoid.died.connect(func() -> void: _set_state("ragdoll"))

	home = global_position
	_target = home
	_timer = randf_range(1.2, 3.5)
	_set_state("idle")


func setup(p: Node3D) -> void:
	player = p


func _on_ragdoll_changed(active: bool) -> void:
	_hitbox.collision_layer = 0 if active else 8
	collision_layer = 0 if active else 2
	if active:
		state = "ragdoll"
	else:
		state = "recover"
		_timer = 0.8


func _set_state(s: String) -> void:
	state = s
	_timer = randf_range(2.2, 5.0)
	match s:
		"idle":
			humanoid.clear_pose()
			humanoid.set_locomotion(0.0)
			humanoid.set_expression("neutral", 1.0, 0.5)
		"walk", "run":
			humanoid.clear_pose()
			_target = _random_point()
		"sit":
			humanoid.force_pose("sit")
		"kneel":
			humanoid.force_pose("kneel")
		"lie":
			humanoid.force_pose("lie")
		"ragdoll":
			humanoid.balance.lose_balance(1.35, Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)))
		"recover":
			humanoid.balance.start_recover()


func _random_point() -> Vector3:
	var a := randf_range(0.0, TAU)
	var r := randf_range(1.0, wander_radius)
	return home + Vector3(cos(a) * r, 0, sin(a) * r)


func _physics_process(delta: float) -> void:
	if humanoid == null:
		return
	_timer -= delta
	if player:
		humanoid.set_look_target(player.global_position + Vector3(0, 1.4, 0))
		var dist := global_position.distance_to(player.global_position)
		humanoid.anim_player.active = dist < 45.0
		if dist > 70.0:
			visible = false
		else:
			visible = true

	if humanoid.ragdoll.active:
		velocity = Vector3.ZERO
		return

	var move_speed := 0.0
	match state:
		"walk":
			move_speed = 1.5
		"run":
			move_speed = 4.4
		_:
			move_speed = 0.0

	if move_speed > 0.0:
		var to := _target - global_position
		to.y = 0
		if to.length() < 0.6:
			_target = _random_point()
		else:
			var dir := to.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
			var yaw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-delta * 8.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	humanoid.set_locomotion(Vector2(velocity.x, velocity.z).length())

	if _timer <= 0.0:
		_choose_next()


func _choose_next() -> void:
	# prioridades: ragdoll/recover primeiro, depois comportamento social/ocioso
	if humanoid.ragdoll.active:
		_timer = 1.0
		return
	if player and global_position.distance_to(player.global_position) < 4.0 and randf() < 0.35:
		humanoid.set_expression("surprise", 0.7, 1.5)
		_set_state("idle")
		return
	var pool := ["idle", "idle", "walk", "walk", "sit", "kneel", "lie", "run"]
	_set_state(pool[randi() % pool.size()])
