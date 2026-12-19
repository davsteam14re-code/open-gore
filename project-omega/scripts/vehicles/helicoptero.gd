class_name Helicoptero
extends RigidBody3D
## Helicóptero (ETAPA 6): rotores animados (principal e de cauda), sustentação
## pelo coletivo, controle de altitude, inclinação (arfagem/rolagem/guinada),
## movimento horizontal e pouso estável (estabilizador + amortecimento).

const MASSA := 450.0
const TORQUE_CONTROLE := 4200.0
const ESTABILIZADOR := 3200.0
const AMORTECIMENTO_ANGULAR := 1800.0
const ARRASTO_HORIZONTAL := 45.0

var motor_ligado := false
## 0..1 - 0,6 equilibra o peso.
var coletivo := 0.0
var empuxo_max := MASSA * 9.8 / 0.6
var entrada: EntradaVeiculo

var modo_teste := false
var _teste_arfagem := 0.0
var _teste_rolagem := 0.0
var _teste_guinada := 0.0
var _teste_coletivo := -1.0

var _rotor_principal: Node3D
var _rotor_cauda: Node3D
## Giro acumulado do rotor (rad) - não sofre wrap do euler.
var giro_rotor := 0.0
var _assento: Node3D
var _cam_interna: Camera3D
var _cam_externa: Camera3D


func _ready() -> void:
	add_to_group("veiculos")
	mass = MASSA
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.2, 0)
	collision_layer = RoomBuilder.CAMADA_OBJETOS
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	linear_damp = 0.1
	angular_damp = 2.0
	_construir_modelo()
	_construir_cameras()
	entrada = EntradaVeiculo.new()
	entrada.name = "Entrada"
	add_child(entrada)
	entrada.configurar(self, _assento, _cam_interna, _cam_externa)


func _malha(pai: Node3D, nome: String, tamanho: Vector3, posicao: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = RoomBuilder.material(cor, 0.5, 0.45)
	mi.mesh = mesh
	mi.position = posicao
	pai.add_child(mi)
	return mi


func _construir_modelo() -> void:
	var col := CollisionShape3D.new()
	col.name = "Colisao"
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.6, 1.1, 3.4)
	col.shape = forma
	col.position = Vector3(0, 0.3, 0)
	add_child(col)
	var cor := Color(0.2, 0.28, 0.24)
	_malha(self, "Cabine", Vector3(1.3, 1.0, 2.2), Vector3(0, 0.55, 0), cor)
	_malha(self, "Nariz", Vector3(1.0, 0.7, 0.8), Vector3(0, 0.45, -1.4), cor)
	_malha(self, "Cauda", Vector3(0.28, 0.28, 2.4), Vector3(0, 0.65, 2.0), cor)
	_malha(self, "EstabilizadorCauda", Vector3(0.08, 0.8, 0.6), Vector3(0, 0.9, 3.0), cor)
	_malha(self, "Vidro", Vector3(1.1, 0.45, 0.06), Vector3(0, 0.75, -1.12), Color(0.5, 0.7, 0.85))
	# Patins.
	for lado in [-1.0, 1.0]:
		_malha(self, "Patim%d" % int(lado), Vector3(0.08, 0.08, 2.6), Vector3(lado * 0.7, -0.3, 0), Color(0.2, 0.2, 0.22))
		_malha(self, "Suporte%d" % int(lado), Vector3(0.06, 0.5, 0.06), Vector3(lado * 0.5, 0.0, 0), Color(0.2, 0.2, 0.22))
	# Rotor principal animado.
	_rotor_principal = Node3D.new()
	_rotor_principal.name = "RotorPrincipal"
	_rotor_principal.position = Vector3(0, 1.25, 0)
	add_child(_rotor_principal)
	_malha(_rotor_principal, "Mastro", Vector3(0.12, 0.4, 0.12), Vector3.ZERO, Color(0.25, 0.25, 0.27))
	for i in 2:
		var pa := _malha(_rotor_principal, "Pa%d" % i, Vector3(9.0, 0.04, 0.22), Vector3.ZERO, Color(0.15, 0.15, 0.16))
		pa.rotation.y = i * PI / 2
	# Rotor de cauda.
	_rotor_cauda = Node3D.new()
	_rotor_cauda.name = "RotorCauda"
	_rotor_cauda.position = Vector3(0.2, 0.9, 3.2)
	add_child(_rotor_cauda)
	for i in 2:
		var pc := _malha(_rotor_cauda, "PaCauda%d" % i, Vector3(0.04, 1.3, 0.16), Vector3.ZERO, Color(0.15, 0.15, 0.16))
		pc.rotation.x = i * PI / 2
	_assento = Node3D.new()
	_assento.name = "Assento"
	_assento.position = Vector3(0, 0.5, -0.4)
	add_child(_assento)


