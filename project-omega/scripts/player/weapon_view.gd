extends Node3D
## Viewmodel low-poly da pistola, com recuo e clarão do disparo.

var _modelo: Node3D
var _flash: Node3D
var _timer_flash := 0.0
var _pos_base := Vector3.ZERO
var _recuo := Vector3.ZERO


func _ready() -> void:
	_pos_base = position
	montar()


func montar() -> void:
	if _modelo != null and is_instance_valid(_modelo):
		_modelo.queue_free()
	_modelo = Node3D.new()
	_modelo.name = "Modelo"
	add_child(_modelo)

	# Pistola low-poly: corpo, cano, cabo, mira e detalhe laranja.
	_parte(Vector3(0.055, 0.07, 0.2), Vector3(0, 0, -0.06), Color(0.16, 0.17, 0.2), 0.7, 0.35)
	_parte(Vector3(0.032, 0.032, 0.16), Vector3(0, 0.02, -0.22), Color(0.12, 0.12, 0.14), 0.8, 0.3)
	_parte(Vector3(0.05, 0.13, 0.07), Vector3(0, -0.09, 0.02), Color(0.1, 0.1, 0.12), 0.4, 0.6)
	_parte(Vector3(0.02, 0.03, 0.04), Vector3(0, 0.06, -0.13), Color(0.9, 0.4, 0.2), 0.2, 0.4)

	# Clarão do cano (luz + quad) na ponta.
	_flash = Node3D.new()
	_flash.position = Vector3(0, 0.02, -0.32)
	add_child(_flash)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.75, 0.25)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	mi.mesh = q
	_flash.add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.7, 0.3)
	luz.light_energy = 2.0
	luz.omni_range = 3.0
	luz.shadow_enabled = false
	_flash.add_child(luz)
	_flash.visible = false


func _parte(tam: Vector3, pos: Vector3, cor: Color, metal: float, rugosidade: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.metallic = metal
	mat.roughness = rugosidade
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	_modelo.add_child(mi)


## Chamado pelo jogador a cada disparo.
func tocar_recuo() -> void:
	_recuo = Vector3(0, 0.015, 0.07)
	if _flash != null and is_instance_valid(_flash):
		_flash.visible = true
		_timer_flash = 0.05


func _process(delta: float) -> void:
	_recuo = _recuo.lerp(Vector3.ZERO, clampf(delta * 14.0, 0.0, 1.0))
	position = _pos_base + _recuo
	if _timer_flash > 0.0:
		_timer_flash -= delta
		if _timer_flash <= 0.0 and _flash != null and is_instance_valid(_flash):
			_flash.visible = false
