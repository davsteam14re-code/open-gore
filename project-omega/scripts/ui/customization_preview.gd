class_name PreviaPersonagem
extends SubViewportContainer
## Prévia 3D do personagem na tela de personalização.
## Arrastar com o botão esquerdo gira a câmera; a roda do mouse aproxima/afasta.
## Gira sozinho devagar quando o usuário não está interagindo.

const DISTANCIA_MIN := 1.2
const DISTANCIA_MAX := 4.5
const ALTURA_ALVO := 0.95

var humanoide: Humanoide
var camera: Camera3D

var _angulo := 0.35
var _distancia := 2.6
var _arrastando := false
var _pausa_giro := 2.5


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vp := get_node_or_null("Viewport") as SubViewport
	if vp == null:
		DebugManager.erro("[Previa] SubViewport ausente.")
		return
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_montar_cena(vp)
	_atualizar_camera()


func _montar_cena(vp: SubViewport) -> void:
	# Ambiente escuro com luz principal e preenchimento colorido.
	var mundo := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.06, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.58, 0.62)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	mundo.environment = env
	vp.add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-42, 35, 0)
	sol.light_color = Color(1.0, 0.96, 0.9)
	sol.light_energy = 1.4
	sol.shadow_enabled = false
	vp.add_child(sol)

	var preenchimento := OmniLight3D.new()
	preenchimento.name = "Preenchimento"
	preenchimento.position = Vector3(-1.6, 2.2, 1.8)
	preenchimento.light_color = Color(0.55, 0.65, 1.0)
	preenchimento.light_energy = 0.7
	preenchimento.omni_range = 6.0
	preenchimento.shadow_enabled = false
	vp.add_child(preenchimento)

	# Piso em disco para dar noção de profundidade.
	var piso := MeshInstance3D.new()
	piso.name = "Piso"
	var cil := CylinderMesh.new()
	cil.top_radius = 0.9
	cil.bottom_radius = 0.9
	cil.height = 0.06
	cil.radial_segments = 40
	piso.mesh = cil
	piso.position = Vector3(0, -0.03, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.13, 0.16)
	mat.roughness = 0.55
	mat.metallic = 0.25
	piso.material_override = mat
	vp.add_child(piso)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 38.0
	vp.add_child(camera)
	camera.current = true

	humanoide = Humanoide.new()
	humanoide.name = "Humanoide"
	# O rosto do personagem aponta para -Z; gira para encarar a câmera inicial.
	humanoide.rotation.y = PI
	vp.add_child(humanoide)


func _process(delta: float) -> void:
	if _arrastando or camera == null:
		return
	_pausa_giro -= delta
	if _pausa_giro <= 0.0:
		_angulo += delta * 0.25
		_atualizar_camera()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var e := evento as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = e.pressed
			_pausa_giro = 2.5
			accept_event()
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distancia = clampf(_distancia - 0.2, DISTANCIA_MIN, DISTANCIA_MAX)
			_atualizar_camera()
			accept_event()
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distancia = clampf(_distancia + 0.2, DISTANCIA_MIN, DISTANCIA_MAX)
			_atualizar_camera()
			accept_event()
	elif evento is InputEventMouseMotion and _arrastando:
		_angulo -= (evento as InputEventMouseMotion).relative.x * 0.01
		_pausa_giro = 2.5
		_atualizar_camera()
		accept_event()


func _atualizar_camera() -> void:
	if camera == null:
		return
	var alvo := Vector3(0, ALTURA_ALVO, 0)
	var dir := Vector3(sin(_angulo), 0, cos(_angulo))
	camera.position = alvo + dir * _distancia + Vector3(0, 0.18, 0)
	camera.look_at(alvo)
