class_name Interactor
extends Node
## Raycast de interacao a partir da camera: portas, interruptores, paineis e objetos
## fisicos (pegar/soltar/arremessar). Avisa a HUD qual e o prompt atual.

signal prompt_changed(text: String)

var camera: Camera3D
var camera_provider: CameraController
var player: CharacterBody3D
var enabled := true
var reach := 3.2

var _target: Node = null
var _held: RigidBody3D = null
var _last_prompt := ""


func setup(cam: Camera3D, p: CharacterBody3D) -> void:
	camera = cam
	player = p


func _physics_process(_delta: float) -> void:
	if camera_provider:
		camera = camera_provider.get_camera()
	if not enabled or camera == null or not is_inside_tree():
		return
	if _held:
		if not is_instance_valid(_held):
			_held = null
		else:
			var target := camera.global_position - camera.global_basis.z * 2.0
			_held.linear_velocity = (target - _held.global_position) * 14.0
			_held.angular_velocity *= 0.82
			if _held.global_position.distance_to(target) > 3.5:
				_held = null
		_set_prompt("[E] Soltar  •  [Clique] Arremessar" if _held else "")
		return

	var hit := _raycast(reach)
	_target = null
	var prompt := ""
	if hit:
		var col: Object = hit["collider"]
		var inter := _find_interactable(col)
		if inter:
			_target = inter
			prompt = inter.get_prompt()
		elif col is RigidBody3D:
			_target = col
			prompt = "Pegar objeto"
	_set_prompt(prompt)


func _raycast(dist: float) -> Dictionary:
	if camera == null:
		return {}
	var from := camera.global_position
	var to := from - camera.global_basis.z * dist
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8 | 16)
	if player:
		q.exclude = [player.get_rid()]
	var space := camera.get_world_3d().direct_space_state
	return space.intersect_ray(q)


func _find_interactable(node: Object) -> Node:
	var cur := node as Node
	while cur:
		if cur.has_method("get_prompt") and cur.has_method("interact"):
			return cur
		cur = cur.get_parent()
	return null


func interact() -> void:
	if _held:
		_held = null
		return
	if _target == null or not is_instance_valid(_target):
		return
	if _target.has_method("interact"):
		_target.interact(player)
	elif _target is RigidBody3D:
		_held = _target as RigidBody3D


func has_held() -> bool:
	return _held != null and is_instance_valid(_held)


func throw_held(dir: Vector3) -> void:
	if _held and is_instance_valid(_held):
		_held.linear_velocity = dir.normalized() * 16.0 + Vector3.UP * 1.5
		_held.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		_held = null


func _set_prompt(text: String) -> void:
	if text != _last_prompt:
		_last_prompt = text
		prompt_changed.emit(text)
