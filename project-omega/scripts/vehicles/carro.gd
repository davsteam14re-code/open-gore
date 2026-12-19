class_name Carro
extends VehicleBody3D
## Carro dirigível (ETAPA 6): exterior detalhado (rodas, pneus, portas, vidros,
## faróis, lanternas, retrovisores) e interior (bancos, volante, painel).
## Física por VehicleBody3D + 4 VehicleWheel3D (suspensão, tração, direção),
## com acelerar, frear, dar ré, atrito, massa e centro de massa estáveis.
## Entrar/sair pela EntradaVeiculo (câmera interna/externa alternável).

const FORCA_MOTOR := 5000.0
const FORCA_FREIO := 30.0
const ANGULO_DIRECAO := 0.55
const VELOCIDADE_DIRECAO := 2.2

var entrada: EntradaVeiculo
var portas_abertas := false
var farois_ligados := false
var seta_esquerda := false
var seta_direita := false
var ultima_buzina := -INF
var tempo := 0.0

var modo_teste := false
var _teste_acelerador := 0.0
var _teste_freio := 0.0
var _teste_direcao := 0.0

var _rodas: Array[VehicleWheel3D] = []
var _portas: Array[Node3D] = []
var _farois: Array[Node3D] = []
var _lanternas: Array[Node3D] = []
var _setas: Array[Node3D] = []
var _volante: Node3D
var _assento: Node3D
var _cam_interna: Camera3D
var _cam_externa: Camera3D
var _tempo_seta := 0.0
var _piscadas_seta := 0
var _buzina_ligada := false


func _ready() -> void:
	add_to_group("veiculos")
	mass = 1200.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.28, 0.05)
	collision_layer = RoomBuilder.CAMADA_OBJETOS
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	var material_fisico := PhysicsMaterial.new()
	material_fisico.friction = 0.4
	physics_material_override = material_fisico
	linear_damp = 0.05
	angular_damp = 0.6
	_registrar_buzina()
	_construir_chassi()
	_construir_rodas()
	_construir_portas()
	_construir_interior()
	_construir_luzes()
	_construir_cameras()
	entrada = EntradaVeiculo.new()
	entrada.name = "Entrada"
	add_child(entrada)
	entrada.configurar(self, _assento, _cam_interna, _cam_externa)
	brake = 2.0


# ============================================================== MODELO

func _malha(pai: Node3D, nome: String, tamanho: Vector3, posicao: Vector3, cor: Color, metalico := 0.0, rugosidade := 0.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = RoomBuilder.material(cor, metalico, rugosidade)
	mi.mesh = mesh
	mi.position = posicao
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node3D, nome: String, raio: float, altura: float, posicao: Vector3, cor: Color, giro := Vector3.ZERO, metalico := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio
	mesh.bottom_radius = raio
	mesh.height = altura
	mesh.material = RoomBuilder.material(cor, metalico, 0.5)
	mi.mesh = mesh
	mi.position = posicao
	mi.rotation = giro
	pai.add_child(mi)
	return mi


func _construir_chassi() -> void:
	var col := CollisionShape3D.new()
	col.name = "Colisao"
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.8, 0.75, 4.2)
	col.shape = forma
	col.position = Vector3(0, 0.6, 0)
	add_child(col)

	var cor := Color(0.55, 0.1, 0.1)
	_malha(self, "Chassi", Vector3(1.75, 0.32, 4.05), Vector3(0, 0.42, 0), Color(0.12, 0.12, 0.13), 0.6)
	_malha(self, "Capo", Vector3(1.7, 0.2, 1.15), Vector3(0, 0.62, -1.35), cor, 0.4, 0.35)
	_malha(self, "PortaMalas", Vector3(1.7, 0.22, 0.75), Vector3(0, 0.64, 1.6), cor, 0.4, 0.35)
	_malha(self, "Cabine", Vector3(1.6, 0.36, 1.9), Vector3(0, 0.83, 0.15), cor, 0.4, 0.35)
	_malha(self, "Teto", Vector3(1.5, 0.07, 1.7), Vector3(0, 1.04, 0.18), cor, 0.4, 0.35)
	# Para-choques.
	_malha(self, "ParaChoqueFrente", Vector3(1.82, 0.2, 0.18), Vector3(0, 0.42, -2.08), Color(0.2, 0.2, 0.22), 0.5)
	_malha(self, "ParaChoqueTras", Vector3(1.82, 0.2, 0.18), Vector3(0, 0.42, 2.08), Color(0.2, 0.2, 0.22), 0.5)
	# Vidros.
	_malha(self, "VidroFrente", Vector3(1.42, 0.34, 0.04), Vector3(0, 0.88, -0.74), Color(0.6, 0.75, 0.85, 0.45), 0.0, 0.05)
	_malha(self, "VidroTras", Vector3(1.42, 0.3, 0.04), Vector3(0, 0.88, 1.02), Color(0.6, 0.75, 0.85, 0.45), 0.0, 0.05)
	_malha(self, "VidroLateralL", Vector3(0.04, 0.28, 1.55), Vector3(0.82, 0.9, 0.2), Color(0.6, 0.75, 0.85, 0.45), 0.0, 0.05)
	_malha(self, "VidroLateralR", Vector3(0.04, 0.28, 1.55), Vector3(-0.82, 0.9, 0.2), Color(0.6, 0.75, 0.85, 0.45), 0.0, 0.05)
	# Retrovisores.
	for lado in [-1.0, 1.0]:
		_malha(self, "Retrovisor%d" % int(lado), Vector3(0.16, 0.1, 0.08), Vector3(lado * 0.94, 0.86, -0.6), Color(0.15, 0.15, 0.16), 0.3)


