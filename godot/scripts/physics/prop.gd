class_name BreakableProp
extends RigidBody3D
## Objeto fisico quebrável (caixas, vasos, vidros). Reage a tiros/golpes e se parte
## em fragmentos fisicos com som. Também pode ser pego/arremessado pelo Interactor.

var health := 30.0
var mat_id := "cardboard"
var gore := false
var broken := false


static func create(parent: Node3D, size: Vector3, pos: Vector3, mat: String, mass: float = 6.0, hp: float = 30.0, rot_deg: Vector3 = Vector3.ZERO) -> BreakableProp:
	var p := BreakableProp.new()
	p.name = "Breakable"
	p.mass = mass
	p.collision_layer = 4
	p.collision_mask = 1 | 2 | 4 | 8
	p.position = pos
	p.rotation_degrees = rot_deg
	p.mat_id = mat
	p.health = hp
	p.continuous_cd = true

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	p.add_child(cs)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = MaterialLibrary.get_mat(mat)
	p.add_child(mi)

	parent.add_child(p)
	return p


func apply_damage(amount: float, hit_pos: Vector3, dir: Vector3) -> void:
	if broken:
		return
	health -= amount
	apply_impulse(dir.normalized() * amount * 0.12, hit_pos - global_position)
	AudioManager.play_3d("hit_wall", hit_pos, -6.0, randf_range(0.9, 1.2))
	if health <= 0.0:
		_shatter(hit_pos, dir)


func _shatter(pos: Vector3, dir: Vector3) -> void:
	broken = true
	var scene := get_tree().current_scene
	if mat_id == "glass":
		AudioManager.play_3d("glass", pos, -2.0)
	else:
		AudioManager.play_3d("hit_wall", pos, -2.0, 0.7)
	if scene:
		for i in 5:
			var size := Vector3(randf_range(0.05, 0.14), randf_range(0.04, 0.1), randf_range(0.05, 0.14))
			var chunk := MeshKit.rigid_box(scene, size, global_position + Vector3(randf_range(-0.1, 0.1), randf_range(0, 0.15), randf_range(-0.1, 0.1)), mat_id, randf_range(0.15, 0.5), Vector3(randf_range(0, 360), randf_range(0, 360), randf_range(0, 360)))
			chunk.collision_mask = 1 | 4
			chunk.apply_central_impulse((dir.normalized() * randf_range(0.6, 2.0) + Vector3.UP * randf_range(0.3, 1.2)) * chunk.mass)
			get_tree().create_timer(12.0).timeout.connect(chunk.queue_free)
	queue_free()