func _construir_cameras() -> void:
	_cam_interna = Camera3D.new()
	_cam_interna.name = "CameraInterna"
	_cam_interna.position = Vector3(0, 0.95, -1.0)
	_cam_interna.fov = 78
	add_child(_cam_interna)
	_cam_externa = Camera3D.new()
	_cam_externa.name = "CameraExterna"
	_cam_externa.position = Vector3(0, 3.0, 8.0)
	_cam_externa.fov = 65
	add_child(_cam_externa)
	_cam_externa.look_at(Vector3(0, 0.5, 0))


# ============================================================== CONTROLE

func definir_controle_teste(arfagem: float, rolagem: float, guinada: float, coletivo_teste := -1.0) -> void:
	modo_teste = true
	_teste_arfagem = clampf(arfagem, -1.0, 1.0)
	_teste_rolagem = clampf(rolagem, -1.0, 1.0)
	_teste_guinada = clampf(guinada, -1.0, 1.0)
	_teste_coletivo = coletivo_teste


func liberar_controle_teste() -> void:
	modo_teste = false
	_teste_arfagem = 0.0
	_teste_rolagem = 0.0
	_teste_guinada = 0.0
	_teste_coletivo = -1.0


func ligar_motor() -> void:
	motor_ligado = true
	if coletivo <= 0.0:
		coletivo = 0.6


func _physics_process(delta: float) -> void:
	var coletivo_usado := coletivo
	if modo_teste and _teste_coletivo >= 0.0:
		coletivo_usado = _teste_coletivo
	if _rotor_principal != null and motor_ligado:
		_rotor_principal.rotate_y(delta * 28.0)
		_rotor_cauda.rotate_x(delta * 45.0)
		giro_rotor += delta * 28.0
	if not motor_ligado:
		return
	# Sustentação (empuxo do rotor) ao longo do "cima" do corpo.
	apply_central_force(global_transform.basis.y * empuxo_max * coletivo_usado)
	# Estabilizador: nivela o corpo quando não há comando e freia o giro.
	var comando := Vector3(_teste_arfagem, _teste_guinada, _teste_rolagem)
	if comando.length() < 0.05:
		var inclinacao := global_transform.basis.y.normalized()
		var eixo := inclinacao.cross(Vector3.UP)
		apply_torque(eixo * ESTABILIZADOR - angular_velocity * AMORTECIMENTO_ANGULAR)
	else:
		apply_torque(global_transform.basis * comando * TORQUE_CONTROLE)
	# Arrasto horizontal (estabiliza o deslocamento).
	var horizontal := Vector3(linear_velocity.x, 0, linear_velocity.z)
	apply_central_force(-horizontal * ARRASTO_HORIZONTAL)


# ============================================================== AÇÕES

func interagir(jogador: Node3D = null) -> bool:
	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player") as Node3D
	return entrada.alternar(jogador) if entrada != null else false


func descricao_interacao() -> String:
	return "[E] Entrar · Helicóptero"


func alternar_camera() -> int:
	return entrada.alternar_camera() if entrada != null else -1


func obter_assento() -> Node3D:
	return _assento


func angulo_rotor() -> float:
	return giro_rotor

