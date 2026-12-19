class_name Aviao
extends RigidBody3D
## Avião pequeno (ETAPA 6): física de voo simplificada com sustentação
## (proporcional ao quadrado da velocidade), arrasto, gravidade (da engine),
## empuxo do motor e controles de guinada, arfagem e rolagem. Decola e pousa.

const MASSA := 320.0
const EMPUXO_MAX := 3000.0
const COEF_SUSTENTACAO := 5.0
const COEF_ARRASTO := 0.35
const TORQUE_CONTROLE := 2600.0

var motor_ligado := false
var acelerador := 0.0
var entrada: EntradaVeiculo

var modo_teste := false
var _teste_acelerador := 0.0
var _teste_arfagem := 0.0
var _teste_rolagem := 0.0
var _teste_guinada := 0.0

var _helice: Node3D
var _assento: Node3D
var _cam_interna: Camera3D
var _cam_externa: Camera3D
var _tempo := 0.0


func _ready() -> void:
	add_to_group("veiculos")
	mass = MASSA
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.1, 0.2)
	collision_layer = RoomBuilder.CAMADA_OBJETOS
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	linear_damp = 0.05
	angular_damp = 1.4
	var material_fisico := PhysicsMaterial.new()
	material_fisico.friction = 0.15
	physics_material_override = material_fisico
	_construir_modelo()
	_construir_cameras()
	entrada = EntradaVeiculo.new()
	entrada.name = "Entrada"
	add_child(entrada)
	entrada.configurar(self, _assento, _cam_interna, _cam_externa)


func _malha(pai: Node3D, nome: String, tamanho: Vector3, posicao: Vector3, cor: Color, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = RoomBuilder.material(cor, 0.4, 0.45)
	mi.mesh = mesh
	mi.position = posicao
	mi.rotation = giro
	pai.add_child(mi)
	return mi


func _construir_modelo() -> void:
	var col := CollisionShape3D.new()
	col.name = "Colisao"
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.3, 0.7, 4.6)
	col.shape = forma
	col.position = Vector3(0, 0.3, 0)
	add_child(col)
	var cor := Color(0.75, 0.78, 0.82)
	_malha(self, "Fuselagem", Vector3(0.8, 0.7, 3.6), Vector3(0, 0.35, 0), cor)
	_malha(self, "Nariz", Vector3(0.5, 0.45, 0.9), Vector3(0, 0.35, -2.1), cor)
	_malha(self, "Asa", Vector3(8.0, 0.1, 1.1), Vector3(0, 0.5, -0.1), Color(0.65, 0.68, 0.72))
	_malha(self, "AsaTras", Vector3(2.6, 0.08, 0.7), Vector3(0, 0.55, 1.8), Color(0.65, 0.68, 0.72))
	_malha(self, "Estabilizador", Vector3(0.08, 1.0, 0.7), Vector3(0, 0.85, 1.8), Color(0.65, 0.68, 0.72))
	_malha(self, "Cockpit", Vector3(0.62, 0.4, 1.1), Vector3(0, 0.72, -0.8), Color(0.5, 0.7, 0.85))
	# Trem de pouso.
	for p in [Vector3(-0.5, 0.0, -1.2), Vector3(0.5, 0.0, -1.2), Vector3(0, 0.0, 1.4)]:
		var roda := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.18
		mesh.bottom_radius = 0.18
		mesh.height = 0.14
		mesh.material = RoomBuilder.material(Color(0.08, 0.08, 0.09))
		roda.mesh = mesh
		roda.position = p + Vector3(0, -0.05, 0)
		roda.rotation.z = PI / 2
		add_child(roda)
	_helice = Node3D.new()
	_helice.name = "Helice"
	_helice.position = Vector3(0, 0.35, -2.6)
	add_child(_helice)
	_malha(_helice, "Pa", Vector3(0.1, 1.6, 0.06), Vector3.ZERO, Color(0.2, 0.2, 0.22))
	_malha(_helice, "Pa2", Vector3(1.6, 0.1, 0.06), Vector3.ZERO, Color(0.2, 0.2, 0.22))
	_assento = Node3D.new()
	_assento.name = "Assento"
	_assento.position = Vector3(0, 0.55, -0.6)
	add_child(_assento)


func _construir_cameras() -> void:
	_cam_interna = Camera3D.new()
	_cam_interna.name = "CameraInterna"
	_cam_interna.position = Vector3(0, 1.0, -0.7)
	_cam_interna.fov = 75
	add_child(_cam_interna)
	_cam_externa = Camera3D.new()
	_cam_externa.name = "CameraExterna"
	_cam_externa.position = Vector3(0, 3.5, 9.0)
	_cam_externa.fov = 65
	add_child(_cam_externa)
	_cam_externa.look_at(Vector3(0, 0.5, 0))


# ============================================================== CONTROLE

func definir_controle_teste(acelerador: float, arfagem: float, rolagem: float, guinada: float) -> void:
	modo_teste = true
	_teste_acelerador = clampf(acelerador, -1.0, 1.0)
	_teste_arfagem = clampf(arfagem, -1.0, 1.0)
	_teste_rolagem = clampf(rolagem, -1.0, 1.0)
	_teste_guinada = clampf(guinada, -1.0, 1.0)


func liberar_controle_teste() -> void:
	modo_teste = false
	_teste_acelerador = 0.0
	_teste_arfagem = 0.0
	_teste_rolagem = 0.0
	_teste_guinada = 0.0


func ligar_motor() -> void:
	motor_ligado = true


func _physics_process(delta: float) -> void:
	_tempo += delta
	_atualizar_controles()
	_aplicar_fisica(delta)
	if _helice != null and motor_ligado:
		_helice.rotate_z(delta * (20.0 + 40.0 * acelerador))


func _atualizar_controles() -> void:
	if modo_teste:
		acelerador = _teste_acelerador
		return
	if entrada != null and entrada.ocupado():
		acelerador = Input.get_axis("move_back", "move_forward")
		_teste_arfagem = Input.get_axis("move_forward", "move_back")
		_teste_rolagem = -Input.get_axis("move_left", "move_right")
		_teste_guinada = -Input.get_axis("move_left", "move_right")


func _aplicar_fisica(_delta: float) -> void:
	var velocidade := linear_velocity
	var local := global_transform.basis.inverse() * velocidade
	var frente := -local.z
	var velocidade_frente := maxf(frente, 0.0)
	var v2 := velocidade_frente * velocidade_frente
	var sustentacao := global_transform.basis.y * clampf(v2 * COEF_SUSTENTACAO, 0.0, MASSA * 9.8 * 4.0)
	var arrasto := -velocidade * velocidade.length() * COEF_ARRASTO
	apply_central_force(sustentacao + arrasto)
	if motor_ligado or modo_teste:
		apply_central_force(-global_transform.basis.z * EMPUXO_MAX * acelerador)
	# Controles de voo (X = arfagem, Y = guinada, Z = rolagem).
	var comando := Vector3(_teste_arfagem, _teste_guinada, _teste_rolagem)
	apply_torque(global_transform.basis * comando * TORQUE_CONTROLE)
	# Amortecimento angular extra para não girar sem parar.
	apply_torque(-angular_velocity * 400.0)


# ============================================================== AÇÕES

func interagir(jogador: Node3D = null) -> bool:
	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player") as Node3D
	return entrada.alternar(jogador) if entrada != null else false


func descricao_interacao() -> String:
	return "[E] Entrar · Avião"


func alternar_camera() -> int:
	return entrada.alternar_camera() if entrada != null else -1


func obter_assento() -> Node3D:
	return _assento

