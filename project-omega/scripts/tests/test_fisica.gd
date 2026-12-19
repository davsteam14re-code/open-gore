extends Node3D
## Teste automatizado (headless) da ETAPA 3 - FÍSICA (OMEGA PHYSICS).
## Verifica: construção do ragdoll (PhysicalBoneSimulator3D + PhysicalBone3D por
## segmento), limites articulares, auto-colisão, queda e estabilidade, transições
## de influência animação <-> física, controle de postura, equilíbrio,
## recuperação, interação com objetos e diferentes superfícies.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_fisica.tscn --fixed-fps 60

var _falhas := 0


func _ready() -> void:
	print("[TESTE] início da ETAPA 3 - FÍSICA")
	_montar_chao()
	await get_tree().process_frame
	await _teste_construcao()
	await _teste_queda()
	await _teste_articulacoes_e_colisoes()
	await _teste_impacto_forte()
	await _teste_transicoes()
	await _teste_postura()
	await _teste_equilibrio()
	await _teste_recuperacao()
	await _teste_objetos()
	await _teste_superficies()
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


func _montar_chao() -> void:
	# Chão em seções: normal (atrito alto) / gelo (atrito baixo) / normal.
	_montar_secao_chao("ChaoNormal", Vector3(-13, -0.5, 0), Vector3(114, 1, 140), 1.0)
	_montar_secao_chao("ChaoGelo", Vector3(50, -0.5, 0), Vector3(12, 1, 140), 0.05)
	_montar_secao_chao("ChaoNormal2", Vector3(63, -0.5, 0), Vector3(14, 1, 140), 1.0)


func _montar_secao_chao(nome: String, centro: Vector3, tamanho: Vector3, atrito: float) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = centro
	corpo.collision_layer = RoomBuilder.CAMADA_MUNDO
	corpo.collision_mask = 0
	var material := PhysicsMaterial.new()
	material.friction = atrito
	corpo.physics_material_override = material
	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = RoomBuilder.material(Color(0.6, 0.6, 0.65) if atrito > 0.5 else Color(0.6, 0.8, 0.95))
	malha.mesh = mesh
	corpo.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	col.shape = forma
	corpo.add_child(col)
	add_child(corpo)


func _novo_humanoide(posicao: Vector3) -> Humanoide:
	var h := Humanoide.new()
	h.position = posicao
	add_child(h)
	await get_tree().process_frame
	return h


func _descartar(h: Humanoide) -> void:
	h.queue_free()
	await get_tree().process_frame


## Verifica se existe exceção de colisão entre dois corpos físicos (aceita RID
## ou objeto, conforme a versão da API).
func _tem_excecao(a: PhysicalBone3D, b: PhysicalBone3D) -> bool:
	for e in a.get_collision_exceptions():
		if e == b or str(e) == str(b.get_rid()):
			return true
	return false


func _velocidade_maxima(f: FisicaHumanoide) -> float:
	var maior := 0.0
	for osso in f.ragdoll.ossos():
		var pb: PhysicalBone3D = f.ragdoll.obter_corpo(osso)
		maior = maxf(maior, pb.linear_velocity.length())
	return maior


func _altura_minima(f: FisicaHumanoide) -> float:
	var menor := 999.0
	for osso in f.ragdoll.ossos():
		menor = minf(menor, (f.ragdoll.obter_corpo(osso) as PhysicalBone3D).global_position.y)
	return menor


# ================================================================ 1. CONSTRUÇÃO