func _construir_rodas() -> void:
	var posicoes := [
		Vector3(-0.85, 0.42, -1.35), Vector3(0.85, 0.42, -1.35),
		Vector3(-0.85, 0.42, 1.35), Vector3(0.85, 0.42, 1.35),
	]
	for i in posicoes.size():
		var roda := VehicleWheel3D.new()
		roda.name = "Roda%d" % i
		roda.position = posicoes[i]
		roda.wheel_radius = 0.36
		roda.wheel_rest_length = 0.18
		roda.suspension_travel = 0.18
		roda.suspension_stiffness = 42.0
		roda.suspension_max_force = 24000.0
		roda.damping_compression = 2.6
		roda.damping_relaxation = 3.2
		roda.wheel_friction_slip = 3.0
		roda.wheel_roll_influence = 0.1
		roda.use_as_steering = i < 2
		roda.use_as_traction = i >= 2
		add_child(roda)
		_rodas.append(roda)
		# Visual: pneu + aro (segue a roda via TopLevel? - visual preso ao corpo,
		# a roda física é a referência de suspensão).
		_cilindro(roda, "Pneu", 0.36, 0.24, Vector3.ZERO, Color(0.06, 0.06, 0.07), Vector3(0, 0, PI / 2), 0.0)
		_cilindro(roda, "Aro", 0.2, 0.25, Vector3.ZERO, Color(0.6, 0.6, 0.62), Vector3(0, 0, PI / 2), 0.8)


func _construir_portas() -> void:
	for lado in [-1.0, 1.0]:
		var pivo := Node3D.new()
		pivo.name = "Porta%d" % int(lado)
		pivo.position = Vector3(lado * 0.86, 0.66, 0)
		add_child(pivo)
		var porta := _malha(pivo, "Painel", Vector3(0.06, 0.46, 1.5), Vector3(0, 0, 0.55 * -1.0), Color(0.5, 0.09, 0.09), 0.4, 0.35)
		porta.position.z = 0.55
		_malha(pivo, "Macaneta", Vector3(0.04, 0.05, 0.14), Vector3(-lado * 0.05, 0.08, 1.05), Color(0.7, 0.7, 0.72), 0.8)
		pivo.set_meta("lado", lado)
		pivo.set_meta("fechada", 0.0)
		_portas.append(pivo)


