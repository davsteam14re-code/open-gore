extends Node3D
## Teste automatizado (headless) da ETAPA 6 - VEÍCULOS.
## Carro (modelo, estabilidade, andar/frear/virar/ré, entrar/sair, portas,
## faróis, setas, buzina), avião (decolagem com sustentação) e helicóptero
## (rotores animados, pairar, inclinar e pousar).
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_veiculos.tscn --fixed-fps 60

const CENA_JOGADOR := preload("res://scenes/player/player.tscn")

var _falhas := 0
var _jogador: Player
var _carro: Carro
var _aviao: Aviao
var _helicoptero: Helicoptero


func _ready() -> void:
	print("[TESTE] início da ETAPA 6 - VEÍCULOS")
	_montar_mundo()
	await _jogador_pronto()
	await _teste_carro_construcao()
	await _teste_carro_estabilidade()
	await _teste_entrar_sair()
	await _teste_carro_direcao()
	await _teste_carro_acessorios()
	await _teste_aviao()
	await _teste_helicoptero()
	print("[TESTE] FIM - falhas: %d" % _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("[TESTE] OK    - " + descricao)
	else:
		_falhas += 1
		printerr("[TESTE] FALHOU - " + descricao)


func _esperar_frames(quantidade: int) -> void:
	for i in quantidade:
		await get_tree().physics_frame


func _montar_mundo() -> void:
	RoomBuilder.caixa_estatica(self, "Chao", Vector3(200, 0.5, 200), Vector3(0, -0.25, 0), Color(0.4, 0.4, 0.42))


func _jogador_pronto() -> void:
	_jogador = CENA_JOGADOR.instantiate()
	_jogador.position = Vector3(0, 0.3, 3)
	add_child(_jogador)
	await get_tree().process_frame
	await get_tree().process_frame


func _contar_filhos(no: Node, prefixo: String) -> int:
	var total := 0
	for filho in no.get_children():
		if String(filho.name).begins_with(prefixo):
			total += 1
	return total


# ================================================================ 1. CARRO

func _teste_carro_construcao() -> void:
	print("[TESTE] --- Carro: modelo e física ---")
	_carro = Carro.new()
	_carro.position = Vector3(0, 0.8, 0)
	add_child(_carro)
	await get_tree().process_frame
	_verificar(_carro is VehicleBody3D, "carro é um VehicleBody3D")
	_verificar(_carro._rodas.size() == 4, "4 rodas com suspensão (%d)" % _carro._rodas.size())
	var com_tracao := 0
	var com_direcao := 0
	for roda in _carro._rodas:
		if roda.use_as_traction:
			com_tracao += 1
		if roda.use_as_steering:
			com_direcao += 1
	_verificar(com_tracao == 2 and com_direcao == 2, "tração traseira (2) e direção dianteira (2)")
	_verificar(is_equal_approx(_carro.mass, 1200.0), "massa de 1200 kg")
	_verificar(_carro.center_of_mass.y < -0.1, "centro de massa baixo (y=%.2f)" % _carro.center_of_mass.y)
	_verificar(_carro._portas.size() == 2, "2 portas funcionais")
	_verificar(_carro._farois.size() >= 4, "faróis construídos (%d nós)" % _carro._farois.size())
	_verificar(_carro._setas.size() == 4, "4 setas (dianteiras e traseiras)")
	_verificar(_carro._cam_interna != null and _carro._cam_externa != null, "câmeras interna e externa")
	_verificar(_carro._assento != null and _carro._volante != null, "interior com assento e volante")
	_verificar(_contar_filhos(_carro, "Banco") == 2, "2 bancos no interior")


func _teste_carro_estabilidade() -> void:
	print("[TESTE] --- Carro: estabilidade ---")
	# Espera assentar e mede uma janela (a queda inicial não conta como tremor).
	await _esperar_frames(90)
	var menor_y := 999.0
	var maior_vel := 0.0
	for i in 60:
		await get_tree().physics_frame
		menor_y = minf(menor_y, _carro.global_position.y)
		maior_vel = maxf(maior_vel, linear_velocity_do(_carro))
	var y := _carro.global_position.y
	print("[TESTE]     y=%.2f (mín %.2f) | velocidade máx=%.2f m/s" % [y, menor_y, maior_vel])
	_verificar(menor_y + 0.225 > -0.02, "chassi nunca atravessou o chão (mín y=%.2f)" % menor_y)
	_verificar(y > -0.1 and y < 0.8, "carro assentado sobre as rodas (y=%.2f)" % y)
	_verificar(maior_vel < 0.5, "sem tremor (vel máx %.2f m/s)" % maior_vel)


func linear_velocity_do(corpo: RigidBody3D) -> float:
	return corpo.linear_velocity.length()


# ================================================================ 2. ENTRAR/SAIR

func _teste_entrar_sair() -> void:
	print("[TESTE] --- Entrar/sair do carro ---")
	_jogador.global_position = Vector3(0, 0.3, 3)
	await _esperar_frames(3)
	_jogador.mirar_em(_carro.global_position + Vector3(0, 0.8, 0))
	_jogador.interagir_teste()
	await _esperar_frames(3)
	_verificar(_carro.entrada.ocupado(), "jogador entrou no carro")
	_verificar(_jogador.veiculo == _carro, "jogador vinculado ao carro")
	_verificar(_carro._cam_interna.current and not _jogador._camera.current, "câmera interna ativa e a do jogador desligada")
	_verificar(_jogador._colisao.disabled, "colisão do jogador desativada no assento")
	var indice := _carro.alternar_camera()
	await _esperar_frames(2)
	_verificar(indice == 1 and _carro._cam_externa.current and not _carro._cam_interna.current, "alternou para a câmera externa")
	_carro.alternar_camera()
	await _esperar_frames(2)
	_verificar(_carro._cam_interna.current, "alternou de volta para a interna")

	var resultado := _carro.interagir(_jogador)
	await _esperar_frames(3)
	print("[TESTE]     saiu para %s (distância do carro %.2f m)" % [str(_jogador.global_position), _jogador.global_position.distance_to(_carro.global_position)])
	_verificar(resultado and not _carro.entrada.ocupado(), "jogador saiu do carro")
	_verificar(_jogador.veiculo == null, "jogador desvinculado")
	_verificar(_jogador._camera.current and not _carro._cam_interna.current, "câmera do jogador restaurada")
	_verificar(not _jogador._colisao.disabled, "colisão do jogador reativada")
	_verificar(_jogador.global_position.distance_to(_carro.global_position) > 1.0, "saiu em posição segura (fora do carro)")
	_verificar(_jogador.global_position.y >= 0.0, "saiu acima do chão (y=%.2f)" % _jogador.global_position.y)


# ================================================================ 3. DIRIGIR

func _teste_carro_direcao() -> void:
	print("[TESTE] --- Carro: andar, frear, virar e ré ---")
	# Deixa o carro parar e alinhar.
	_carro.definir_controle_teste(0, 1, 0)
	await _esperar_frames(30)
	_carro.liberar_controle_teste()
	await _esperar_frames(10)
	_carro.global_position = Vector3(0, 0.8, 0)
	_carro.linear_velocity = Vector3.ZERO
	_carro.angular_velocity = Vector3.ZERO
	_carro.rotation = Vector3.ZERO
	await _esperar_frames(20)

	var inicio := _carro.global_position
	var menor_y := 999.0
	_carro.definir_controle_teste(1.0, 0.0, 0.0)
	for i in 150:
		await get_tree().physics_frame
		menor_y = minf(menor_y, _carro.global_position.y)
	var distancia := _carro.global_position.distance_to(inicio)
	var velocidade_1 := _carro.linear_velocity.length()
	print("[TESTE]     andou %.2f m em 150 frames (vel %.2f m/s, y mín %.2f, delta %s)" % [
		distancia, velocidade_1, menor_y, str(_carro.global_position - inicio).substr(0, 30)])
	_verificar(distancia > 4.0, "carro andou com aceleração (%.2f m)" % distancia)
	_verificar(velocidade_1 > 3.0, "carro ganhou velocidade (%.2f m/s)" % velocidade_1)
	_verificar(menor_y + 0.225 > 0.0, "chassi não atravessou o chão andando (y mín %.2f)" % menor_y)

	# Frear.
	_carro.definir_controle_teste(0.0, 1.0, 0.0)
	await _esperar_frames(90)
	var velocidade_2 := _carro.linear_velocity.length()
	print("[TESTE]     freou: %.2f -> %.2f m/s" % [velocidade_1, velocidade_2])
	_verificar(velocidade_2 < velocidade_1 * 0.5, "carro freou (%.2f -> %.2f m/s)" % [velocidade_1, velocidade_2])

	# Virar.
	var yaw_antes := _carro.rotation.y
	_carro.definir_controle_teste(0.8, 0.0, 1.0)
	await _esperar_frames(80)
	var delta_yaw := absf(angle_difference(yaw_antes, _carro.rotation.y))
	print("[TESTE]     virou %.2f rad em 80 frames" % delta_yaw)
	_verificar(delta_yaw > 0.15, "carro virou com a direção (%.2f rad)" % delta_yaw)

	# Ré.
	_carro.definir_controle_teste(0.0, 1.0, 0.0)
	await _esperar_frames(90)
	var pos_antes := _carro.global_position
	var frente := -_carro.global_transform.basis.z
	_carro.definir_controle_teste(-1.0, 0.0, 0.0)
	await _esperar_frames(90)
	var desloc := _carro.global_position - pos_antes
	print("[TESTE]     ré: deslocou %s (frente %s)" % [str(desloc).substr(0, 30), str(frente).substr(0, 30)])
	_verificar(desloc.dot(frente) < -0.3, "carro deu ré (andou contra a frente %.2f m)" % desloc.dot(frente))
	_carro.liberar_controle_teste()


# ================================================================ 4. ACESSÓRIOS

func _teste_carro_acessorios() -> void:
	print("[TESTE] --- Carro: portas, faróis, setas e buzina ---")
	_carro.alternar_portas()
	await _esperar_frames(40)
	var angulo := _carro.angulo_porta(0)
	print("[TESTE]     ângulo da porta: %.1f°" % angulo)
	_verificar(absf(angulo) > 60.0, "porta abriu (%.0f°)" % angulo)
	_carro.alternar_portas()
	await _esperar_frames(40)
	_verificar(absf(_carro.angulo_porta(0)) < 3.0, "porta fechou")

	_carro.alternar_farois()
	await _esperar_frames(2)
	var luz_visivel := false
	for no in _carro._farois:
		if no is SpotLight3D and no.visible:
			luz_visivel = true
	_verificar(_carro.farois_ligados and luz_visivel, "faróis acendem")
	_carro.alternar_farois()
	await _esperar_frames(2)
	_verificar(not _carro.farois_ligados, "faróis apagam")

	_carro.alternar_seta_esquerda()
	_verificar(_carro.seta_esquerda and not _carro.seta_direita, "seta esquerda ligada")
	await _esperar_frames(70)
	_verificar(_carro._piscadas_seta > 0, "seta piscou (%d vezes)" % _carro._piscadas_seta)
	_carro.alternar_seta_esquerda()

	_carro.buzinar()
	_verificar(_carro.ultima_buzina >= 0.0 and AudioManager._streams.has("buzina"), "buzina tocou (som sintetizado)")


# ================================================================ 5. AVIÃO

func _teste_aviao() -> void:
	print("[TESTE] --- Avião ---")
	_aviao = Aviao.new()
	_aviao.position = Vector3(50, 0.6, 0)
	add_child(_aviao)
	await get_tree().process_frame
	_verificar(_aviao.entrada != null and _aviao.obter_assento() != null, "avião com entrada e assento")
	_aviao.ligar_motor()
	var y_inicial := _aviao.global_position.y
	var altura_max := y_inicial
	var vy_max := 0.0
	_aviao.definir_controle_teste(1.0, 0.0, 0.0, 0.0)
	for i in 420:
		await get_tree().physics_frame
		altura_max = maxf(altura_max, _aviao.global_position.y)
		vy_max = maxf(vy_max, _aviao.linear_velocity.y)
	print("[TESTE]     altitude máx=%.2f m (inicial %.2f) | vy máx=%.2f m/s | velocidade=%.1f m/s" % [
		altura_max, y_inicial, vy_max, _aviao.linear_velocity.length()])
	_verificar(altura_max > y_inicial + 1.0, "avião decolou (altura %.2f m)" % altura_max)
	_verificar(vy_max > 0.5, "velocidade vertical positiva no voo (%.2f m/s)" % vy_max)
	_verificar(_aviao.global_position.y > 0.5, "avião está no ar (y=%.2f)" % _aviao.global_position.y)
	# Arfagem por controle.
	var rot_x_antes := _aviao.rotation.x
	_aviao.definir_controle_teste(0.3, 1.0, 0.0, 0.0)
	await _esperar_frames(30)
	_verificar(absf(angle_difference(rot_x_antes, _aviao.rotation.x)) > 0.05,
		"controle de arfagem muda a atitude (%.2f rad)" % absf(angle_difference(rot_x_antes, _aviao.rotation.x)))
	_aviao.liberar_controle_teste()


# ================================================================ 6. HELICÓPTERO

func _teste_helicoptero() -> void:
	print("[TESTE] --- Helicóptero ---")
	_helicoptero = Helicoptero.new()
	_helicoptero.position = Vector3(80, 5, 0)
	add_child(_helicoptero)
	await get_tree().process_frame
	_helicoptero.ligar_motor()
	var rotor_antes := _helicoptero.angulo_rotor()
	_helicoptero.definir_controle_teste(0, 0, 0, 0.6)
	var y_pico := _helicoptero.global_position.y
	var y_vale := _helicoptero.global_position.y
	var vy_max := 0.0
	for i in 150:
		await get_tree().physics_frame
		y_pico = maxf(y_pico, _helicoptero.global_position.y)
		y_vale = minf(y_vale, _helicoptero.global_position.y)
		vy_max = maxf(vy_max, absf(_helicoptero.linear_velocity.y))
	var rotor_depois := _helicoptero.angulo_rotor()
	print("[TESTE]     pairando: y=%.2f (faixa %.2f..%.2f) | |vy| máx=%.2f | rotor %.1f -> %.1f rad" % [
		_helicoptero.global_position.y, y_vale, y_pico, vy_max, rotor_antes, rotor_depois])
	_verificar(absf(_helicoptero.global_position.y - 5.0) < 0.8, "helicóptero paira (y=%.2f)" % _helicoptero.global_position.y)
	_verificar(absf(_helicoptero.linear_velocity.y) < 0.6, "velocidade vertical ~0 (%.2f m/s)" % _helicoptero.linear_velocity.y)
	_verificar(y_pico - y_vale < 1.5, "altitude estável (variação %.2f m)" % (y_pico - y_vale))
	_verificar(rotor_depois > rotor_antes + 10.0, "rotor animado (%.1f rad em 150 frames)" % (rotor_depois - rotor_antes))

	# Inclinação com comando de arfagem.
	var pitch_antes := _helicoptero.rotation.x
	_helicoptero.definir_controle_teste(1.0, 0, 0, 0.6)
	await _esperar_frames(45)
	var delta_pitch := absf(angle_difference(pitch_antes, _helicoptero.rotation.x))
	print("[TESTE]     inclinação: %.2f rad" % delta_pitch)
	_verificar(delta_pitch > 0.08, "inclina com o comando (%.2f rad)" % delta_pitch)

	# Pouso.
	_helicoptero.definir_controle_teste(0, 0, 0, 0.35)
	await _esperar_frames(220)
	var y_final := _helicoptero.global_position.y
	print("[TESTE]     pouso: y=%.2f | vy=%.2f" % [y_final, _helicoptero.linear_velocity.y])
	_verificar(y_final > 0.1 and y_final < 2.0, "pousou sobre o chão (y=%.2f)" % y_final)
	_verificar(absf(_helicoptero.linear_velocity.y) < 1.0, "pouso estável (vy=%.2f)" % _helicoptero.linear_velocity.y)
	_helicoptero.liberar_controle_teste()