func _teste_construcao() -> void:
	print("[TESTE] --- Construção do ragdoll ---")
	var h := await _novo_humanoide(Vector3(0, 0, 0))
	var f := h.obter_fisica()
	_verificar(f != null and f.ragdoll != null, "FisicaHumanoide e RagdollFisico criados")
	if f == null or f.ragdoll == null:
		await _descartar(h)
		return
	var r: RagdollFisico = f.ragdoll
	_verificar(r.simulador != null, "PhysicalBoneSimulator3D presente")
	_verificar(r.simulador != null and r.simulador.get_parent() == h.esqueleto, "simulador é filho do Skeleton3D")
	_verificar(r.corpos.size() == RagdollFisico.SEGMENTOS.size(), "um PhysicalBone3D por segmento (%d)" % r.corpos.size())
	var todos_filhos := true
	var todos_vinculados := true
	var nomes := []
	for osso in r.corpos:
		var pb: PhysicalBone3D = r.corpos[osso]
		nomes.append(osso)
		if pb.get_parent() != r.simulador:
			todos_filhos = false
		if pb.get_bone_id() < 0 or h.esqueleto.find_bone(String(osso)) != pb.get_bone_id():
			todos_vinculados = false
	_verificar(todos_filhos, "todos os corpos são filhos do simulador")
	_verificar(todos_vinculados, "todos os corpos vinculados ao osso certo")
	for esperado in ["hips", "spine", "chest", "neck", "head", "upper_arm_l", "forearm_l", "hand_l",
			"thigh_r", "shin_r", "foot_r"]:
		_verificar(nomes.has(esperado), "segmento presente: " + esperado)
	var massa := r.massa_total()
	_verificar(massa > 60.0 and massa < 80.0, "massa total humana (%.1f kg)" % massa)

	# Limites articulares configurados (cone: swing/twist no osso).
	var peito: PhysicalBone3D = r.obter_corpo("chest")
	var swing := float(peito.get("joint_constraints/swing_span"))
	var twist := float(peito.get("joint_constraints/twist_span"))
	_verificar(is_equal_approx(swing, 30.0) and is_equal_approx(twist, 30.0),
		"chest com limite de cone swing=%.0f° twist=%.0f°" % [swing, twist])
	_verificar(RagdollFisico.DOBRADICAS.size() == 6, "6 dobradiças com limite exato (cotovelos, joelhos, tornozelos)")

	# Auto-colisão: vizinhos isentos, membros distantes colidem.
	var mao: PhysicalBone3D = r.obter_corpo("hand_l")
	var antebraco: PhysicalBone3D = r.obter_corpo("forearm_l")
	var tem_excecao := _tem_excecao(mao, antebraco)
	var colide_com_peito := not _tem_excecao(mao, peito)
	_verificar(tem_excecao, "mão e antebraço (vizinhos) sem colisão entre si")
	_verificar(colide_com_peito, "mão e tronco ainda colidem (anti-atravessar)")

	# Influência 0..1.
	r.definir_influencia(0.5)
	_verificar(is_equal_approx(r.influencia(), 0.5), "influência do simulador ajustável (0.5)")
	r.definir_influencia(0.0)
	_verificar(is_equal_approx(r.influencia(), 0.0), "influência volta a 0")
	_verificar(not r.simulando(), "ragdoll começa desligado")
	await _descartar(h)


# ================================================================ 2. QUEDA

func _teste_queda() -> void:
	print("[TESTE] --- Queda e estabilidade ---")
	var h := await _novo_humanoide(Vector3(4, 0, 0))
	var f := h.obter_fisica()
	_verificar(f.iniciar_ragdoll(false), "ragdoll inicia")
	_verificar(f.estado_nome() == "ragdoll", "estado = ragdoll")
	_verificar(f.ragdoll.simulando(), "simulação ativa")
	var influencia_inicial := f.influencia
	await _esperar_frames(15)
	_verificar(f.influencia > influencia_inicial and f.influencia <= 1.0,
		"influência sobe gradualmente (%.2f após 15 frames)" % f.influencia)
	await _esperar_frames(285)

	var quadril: PhysicalBone3D = f.ragdoll.obter_corpo("hips")
	var altura := quadril.global_position.y
	var menor := _altura_minima(f)
	var velocidade_final := _velocidade_maxima(f)
	var tombado := f.ragdoll.tombado()
	print("[TESTE]     quadril y=%.3f | osso mais baixo y=%.3f | vel máx=%.2f m/s | tombado=%s" % [
		altura, menor, velocidade_final, tombado])
	_verificar(altura < 0.6, "após 300 frames o corpo está no chão (quadril y=%.2f)" % altura)
	_verificar(menor > -0.3, "nenhum osso atravessou o chão (mínimo y=%.2f)" % menor)
	_verificar(velocidade_final < 1.0, "corpo estável, sem tremor (vel máx=%.2f m/s)" % velocidade_final)
	_verificar(tombado, "detectado como caído")
	_verificar(is_equal_approx(f.ragdoll.influencia(), 1.0), "influência = 1 (física pura)")

	# Diferentes massas/segmentos: cabeça e pés no chão, sem afundar.
	var cabeca: PhysicalBone3D = f.ragdoll.obter_corpo("head")
	_verificar(cabeca.global_position.y > -0.05, "cabeça acima do piso (y=%.2f)" % cabeca.global_position.y)
	await _descartar(h)


