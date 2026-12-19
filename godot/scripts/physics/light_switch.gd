class_name LightSwitch
extends Interactable
## Interruptor de luz: placa, alavanca e controle real das luzes conectadas.

var lights: Array = []
var _energies: Dictionary = {}
var _on := true
var _nub: MeshInstance3D
var _nub_mat: StandardMaterial3D


func configure(light_nodes: Array, start_on: bool = true) -> void:
	lights = light_nodes
	_on = start_on


func _ready() -> void:
	add_to_group("interactable")
	_build()
	_capture_energies()
	_apply_state(_on, false)
	prompt = "Apagar luz" if _on else "Acender luz"


func _build() -> void:
	var plate := MeshKit.box(self, Vector3(0.09, 0.14, 0.018), Vector3.ZERO, "plastic", Vector3.ZERO, "Plate")
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nub_mat = StandardMaterial3D.new()
	_nub_mat.albedo_color = Color("ff5a3c")
	_nub_mat.emission_enabled = true
	_nub_mat.emission = Color("ff5a3c")
	_nub_mat.emission_energy_multiplier = 1.6
	_nub = MeshKit.box(self, Vector3(0.032, 0.055, 0.026), Vector3(0, 0, -0.018), "plastic", Vector3(6, 0, 0), "Nub")
	_nub.material_override = _nub_mat
	_nub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.14, 0.2, 0.1)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 0, 0.03)
	add_child(body)


func _capture_energies() -> void:
	for l in lights:
		if is_instance_valid(l) and l is Light3D:
			_energies[l] = l.light_energy


func interact(_player: Node) -> void:
	_on = not _on
	_apply_state(_on, true)
	prompt = "Apagar luz" if _on else "Acender luz"


func _apply_state(on: bool, sound: bool) -> void:
	for l in lights:
		if not is_instance_valid(l):
			continue
		l.visible = on
		if l is Light3D:
			l.light_energy = float(_energies.get(l, 1.0)) if on else 0.0
	if _nub:
		_nub.rotation_degrees.x = 6.0 if on else -6.0
	if _nub_mat:
		_nub_mat.emission_energy_multiplier = 1.6 if on else 0.15
	if sound:
		AudioManager.play_3d("switch", global_position, -5.0)
