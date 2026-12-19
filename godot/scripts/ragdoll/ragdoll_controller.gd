class_name RagdollController
extends Node
## Constroi e controla o ragdoll do Humanoid com PhysicalBoneSimulator3D + PhysicalBone3D.
## Joints: cone (ombros/quadris/pescoco/torso), hinge (cotovelos/joelhos/tornozelos).
## Ajustes de estabilidade: massas realistas, damping, solver 12 (project.godot),
## sem auto-colisao entre ossos do ragdoll e excecao de colisao com o capsule do player.

signal ragdoll_toggled(active: bool)

const BONE_DEFS := [
	{"name": "hips", "mass": 10.0, "joint": 0, "r": 0.12, "h": 0.26, "cy": -0.04, "shape": "capsule"},
	{"name": "spine", "mass": 7.0, "joint": 2, "r": 0.11, "h": 0.24, "cy": -0.02, "shape": "capsule"},
	{"name": "chest", "mass": 9.0, "joint": 2, "r": 0.13, "h": 0.28, "cy": 0.02, "shape": "capsule"},
	{"name": "head", "mass": 4.5, "joint": 2, "r": 0.095, "h": 0.20, "cy": 0.10, "shape": "capsule"},
	{"name": "upper_arm_l", "mass": 2.0, "joint": 2, "r": 0.05, "h": 0.26, "cy": -0.14, "shape": "capsule"},
	{"name": "forearm_l", "mass": 1.5, "joint": 3, "r": 0.045, "h": 0.24, "cy": -0.13, "shape": "capsule"},
	{"name": "hand_l", "mass": 0.5, "joint": 3, "r": 0.04, "h": 0.12, "cy": -0.07, "shape": "capsule"},
	{"name": "upper_arm_r", "mass": 2.0, "joint": 2, "r": 0.05, "h": 0.26, "cy": -0.14, "shape": "capsule"},
	{"name": "forearm_r", "mass": 1.5, "joint": 3, "r": 0.045, "h": 0.24, "cy": -0.13, "shape": "capsule"},
	{"name": "hand_r", "mass": 0.5, "joint": 3, "r": 0.04, "h": 0.12, "cy": -0.07, "shape": "capsule"},
	{"name": "thigh_l", "mass": 7.0, "joint": 2, "r": 0.08, "h": 0.40, "cy": -0.20, "shape": "capsule"},
	{"name": "shin_l", "mass": 4.0, "joint": 3, "r": 0.06, "h": 0.40, "cy": -0.20, "shape": "capsule"},
	{"name": "foot_l", "mass": 1.2, "joint": 3, "r": 0.05, "h": 0.10, "cy": -0.04, "shape": "box", "bsize": Vector3(0.11, 0.08, 0.25), "boff": Vector3(0, -0.04, -0.07)},
	{"name": "thigh_r", "mass": 7.0, "joint": 2, "r": 0.08, "h": 0.40, "cy": -0.20, "shape": "capsule"},
	{"name": "shin_r", "mass": 4.0, "joint": 3, "r": 0.06, "h": 0.40, "cy": -0.20, "shape": "capsule"},
	{"name": "foot_r", "mass": 1.2, "joint": 3, "r": 0.05, "h": 0.10, "cy": -0.04, "shape": "box", "bsize": Vector3(0.11, 0.08, 0.25), "boff": Vector3(0, -0.04, -0.07)},
]

var humanoid: Node3D
var skeleton: Skeleton3D
var simulator: PhysicalBoneSimulator3D
var active := false

var _physical: Dictionary = {}
var _built := false


func setup(h: Node3D) -> void:
	humanoid = h
	skeleton = h.skeleton


func activate() -> void:
	if active:
		return
	if not _built:
		_build()
	if simulator == null:
		return
	if humanoid.anim_player:
		pass
	simulator.active = true
	simulator.physical_bones_start_simulation()
	active = true
	ragdoll_toggled.emit(true)


func recover() -> void:
	if not active:
		return
	if simulator:
		simulator.physical_bones_stop_simulation()
		simulator.active = false
	active = false
	if humanoid.anim_player:
		humanoid.anim_player.play("idle", 0.25)
	ragdoll_toggled.emit(false)


func toggle() -> void:
	if active:
		recover()
	else:
		activate()


func get_hips_position() -> Vector3:
	if _physical.has("hips") and is_instance_valid(_physical["hips"]):
		return _physical["hips"].global_position
	return humanoid.global_position


func apply_impulse(world_pos: Vector3, dir: Vector3, force: float) -> void:
	if not active:
		return
	var best: PhysicalBone3D = null
	var best_d := INF
	for pb in _physical.values():
		if not is_instance_valid(pb):
			continue
		var bone_body: PhysicalBone3D = pb
		var d: float = bone_body.global_position.distance_squared_to(world_pos)
		if d < best_d:
			best_d = d
			best = bone_body
	if best:
		best.apply_central_impulse(dir.normalized() * force)


func is_settled() -> bool:
	for pb in _physical.values():
		if not is_instance_valid(pb):
			continue
		var bone_body: PhysicalBone3D = pb
		if bone_body.linear_velocity.length() > 0.45 or bone_body.angular_velocity.length() > 1.4:
			return false
	return true


func _build() -> void:
	if skeleton == null:
		return
	simulator = PhysicalBoneSimulator3D.new()
	simulator.name = "PhysicalBoneSimulator3D"
	skeleton.add_child(simulator)

	for def in BONE_DEFS:
		var bone: String = def["name"]
		var idx := skeleton.find_bone(bone)
		if idx < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + bone
		pb.bone_name = bone
		pb.mass = def["mass"]
		pb.linear_damp = 0.35
		pb.angular_damp = 0.9
		pb.friction = 0.8
		pb.can_sleep = true
		pb.joint_type = def["joint"] as PhysicalBone3D.JointType
		pb.collision_layer = 8
		pb.collision_mask = 1 | 4
		pb.transform = skeleton.get_bone_global_rest(idx)

		var cs := CollisionShape3D.new()
		if def["shape"] == "box":
			var box := BoxShape3D.new()
			box.size = def["bsize"]
			cs.shape = box
			cs.position = def["boff"]
		else:
			var cap := CapsuleShape3D.new()
			cap.radius = def["r"]
			cap.height = maxf(def["h"], def["r"] * 2.0 + 0.02)
			cs.shape = cap
			cs.position = Vector3(0, def["cy"], 0)
		pb.add_child(cs)
		simulator.add_child(pb)
		_physical[bone] = pb

	# evita colisao do ragdoll com o proprio capsule do personagem
	var owner_body := humanoid.get_parent()
	while owner_body and not (owner_body is CollisionObject3D):
		owner_body = owner_body.get_parent()
	if owner_body is CollisionObject3D:
		simulator.physical_bones_add_collision_exception(owner_body.get_rid())

	_built = true