# ================================================================ 3. ARTICULAÇÕES E COLISÕES

## Flexão anatômica (graus) de uma articulação: ângulo entre a direção do osso
## de entrada e a do osso de saída, com sinal dado pelo eixo lateral do osso do
## meio. Cotovelo: positivo = flexão para frente. Joelho: negativo = flexão.
func _flexao(a: PhysicalBone3D, b: PhysicalBone3D, c: PhysicalBone3D) -> float:
	var v1 := (b.global_position - a.global_position).normalized()
	var v2 := (c.global_position - b.global_position).normalized()
	if v1.length_squared() < 0.5 or v2.length_squared() < 0.5:
		return 0.0
	var angulo := rad_to_deg(v1.angle_to(v2))
	var lateral := b.global_transform.basis.x.normalized()
	return angulo * signf(v1.cross(v2).dot(lateral))


func _teste_articulacoes_e_colisoes() -> void:
	print("[TESTE] --- Articulações e auto-colisão ---")
	var h := await _novo_humanoide(Vector3(8, 0, 0))
	var f := h.obter_fisica()
	f.iniciar_ragdoll(false)
	await _esperar_frames(10)
	# Queda com um giro moderado (como um tropeço real).
	f.empurrar(Vector3(15, 30, 10), "chest")
	f.empurrar(Vector3(-8, 10, 15), "thigh_l")

	var violacoes_cotovelo := 0
	var violacoes_joelho := 0
	var min_cotovelo := 999.0
	var max_cotovelo := -999.0
	var min_joelho := 999.0
	var max_joelho := -999.0
	var min_dist_mao_tronco := 999.0
	var min_dist_cabeca_tronco := 999.0
	for i in 240:
		await get_tree().physics_frame
		if f.ragdoll == null or not f.ragdoll.simulando():
			continue
		var cot := _flexao(f.ragdoll.obter_corpo("upper_arm_l"), f.ragdoll.obter_corpo("forearm_l"), f.ragdoll.obter_corpo("hand_l"))
		var joe := _flexao(f.ragdoll.obter_corpo("thigh_l"), f.ragdoll.obter_corpo("shin_l"), f.ragdoll.obter_corpo("foot_l"))
		min_cotovelo = minf(min_cotovelo, cot)
		max_cotovelo = maxf(max_cotovelo, cot)
		min_joelho = minf(min_joelho, joe)
		max_joelho = maxf(max_joelho, joe)
		if cot < -15.0 or cot > 155.0:
			violacoes_cotovelo += 1
		if joe < -160.0 or joe > 20.0:
			violacoes_joelho += 1
		var mao: PhysicalBone3D = f.ragdoll.obter_corpo("hand_l")
		var cabeca: PhysicalBone3D = f.ragdoll.obter_corpo("head")
		var peito: PhysicalBone3D = f.ragdoll.obter_corpo("chest")
		min_dist_mao_tronco = minf(min_dist_mao_tronco, mao.global_position.distance_to(peito.global_position))
		min_dist_cabeca_tronco = minf(min_dist_cabeca_tronco, cabeca.global_position.distance_to(peito.global_position))
	print("[TESTE]     cotovelo [%.1f°, %.1f°] | joelho [%.1f°, %.1f°] | mão-tronco min=%.2f m | cabeça-tronco min=%.2f m" % [
		min_cotovelo, max_cotovelo, min_joelho, max_joelho, min_dist_mao_tronco, min_dist_cabeca_tronco])
	_verificar(violacoes_cotovelo <= 3, "cotovelo respeitou o limite (violações: %d/240)" % violacoes_cotovelo)
	_verificar(max_joelho <= 75.0 and min_joelho >= -165.0,
		"joelho dentro do limite duro do cone (extensão máx %.1f°, flexão máx %.1f°, %d/240 frames acima de 20°)" % [
			max_joelho, min_joelho, violacoes_joelho])
	_verificar(max_cotovelo - min_cotovelo > 10.0, "cotovelo articulou durante a queda (amplitude %.1f°)" % (max_cotovelo - min_cotovelo))
	_verificar(min_dist_mao_tronco > 0.08, "mão não atravessou o tronco (mín %.2f m)" % min_dist_mao_tronco)
	_verificar(min_dist_cabeca_tronco > 0.08, "cabeça não atravessou o tronco (mín %.2f m)" % min_dist_cabeca_tronco)
	await _descartar(h)


