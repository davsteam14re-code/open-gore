class_name BloodStain
extends Node3D
## Mancha de sangue presa ao osso (BoneAttachment3D): acompanha o esqueleto,
## anima o escorrido e desaparece lentamente. Some depois de um tempo longo.

var lifetime := 45.0
var age := 0.0

var _splat_mat: StandardMaterial3D
var _drip_mat: StandardMaterial3D
var _drip: MeshInstance3D
var _drip_len := 0.0
var _max_drip := 0.12


static func create(parent: Node3D, local_pos: Vector3, size: float) -> BloodStain:
	var s := BloodStain.new()
	s.position = local_pos
	parent.add_child(s)
	s._build(size)
	return s


func _build(size: float) -> void:
	_splat_mat = StandardMaterial3D.new()
	_splat_mat.albedo_color = Color(0.35, 0.01, 0.015, 0.95)
	_splat_mat.roughness = 0.25
	_splat_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_splat_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045 * size
	sm.height = 0.09 * size
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.scale = Vector3(1.0, 0.35, 0.55)
	mi.material_override = _splat_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	_drip_mat = _splat_mat.duplicate()
	_drip_mat.albedo_color = Color(0.3, 0.005, 0.01, 0.9)
	_drip = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008 * size
	cm.bottom_radius = 0.004 * size
	cm.height = 1.0
	cm.radial_segments = 6
	_drip.mesh = cm
	_drip.scale = Vector3(1, 0.01, 1)
	_drip.position = Vector3(randf_range(-0.02, 0.02), -0.03, 0.01)
	_drip.material_override = _drip_mat
	_drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drip)

	_max_drip = randf_range(0.06, 0.16) * size


func _process(delta: float) -> void:
	age += delta
	_drip_len = minf(_max_drip, _drip_len + delta * 0.012)
	_drip.scale.y = maxf(0.01, _drip_len)
	_drip.position.y = -0.03 - _drip_len * 0.5
	if age > lifetime * 0.65:
		var a := clampf((lifetime - age) / (lifetime * 0.35), 0.0, 1.0)
		_splat_mat.albedo_color.a = 0.95 * a
		_drip_mat.albedo_color.a = 0.9 * a
	if age >= lifetime:
		queue_free()