func _construir_interior() -> void:
	_malha(self, "Painel", Vector3(1.5, 0.18, 0.3), Vector3(0, 0.78, -0.62), Color(0.12, 0.12, 0.13), 0.2, 0.8)
	_malha(self, "Tunel", Vector3(0.3, 0.2, 1.4), Vector3(0, 0.6, 0.2), Color(0.15, 0.15, 0.16), 0.2, 0.8)
	for lado in [-1.0, 1.0]:
		_malha(self, "Banco%d" % int(lado), Vector3(0.55, 0.16, 0.5), Vector3(lado * 0.4, 0.62, 0.15), Color(0.18, 0.16, 0.15), 0.0, 0.9)
		_malha(self, "Encosto%d" % int(lado), Vector3(0.55, 0.5, 0.12), Vector3(lado * 0.4, 0.9, 0.42), Color(0.18, 0.16, 0.15), 0.0, 0.9)
	_volante = Node3D.new()
	_volante.name = "Volante"
	_volante.position = Vector3(-0.4, 0.82, -0.45)
	_volante.rotation.x = deg_to_rad(-25)
	add_child(_volante)
	_cilindro(_volante, "Aro", 0.18, 0.04, Vector3.ZERO, Color(0.1, 0.1, 0.11), Vector3(PI / 2, 0, 0), 0.2)
	_malha(_volante, "Raio", Vector3(0.3, 0.03, 0.03), Vector3.ZERO, Color(0.15, 0.15, 0.17), 0.3)
	_assento = Node3D.new()
	_assento.name = "AssentoMotorista"
	_assento.position = Vector3(-0.4, 0.58, 0.1)
	add_child(_assento)


func _construir_luzes() -> void:
	for lado in [-1.0, 1.0]:
		var farol := SpotLight3D.new()
		farol.name = "Farol%d" % int(lado)
		farol.position = Vector3(lado * 0.55, 0.55, -2.02)
		farol.rotation_degrees = Vector3(-4, 8 * -lado, 0)
		farol.light_color = Color(1.0, 0.95, 0.8)
		farol.light_energy = 3.0
		farol.spot_range = 22.0
		farol.spot_angle = 32.0
		farol.shadow_enabled = false
		farol.visible = false
		add_child(farol)
		_farois.append(farol)
		var lente := _malha(self, "LenteFarol%d" % int(lado), Vector3(0.28, 0.12, 0.03), Vector3(lado * 0.55, 0.55, -2.06), Color(1, 0.95, 0.8), 0.0, 0.2)
		lente.material_override = RoomBuilder.material_emissivo(Color(1, 0.95, 0.8), 0.0)
		_farois.append(lente)
		var lanterna := _malha(self, "Lanterna%d" % int(lado), Vector3(0.3, 0.12, 0.03), Vector3(lado * 0.55, 0.55, 2.06), Color(0.8, 0.1, 0.1), 0.0, 0.3)
		lanterna.material_override = RoomBuilder.material_emissivo(Color(0.9, 0.1, 0.08), 0.0)
		_lanternas.append(lanterna)
	# Setas (dianteiras e traseiras).
	for lado in [-1.0, 1.0]:
		for z in [-2.07, 2.07]:
			var seta := _malha(self, "Seta", Vector3(0.14, 0.08, 0.03), Vector3(lado * 0.8, 0.5, z), Color(1.0, 0.55, 0.05), 0.0, 0.3)
			seta.material_override = RoomBuilder.material_emissivo(Color(1.0, 0.55, 0.05), 0.0)
			seta.set_meta("lado", lado)
			_setas.append(seta)


func _construir_cameras() -> void:
	_cam_interna = Camera3D.new()
	_cam_interna.name = "CameraInterna"
	_cam_interna.position = Vector3(-0.4, 1.02, -0.12)
	_cam_interna.fov = 75
	add_child(_cam_interna)
	_cam_externa = Camera3D.new()
	_cam_externa.name = "CameraExterna"
	_cam_externa.position = Vector3(0, 2.6, 6.2)
	_cam_externa.fov = 65
	add_child(_cam_externa)
	_cam_externa.look_at(Vector3(0, 0.6, 0))


# ============================================================== CONTROLE

func _registrar_buzina() -> void:
	if not InputMap.has_action("buzina"):
		InputMap.add_action("buzina")
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_H
		InputMap.action_add_event("buzina", tecla)