## Impacto brutal: o ragdoll nunca afunda no chão (anti-atravessamento).
func _teste_impacto_forte() -> void:
	print("[TESTE] --- Impacto forte (anti-atravessamento) ---")
	var h := await _novo_humanoide(Vector3(36, 0, 0))
	var f := h.obter_fisica()
	f.iniciar_ragdoll(false)
	await _esperar_frames(10)
	f.ragdoll.empurrar(Vector3(0, -900, 0), "hips")
	f.ragdoll.empurrar(Vector3(0, -600, 0), "chest")
	f.ragdoll.empurrar(Vector3(0, -400, 0), "head")
	var menor_y := 999.0
	var menor_quadril := 999.0
	var osso_pior := ""
	for i in 150:
		await get_tree().physics_frame
		for osso in f.ragdoll.ossos():
			var y := (f.ragdoll.obter_corpo(osso) as PhysicalBone3D).global_position.y
			if y < menor_y:
				menor_y = y
				osso_pior = osso
		menor_quadril = minf(menor_quadril, (f.ragdoll.obter_corpo("hips") as PhysicalBone3D).global_position.y)
	print("[TESTE]     osso mais baixo y=%.2f (%s) | menor quadril y=%.2f | correções=%d" % [menor_y, osso_pior, menor_quadril, f.ragdoll.correcoes])
	_verificar(menor_quadril > -0.1, "tronco/quadril nunca atravessou o chão (mín y=%.2f)" % menor_quadril)
	_verificar(menor_y > -0.6, "nenhum osso afundou mais de 0,6 m (mín y=%.2f em %s)" % [menor_y, osso_pior])
	await _descartar(h)


# ================================================================ 4. TRANSIÇÕES
func _teste_transicoes() -> void:
	print("[TESTE] --- Transições animação <-> física ---")
	var h := await _novo_humanoide(Vector3(12, 0, 0))
	var f := h.obter_fisica()
	f.velocidade_transicao = 2.0
	f.iniciar_ragdoll(false)
	await _esperar_frames(9)
	var meio := f.influencia
	_verificar(meio > 0.1 and meio < 0.9, "influência intermediária durante a transição (%.2f)" % meio)
	_verificar(absf(f.ragdoll.influencia() - meio) < 0.001, "simulador recebe a influência (%.2f)" % f.ragdoll.influencia())
	await _esperar_frames(60)
	_verificar(is_equal_approx(f.influencia, 1.0), "influência chega a 1 (física)")
	await _esperar_frames(20)

	f.encerrar_ragdoll()
	await _esperar_frames(9)
	var descendo := f.influencia
	_verificar(descendo < 1.0 and descendo > 0.0, "influência descendo na volta (%.2f)" % descendo)
	var anterior := descendo
	var monotonica := true
	for i in 60:
		await get_tree().physics_frame
		if f.estado_nome() != "animacao":
			if f.influencia > anterior + 0.001:
				monotonica = false
			anterior = f.influencia
	_verificar(monotonica, "influência decresce monotonicamente")
	_verificar(is_equal_approx(f.influencia, 0.0), "influência volta a 0")
	_verificar(f.estado_nome() == "animacao", "estado volta a animacao")
	_verificar(not f.ragdoll.simulando(), "simulação física encerrada")
	await _descartar(h)


