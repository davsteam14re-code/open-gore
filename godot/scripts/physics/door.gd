class_name Door
extends Interactable
## Porta funcional com dobradica animada, macaneta que gira, colisao movel e som.
## A geometria e montada em runtime; o mapa apenas chama configure() e posiciona.

var width := 1.0
var height := 2.1
var thickness := 0.06
var hinge_side := 1.0      # +1 = dobradica no lado -X
var open_into := 1.0       # +1 abre para -Z
var open_angle := 95.0
var start_open := false
var locked := false
var door_material := "wood_dark"

var hinge: Node3D
var _open := false
var _busy := false
var _handle: Node3D
var _handle_rest_z := 0.0


func configure(w: float, h: float, side: float = 1.0, into: float = 1.0, mat: String = "wood_dark", is_locked: bool = false, opened: bool = false) -> void:
	width = w
	height = h
	hinge_side = side
	open_into = into
	door_material = mat
	locked = is_locked
	start_open = opened


func _ready() -> void:
	add_to_group("interactable")
	_build()
	_open = start_open
	if start_open:
		hinge.rotation.y = _target_angle()
	prompt = _prompt_text()


func _build() -> void:
	hinge = Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-hinge_side * width * 0.5, 0, 0)
	add_child(hinge)

	var body := AnimatableBody3D.new()
	body.name = "PanelBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(hinge_side * width * 0.5, height * 0.5, 0)
	hinge.add_child(body)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width - 0.02, height - 0.02, thickness)
	cs.shape = shape
	body.add_child(cs)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width - 0.02, height - 0.02, thickness)
	mesh.mesh = box
	mesh.material_override = MaterialLibrary.get_mat(door_material)
	body.add_child(mesh)

	# detalhes: painel rebaixado e macaneta
	var inset := MeshInstance3D.new()
	var ibox := BoxMesh.new()
	ibox.size = Vector3(width * 0.62, height * 0.34, thickness + 0.008)
	inset.mesh = ibox
	inset.material_override = MaterialLibrary.get_mat("wood")
	inset.position = Vector3(0, 0.12, 0)
	body.add_child(inset)

	_handle = Node3D.new()
	_handle.name = "HandlePivot"
	_handle.position = Vector3(hinge_side * (width * 0.5 - 0.1), 0.02, -thickness * 0.5 - 0.016)
	body.add_child(_handle)

	var rose := MeshInstance3D.new()
	var rose_mesh := CylinderMesh.new()
	rose_mesh.top_radius = 0.022
	rose_mesh.bottom_radius = 0.022
	rose_mesh.height = 0.018
	rose.rotation_degrees = Vector3(90, 0, 0)
	rose.mesh = rose_mesh
	rose.material_override = MaterialLibrary.get_mat("metal_dark")
	_handle.add_child(rose)

	var lever := MeshInstance3D.new()
	var lever_mesh := BoxMesh.new()
	lever_mesh.size = Vector3(0.095, 0.018, 0.018)
	lever.mesh = lever_mesh
	lever.position = Vector3(hinge_side * 0.045, 0, -0.028)
	lever.material_override = MaterialLibrary.get_mat("metal")
	_handle.add_child(lever)

	var keyhole := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.007
	km.bottom_radius = 0.007
	km.height = 0.01
	keyhole.rotation_degrees = Vector3(90, 0, 0)
	keyhole.mesh = km
	keyhole.position = Vector3(hinge_side * 0.06, -0.12, -0.01)
	keyhole.material_override = MaterialLibrary.get_mat("brass")
	_handle.add_child(keyhole)


func _target_angle() -> float:
	return deg_to_rad(open_angle) * open_into * hinge_side


func interact(_player: Node) -> void:
	if _busy:
		return
	if locked:
		AudioManager.play_3d("gun_empty", global_position + Vector3(0, 1.0, 0), -4.0)
		prompt = "Trancada"
		return
	_busy = true
	_open = not _open
	var target := _target_angle() if _open else 0.0
	AudioManager.play_3d("door_creak", global_position + Vector3(0, 1.2, 0), -3.0, randf_range(0.9, 1.12))
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(hinge, "rotation:y", target, 0.55)
	var tw2 := create_tween()
	tw2.tween_property(_handle, "rotation:z", hinge_side * deg_to_rad(22.0) if _open else 0.0, 0.12)
	tw2.tween_property(_handle, "rotation:z", 0.0, 0.25).set_delay(0.4)
	tw.finished.connect(func() -> void:
		_busy = false
		prompt = _prompt_text()
		if not _open:
			AudioManager.play_3d("door_slam", global_position + Vector3(0, 1.0, 0), -3.0)
	)


func _prompt_text() -> String:
	if locked:
		return "Trancada"
	return "Fechar porta" if _open else "Abrir porta"