## API de teste: dirige sem input (acelerador -1..1, freio 0..1, direção -1..1).
func definir_controle_teste(acelerador: float, freio: float, direcao: float) -> void:
	modo_teste = true
	_teste_acelerador = clampf(acelerador, -1.0, 1.0)
	_teste_freio = clampf(freio, 0.0, 1.0)
	_teste_direcao = clampf(direcao, -1.0, 1.0)


func liberar_controle_teste() -> void:
	modo_teste = false
	_teste_acelerador = 0.0
	_teste_freio = 0.0
	_teste_direcao = 0.0


func _physics_process(delta: float) -> void:
	tempo += delta
	var acelerador := 0.0
	var freio := 0.0
	var direcao := 0.0
	if modo_teste:
		acelerador = _teste_acelerador
		freio = _teste_freio
		direcao = _teste_direcao
	elif entrada != null and entrada.ocupado():
		acelerador = Input.get_axis("move_back", "move_forward")
		direcao = -Input.get_axis("move_left", "move_right")
		if Input.is_action_pressed("jump"):
			freio = 1.0
		if Input.is_action_just_pressed("buzina"):
			buzinar()
	engine_force = -acelerador * FORCA_MOTOR
	brake = freio * FORCA_FREIO if freio > 0.05 else 2.0
	steering = move_toward(steering, direcao * ANGULO_DIRECAO, delta * VELOCIDADE_DIRECAO)
	_atualizar_setas(delta)


func _atualizar_setas(delta: float) -> void:
	_tempo_seta += delta
	if _tempo_seta < 0.45:
		return
	_tempo_seta = 0.0
	for seta in _setas:
		var lado := float(seta.get_meta("lado", 1.0))
		var ativa: bool = (seta_esquerda and lado < 0.0) or (seta_direita and lado > 0.0)
		if ativa:
			seta.visible = not seta.visible
			if seta.visible:
				_piscadas_seta += 1
		else:
			seta.visible = true


# ============================================================== AÇÕES

func interagir(jogador: Node3D = null) -> bool:
	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player") as Node3D
	if entrada == null:
		return false
	return entrada.alternar(jogador)


func descricao_interacao() -> String:
	return "[E] Entrar · Carro"


func alternar_camera() -> int:
	return entrada.alternar_camera() if entrada != null else -1


func obter_assento() -> Node3D:
	return _assento


func alternar_portas() -> void:
	portas_abertas = not portas_abertas
	for pivo in _portas:
		var lado := float(pivo.get_meta("lado", 1.0))
		var alvo := deg_to_rad(70.0) * lado if portas_abertas else 0.0
		var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(pivo, "rotation:y", alvo, 0.5)
	AudioManager.tocar("porta", -8.0)


func alternar_farois() -> void:
	definir_farois(not farois_ligados)


## Liga/desliga os faróis e lanternas (também usado pelo ciclo dia/noite).
func definir_farois(ligado: bool) -> void:
	if farois_ligados == ligado:
		return
	farois_ligados = ligado
	for no in _farois:
		if no is Light3D:
			(no as Light3D).visible = farois_ligados
		elif no is MeshInstance3D:
			((no as MeshInstance3D).material_override as StandardMaterial3D).emission_enabled = farois_ligados
	for lanterna in _lanternas:
		((lanterna as MeshInstance3D).material_override as StandardMaterial3D).emission_enabled = farois_ligados


func alternar_seta_esquerda() -> void:
	seta_esquerda = not seta_esquerda
	if seta_esquerda:
		seta_direita = false


func alternar_seta_direita() -> void:
	seta_direita = not seta_direita
	if seta_direita:
		seta_esquerda = false


func buzinar() -> void:
	ultima_buzina = tempo
	_buzina_ligada = true
	AudioManager.tocar("buzina", -6.0)


## Ângulo da porta esquerda (graus) - consulta de teste.
func angulo_porta(indice := 0) -> float:
	if indice < 0 or indice >= _portas.size():
		return 0.0
	return rad_to_deg((_portas[indice] as Node3D).rotation.y)