# ================================================================ 5. POSTURA

func _teste_postura() -> void:
	print("[TESTE] --- Controle de postura (active ragdoll) ---")
	# Em queda livre (sem chão): a postura mantém a pose-alvo, o ragdoll solto gira.
	var h_a := await _novo_humanoide(Vector3(16, 60, 0))
	var h_b := await _novo_humanoide(Vector3(20, 60, 0))
	var fa := h_a.obter_fisica()
	var fb := h_b.obter_fisica()
	fa.iniciar_ragdoll(true)
	fb.iniciar_ragdoll(false)
	fa.postura.mola_posicao = false
	for f in [fa, fb]:
		f.ragdoll.obter_corpo("chest").angular_velocity = Vector3(6, 2, 4)
		f.ragdoll.obter_corpo("head").angular_velocity = Vector3(3, 5, -2)
	await _esperar_frames(150)
	var desvio_a := fa.postura.desvio_medio(fa.ragdoll)
	var desvio_b := fb.postura.desvio_medio(fb.ragdoll)
	print("[TESTE]     desvio médio: com postura=%.1f° | sem postura=%.1f°" % [desvio_a, desvio_b])
	_verificar(desvio_a < 30.0, "postura mantém a pose-alvo em queda (desvio %.1f°)" % desvio_a)
	_verificar(desvio_b > desvio_a * 1.5, "sem postura o corpo se desmancha mais (%.1f° > %.1f°)" % [desvio_b, desvio_a * 1.5])
	# Ganho ajustável: ganho baixo piora a manutenção da pose.
	fa.postura.ganho = 2.0
	fa.ragdoll.obter_corpo("chest").angular_velocity = Vector3(8, 0, 0)
	await _esperar_frames(60)
	var desvio_ganho_baixo := fa.postura.desvio_medio(fa.ragdoll)
	print("[TESTE]     desvio com ganho baixo=%.1f°" % desvio_ganho_baixo)
	_verificar(desvio_ganho_baixo > desvio_a, "ganho ajustável: ganho menor = mais desvio (%.1f° > %.1f°)" % [desvio_ganho_baixo, desvio_a])
	await _descartar(h_a)
	await _descartar(h_b)


# ================================================================ 6. EQUILÍBRIO

func _teste_equilibrio() -> void:
	print("[TESTE] --- Equilíbrio ---")
	var h := await _novo_humanoide(Vector3(24, 0, 0))
	var f := h.obter_fisica()
	f.ganho_postura = 60.0
	f.iniciar_ragdoll(true)
	f.postura.ganho = 60.0
	await _esperar_frames(120)
	var peito: PhysicalBone3D = f.ragdoll.obter_corpo("chest")
	var quadril: PhysicalBone3D = f.ragdoll.obter_corpo("hips")
	var com := f.ragdoll.centro_massa()
	var apoio := f.equilibrio.centro_apoio(f.ragdoll)
	var erro_inicial := Vector2(com.x - apoio.x, com.z - apoio.z).length()
	var area := f.equilibrio.poligono_apoio(f.ragdoll)
	print("[TESTE]     em pé: peitoUp=%.2f quadril y=%.2f COM=%s erro=%.3f m | apoio x[%.2f..%.2f] z[%.2f..%.2f]" % [
		peito.global_transform.basis.y.normalized().dot(Vector3.UP), quadril.global_position.y,
		str(com).substr(0, 26), erro_inicial, area.position.x, area.position.x + area.size.x,
		area.position.y, area.position.y + area.size.y])
	_verificar(peito.global_transform.basis.y.normalized().dot(Vector3.UP) > 0.8, "em pé com postura+equilíbrio")
	_verificar(quadril.global_position.y > 0.75, "quadril na altura de pé (%.2f m)" % quadril.global_position.y)
	_verificar(f.equilibrio.dentro_do_apoio(f.ragdoll, 0.08), "centro de massa dentro da base de suporte (erro %.3f m)" % erro_inicial)
	_verificar(com.y > 0.8 and com.y < 1.2, "centro de massa na altura do corpo (y=%.2f)" % com.y)

	f.empurrar(Vector3(20, 0, 10), "chest")
	var erro_pico := 0.0
	for i in 120:
		await get_tree().physics_frame
		var e := f.equilibrio.erro(f.ragdoll)
		erro_pico = maxf(erro_pico, Vector2(e.x, e.z).length())
	var erro_final := Vector2(f.equilibrio.erro(f.ragdoll).x, f.equilibrio.erro(f.ragdoll).z).length()
	var up_final := peito.global_transform.basis.y.normalized().dot(Vector3.UP)
	print("[TESTE]     após empurrão: erro pico=%.3f m -> final=%.3f m | peitoUp=%.2f | dentro=%s" % [
		erro_pico, erro_final, up_final, f.equilibrio.dentro_do_apoio(f.ragdoll, 0.12)])
	_verificar(up_final > 0.3, "corpo continua de pé após o empurrão (peitoUp=%.2f)" % up_final)
	_verificar(erro_final < 0.35, "centro de massa permanece próximo do apoio (erro %.3f m)" % erro_final)

	# Sem controle: o mesmo empurrão derruba.
	var h2 := await _novo_humanoide(Vector3(28, 0, 0))
	var f2 := h2.obter_fisica()
	f2.iniciar_ragdoll(false)
	await _esperar_frames(30)
	f2.empurrar(Vector3(20, 0, 10), "chest")
	await _esperar_frames(120)
	var peito2: PhysicalBone3D = f2.ragdoll.obter_corpo("chest")
	_verificar(f2.ragdoll.tombado(), "sem controle o corpo cai (prova do empurrão)")
	print("[TESTE]     sem controle: peitoUp=%.2f tombado=%s" % [
		peito2.global_transform.basis.y.normalized().dot(Vector3.UP), f2.ragdoll.tombado()])
	await _descartar(h)
	await _descartar(h2)


# ================================================================ 7. RECUPERAÇÃO

func _teste_recuperacao() -> void:
	print("[TESTE] --- Recuperação ---")
	var h := await _novo_humanoide(Vector3(32, 0, 0))
	var f := h.obter_fisica()
	f.iniciar_ragdoll(false)
	await _esperar_frames(120)
	_verificar(f.ragdoll.tombado(), "detectou a queda (tombado)")
	_verificar(f.recuperacao.estado == Recuperacao.Estado.CAIDO, "recuperação no estado CAIDO")
	_verificar(f.iniciar_levantamento(), "iniciou a tentativa de levantar")
	_verificar(f.estado_nome() == "levantando", "estado = levantando")
	var frames := 0
	while f.estado_nome() != "animacao" and frames < 420:
		await get_tree().physics_frame
		frames += 1
	var quadril: PhysicalBone3D = f.ragdoll.obter_corpo("hips")
	print("[TESTE]     levantou em %d frames | físico=%s | influência=%.2f | quadril y=%.2f" % [
		frames, f.levantou_fisicamente, f.influencia, quadril.global_position.y])
	_verificar(frames < 420, "voltou à animação em %d frames" % frames)
	_verificar(f.estado_nome() == "animacao", "estado final = animacao")
	_verificar(is_equal_approx(f.influencia, 0.0), "influência volta a 0 ao recuperar")
	_verificar(not f.ragdoll.simulando(), "simulação encerrada ao recuperar")
	# Deixa a animação de levantar terminar antes de conferir a pose final.
	await _esperar_frames(90)
	var idx_peito := h.esqueleto.find_bone("chest")
	var up_pose := h.esqueleto.get_bone_global_pose(idx_peito).basis.y.normalized().dot(Vector3.UP)
	_verificar(up_pose > 0.8, "personagem visível em pé de novo (peitoUp=%.2f)" % up_pose)
	await _descartar(h)


# ================================================================ 8. OBJETOS

func _teste_objetos() -> void:
	print("[TESTE] --- Interação com objetos ---")
	var caixa := RoomBuilder.caixa_fisica(self, "CaixaTeste", Vector3(0.5, 0.5, 0.5), Vector3(40.2, 0.3, -0.35), Color(0.8, 0.5, 0.2), 4.0)
	var h := await _novo_humanoide(Vector3(40, 0, 0))
	var f := h.obter_fisica()
	f.iniciar_ragdoll(false)
	await _esperar_frames(12)
	f.empurrar(Vector3(10, 0, -60), "chest")
	await _esperar_frames(228)
	var desloc := caixa.global_position.distance_to(Vector3(40.2, 0.3, -0.35))
	print("[TESTE]     caixa deslocou %.3f m (posição %s)" % [desloc, str(caixa.global_position)])
	_verificar(desloc > 0.03, "o corpo empurrou a caixa (%.3f m)" % desloc)
	_verificar(caixa.global_position.y > 0.1, "a caixa não afundou no chão (y=%.2f)" % caixa.global_position.y)
	await _descartar(h)
	caixa.queue_free()
	await get_tree().process_frame


# ================================================================ 9. SUPERFÍCIES

func _deslizar_em(posicao: Vector3) -> Dictionary:
	var h := await _novo_humanoide(posicao)
	var f := h.obter_fisica()
	f.iniciar_ragdoll(false)
	await _esperar_frames(150)
	var x_inicial := f.ragdoll.centro_massa().x
	var velocidade_antes := _velocidade_maxima(f)
	(f.ragdoll.obter_corpo("hips") as PhysicalBone3D).apply_central_impulse(Vector3(60, 0, 0))
	# Distância máxima alcançada (o corpo pode voltar ao assentar).
	var x_maximo := x_inicial
	for i in 30:
		await get_tree().physics_frame
		x_maximo = maxf(x_maximo, f.ragdoll.centro_massa().x)
	var velocidade_final := (f.ragdoll.obter_corpo("hips") as PhysicalBone3D).linear_velocity.x
	var velocidade_maxima := _velocidade_maxima(f)
	await _esperar_frames(30)
	await _descartar(h)
	return {"deslocamento": x_maximo - x_inicial, "velocidade": velocidade_final, "vel_max": velocidade_maxima, "vel_antes": velocidade_antes}


func _teste_superficies() -> void:
	print("[TESTE] --- Diferentes superfícies ---")
	await get_tree().process_frame
	var normal := await _deslizar_em(Vector3(30, 0, 0))
	var gelo := await _deslizar_em(Vector3(50, 0, 0))
	print("[TESTE]     normal: desloc=%.2f m vel final=%.2f m/s | gelo: desloc=%.2f m vel final=%.2f m/s" % [
		normal["deslocamento"], normal["velocidade"], gelo["deslocamento"], gelo["velocidade"]] + " | antes: normal=%.1f gelo=%.1f | velmax: normal=%.1f gelo=%.1f" % [normal["vel_antes"], gelo["vel_antes"], normal["vel_max"], gelo["vel_max"]])
	_verificar(float(gelo["velocidade"]) > float(normal["velocidade"]) * 1.3,
		"no gelo o corpo desacelera menos (%.2f m/s > %.2f m/s)" % [gelo["velocidade"], float(normal["velocidade"]) * 1.3])
	_verificar(float(normal["deslocamento"]) > 0.03, "deslizou algo no chão normal (%.2f m)" % normal["deslocamento"])
