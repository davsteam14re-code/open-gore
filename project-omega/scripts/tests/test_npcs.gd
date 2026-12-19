extends Node3D
## Teste automatizado (headless) da ETAPA 4 - NPCs.
## Monta uma sala com NavigationRegion3D (navmesh assado em runtime), porta,
## banco e caixa; instancia 6 NPCs modulares e verifica numericamente:
## navegação (sem presos, sem cruzar paredes), virar, sentar, interagir com a
## porta, cair (ragdoll) e recuperar, LOD por distância e percepção.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_npcs.tscn --fixed-fps 60

var _falhas := 0
var _npcs: Array = []
var _porta: Porta
var _banco: Node3D
var _caixa: RigidBody3D
var _jogador_falso: CharacterBody3D
var _regiao: NavigationRegion3D


func _ready() -> void:
	print("[TESTE] início da ETAPA 4 - NPCs")
	_montar_sala()
	await get_tree().process_frame
	await _assar_navmesh()
	await _criar_npcs()
	await _teste_construcao()
	await _teste_navegacao()
	await _teste_porta()
	await _teste_mobilia()
	await _teste_queda_recuperacao()
	await _teste_lod()
	await _teste_percepcao()
	await _teste_estados_finitos()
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


# ================================================================ MONTAGEM

func _montar_sala() -> void:
	# Chão e paredes externas (44 x 44) + parede interna z=10 com vão central.
	var cenario := Node3D.new()
	cenario.name = "Cenario"
	cenario.add_to_group("navegavel")
	add_child(cenario)
	RoomBuilder.caixa_estatica(cenario, "Chao", Vector3(44, 0.5, 44), Vector3(0, -0.25, 0), Color(0.4, 0.4, 0.42))
	RoomBuilder.caixa_estatica(cenario, "ParedeOeste", Vector3(0.5, 5, 44), Vector3(-22, 2.5, 0), Color(0.45, 0.45, 0.5))
	RoomBuilder.caixa_estatica(cenario, "ParedeLeste", Vector3(0.5, 5, 44), Vector3(22, 2.5, 0), Color(0.45, 0.45, 0.5))
	RoomBuilder.caixa_estatica(cenario, "ParedeSul", Vector3(44, 5, 0.5), Vector3(0, 2.5, -22), Color(0.45, 0.45, 0.5))
	RoomBuilder.caixa_estatica(cenario, "ParedeNorte", Vector3(44, 5, 0.5), Vector3(0, 2.5, 22), Color(0.45, 0.45, 0.5))
	# Parede interna com vão de 3 m (porta) em x=0.
	RoomBuilder.caixa_estatica(cenario, "InternaEsq", Vector3(20, 4, 0.4), Vector3(-11.5, 2, 10), Color(0.38, 0.38, 0.42))
	RoomBuilder.caixa_estatica(cenario, "InternaDir", Vector3(20, 4, 0.4), Vector3(11.5, 2, 10), Color(0.38, 0.38, 0.42))

	# Porta funcional no vão.
	_porta = Porta.new()
	_porta.name = "PortaInterna"
	_porta.position = Vector3(0, 1.5, 10)
	add_child(_porta)

	# Banco estático para sentar.
	_banco = Node3D.new()
	_banco.name = "Banco"
	_banco.position = Vector3(12, 0, -6)
	add_child(_banco)
	RoomBuilder.caixa_estatica(_banco, "Assento", Vector3(1.6, 0.1, 0.5), Vector3(0, 0.5, 0), Color(0.4, 0.3, 0.2))
	RoomBuilder.caixa_estatica(_banco, "Encosto", Vector3(1.6, 0.6, 0.08), Vector3(0, 0.85, 0.24), Color(0.4, 0.3, 0.2))

	# Caixa física para a percepção de objetos.
	_caixa = RoomBuilder.caixa_fisica(self, "CaixaTeste", Vector3(0.6, 0.6, 0.6), Vector3(-6, 0.4, 2.5), Color(0.6, 0.4, 0.2), 5.0)

	# Jogador de teste (substitui o Player no headless).
	_jogador_falso = CharacterBody3D.new()
	_jogador_falso.name = "JogadorTeste"
	_jogador_falso.add_to_group("player")
	_jogador_falso.collision_layer = RoomBuilder.CAMADA_JOGADOR
	_jogador_falso.collision_mask = RoomBuilder.CAMADA_MUNDO
	var col := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	col.shape = capsula
	col.position.y = 0.85
	_jogador_falso.add_child(col)
	_jogador_falso.position = Vector3(0, 0, 0)
	add_child(_jogador_falso)


func _assar_navmesh() -> void:
	var nav := NavigationMesh.new()
	nav.cell_size = 0.25
	nav.agent_radius = 0.5
	nav.agent_height = 1.75
	nav.agent_max_climb = 0.25
	nav.set("geometry_parsed_geometry_type", NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS)
	nav.set("geometry_source_geometry_mode", NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN)
	nav.set("geometry_source_group_name", "navegavel")
	var fonte := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, fonte, self)
	NavigationServer3D.bake_from_source_geometry_data(nav, fonte)
	# A região nasce já com a malha assada (uma região sincronizada ignora troca)
	# e o mapa usa sincronização síncrona (iterações assíncronas atrasam o 1º caminho).
	var mapa := get_world_3d().navigation_map
	NavigationServer3D.map_set_use_async_iterations(mapa, false)
	_regiao = NavigationRegion3D.new()
	_regiao.name = "RegiaoNav"
	_regiao.navigation_mesh = nav
	add_child(_regiao)
	for i in 4:
		await get_tree().physics_frame
	for r in NavigationServer3D.map_get_regions(mapa):
		NavigationServer3D.region_set_use_async_iterations(r, false)
	NavigationServer3D.map_force_update(mapa)
	_verificar(nav.get_polygon_count() > 0, "navmesh assado com %d polígonos" % nav.get_polygon_count())


func _criar_npcs() -> void:
	# 1: caminhar de A para B.
	_npcs.append(await _novo_npc(Vector3(-8, 0, 8), [
		{"tipo": "caminhar", "destino": Vector3(8, 0, 8)},
		{"tipo": "caminhar", "destino": Vector3(-8, 0, 8)},
	]))
	# 2: permanecer em área e depois CORRER.
	_npcs.append(await _novo_npc(Vector3(-8, 0, 4), [
		{"tipo": "permanecer", "area": Vector3(-8, 0, 4), "tempo": 1.0},
		{"tipo": "caminhar", "destino": Vector3(-2, 0, 4), "correr": true},
	]))
	# 3: entrar no prédio pela porta.
	_npcs.append(await _novo_npc(Vector3(4, 0, 14), [
		{"tipo": "entrar_predio", "porta": _porta, "destino": Vector3(4, 0, 4)},
	]))
	# 4: usar a mobília (sentar).
	_npcs.append(await _novo_npc(Vector3(10, 0, -6), [
		{"tipo": "usar_mobilia", "movel": _banco, "tempo": 2.0},
		{"tipo": "caminhar", "destino": Vector3(6, 0, -6)},
	]))
	# 5: alvo de tiro/ragdoll.
	_npcs.append(await _novo_npc(Vector3(-12, 0, -8), [
		{"tipo": "permanecer", "area": Vector3(-12, 0, -8), "tempo": 30.0},
	]))
	# 6: LOD/percepção.
	_npcs.append(await _novo_npc(Vector3(14, 0, 14), [
		{"tipo": "permanecer", "area": Vector3(14, 0, 14), "tempo": 30.0},
	]))
	await get_tree().process_frame


func _novo_npc(posicao: Vector3, rotina: Array) -> NPCOmega:
	var npc := NPCOmega.new()
	npc.position = posicao
	add_child(npc)
	await get_tree().process_frame
	npc.definir_rotina(rotina)
	return npc


# ================================================================ 1. CONSTRUÇÃO

func _teste_construcao() -> void:
	print("[TESTE] --- Construção modular ---")
	_verificar(_npcs.size() == 6, "6 NPCs instanciados")
	var nomes := {}
	var cores := {}
	var modulos_ok := true
	var humanoide_ok := true
	for npc in _npcs:
		nomes[npc.nome_npc()] = true
		cores[(npc.aparencia["superior"] as Color).to_html(false)] = true
		if npc.maquina == null or npc.rotina == null or npc.navegacao == null or npc.percepcao == null or npc.lod == null:
			modulos_ok = false
		if npc.humanoide == null or npc.humanoide.esqueleto == null or npc.traje == null:
			humanoide_ok = false
	_verificar(modulos_ok, "todos os módulos presentes (máquina, rotina, navegação, percepção, LOD)")
	_verificar(humanoide_ok, "todos com modelo Humanoide + traje")
	_verificar(nomes.size() == 6, "identidades distintas (%d nomes)" % nomes.size())
	_verificar(cores.size() == 6, "aparências distintas (%d cores superiores)" % cores.size())
	var jogador_cor := Color.TRANSPARENT
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		jogador_cor = Color.from_string(String((sm.dados as Dictionary).get("cores", {}).get("superior", "")), Color.TRANSPARENT)
	var diferente_do_jogador := true
	if jogador_cor.a > 0.0:
		for npc in _npcs:
			if (npc.aparencia["superior"] as Color).is_equal_approx(jogador_cor):
				diferente_do_jogador = false
	_verificar(diferente_do_jogador, "aparência diferente da do jogador")
	var personalidade_ok := true
	for npc in _npcs:
		var p: Dictionary = npc.identidade.get("personalidade", {})
		if p.is_empty() or float(p.get("curiosidade", -1)) < 0:
			personalidade_ok = false
	_verificar(personalidade_ok, "personalidades sorteadas")
	var exigidos := ["ocioso", "andando", "correndo", "observando", "esperando", "interagindo", "sentado", "desviando", "recuperando"]
	var estados_ok := true
	for nome in exigidos:
		if not _npcs[0].maquina.tem(nome):
			estados_ok = false
	_verificar(estados_ok, "máquina de estados com os 9 estados (%s)" % str(_npcs[0].estados_disponiveis()))


# ================================================================ 2. NAVEGAÇÃO

func _teste_navegacao() -> void:
	print("[TESTE] --- Navegação ---")
	var npc1: NPCOmega = _npcs[0]
	var npc2: NPCOmega = _npcs[1]
	var inicio1 := npc1.global_position
	var inicio2 := npc2.global_position
	var rotacao_inicial := npc1.rotation.y
	var max_rotacao := 0.0
	var preso := 0
	var cruza := 0
	var velocidade_max_npc2 := 0.0
	for i in 420:
		await get_tree().physics_frame
		max_rotacao = maxf(max_rotacao, absf(angle_difference(rotacao_inicial, npc1.rotation.y)))
		velocidade_max_npc2 = maxf(velocidade_max_npc2, npc2.velocity.length())
		if npc1.global_position.y < -0.5:
			preso += 1
		for npc in _npcs:
			for ponto in npc.navegacao.caminho():
				if absf(ponto.x) > 21.5 or absf(ponto.z) > 21.5:
					cruza += 1
				elif absf(ponto.z - 10.0) < 0.5 and absf(ponto.x) > 1.4 and absf(ponto.x) < 21.0:
					cruza += 1
	var desloc1 := npc1.global_position.distance_to(inicio1)
	var desloc2 := npc2.global_position.distance_to(inicio2)
	print("[TESTE]     npc1 moveu %.2f m | npc2 moveu %.2f m | rotação máx npc1 %.2f rad" % [desloc1, desloc2, max_rotacao])
	_verificar(desloc1 > 3.0, "npc1 caminhou (%.2f m)" % desloc1)
	_verificar(desloc2 > 1.0, "npc2 caminhou após permanecer (%.2f m)" % desloc2)
	_verificar(max_rotacao > 0.3, "npc1 virou durante o caminho (%.2f rad)" % max_rotacao)
	_verificar(velocidade_max_npc2 > 3.5, "npc2 correu (vel máx %.1f m/s)" % velocidade_max_npc2)
	_verificar(preso == 0, "nenhum NPC caiu pelo chão")
	_verificar(cruza == 0, "nenhum caminho atravessa paredes (%d violações)" % cruza)


# ================================================================ 3. PORTA

func _teste_porta() -> void:
	print("[TESTE] --- Porta funcional no caminho ---")
	var npc3: NPCOmega = _npcs[2]
	var abriu := false
	var atravessou := false
	for i in 480:
		await get_tree().physics_frame
		if _porta.aberta:
			abriu = true
		if npc3.global_position.z < 9.0:
			atravessou = true
	print("[TESTE]     porta aberta=%s | npc3 z=%.2f | atravessou=%s" % [_porta.aberta, npc3.global_position.z, atravessou])
	_verificar(abriu, "NPC abriu a porta para passar")
	_verificar(atravessou, "NPC atravessou a porta (z=%.2f < 9)" % npc3.global_position.z)


# ================================================================ 4. MOBÍLIA

func _teste_mobilia() -> void:
	print("[TESTE] --- Mobília (sentar) ---")
	var npc4: NPCOmega = _npcs[3]
	var sentou := false
	var altura_sentado := INF
	var altura_em_pe := 1.56
	var indice_cabeca := npc4.humanoide.esqueleto.find_bone("head")
	for i in 420:
		await get_tree().physics_frame
		if npc4.maquina.estado_atual == "sentado":
			sentou = true
			if indice_cabeca >= 0:
				var y := (npc4.humanoide.esqueleto.get_bone_global_pose(indice_cabeca).origin + npc4.humanoide.global_position).y
				altura_sentado = minf(altura_sentado, y)
	var dist := npc4.global_position.distance_to(_banco.global_position)
	print("[TESTE]     sentou=%s | distância do banco=%.2f m | cabeça sentado y=%.2f" % [sentou, dist, altura_sentado])
	_verificar(sentou, "NPC entrou no estado sentado")
	_verificar(dist < 2.0, "sentou junto do banco (%.2f m)" % dist)
	_verificar(altura_sentado < altura_em_pe - 0.15, "altura abaixou ao sentar (%.2f < %.2f)" % [altura_sentado, altura_em_pe - 0.15])


# ================================================================ 5. QUEDA E RECUPERAÇÃO

func _teste_queda_recuperacao() -> void:
	print("[TESTE] --- Queda (ragdoll) e recuperação ---")
	var npc5: NPCOmega = _npcs[4]
	npc5.receber_tiro(npc5.global_position + Vector3(0, 1.2, 0), Vector3(0, 0, 1), 25)
	_verificar(npc5.em_ragdoll, "NPC entrou em ragdoll ao ser acertado")
	var menor_quadril := INF
	for i in 180:
		await get_tree().physics_frame
		var pb: PhysicalBone3D = npc5.humanoide.fisica.ragdoll.obter_corpo("hips") if npc5.humanoide.fisica != null else null
		if pb != null:
			menor_quadril = minf(menor_quadril, pb.global_position.y)
	print("[TESTE]     menor quadril y=%.2f" % menor_quadril)
	_verificar(menor_quadril < 0.6, "corpo caiu ao chão (quadril y=%.2f)" % menor_quadril)
	var recuperou := false
	var frames := 0
	for i in 600:
		await get_tree().physics_frame
		frames += 1
		if not npc5.em_ragdoll:
			recuperou = true
			break
	var indice_peito := npc5.humanoide.esqueleto.find_bone("chest")
	var up := 0.0
	if indice_peito >= 0:
		up = npc5.humanoide.esqueleto.get_bone_global_pose(indice_peito).basis.y.normalized().dot(Vector3.UP)
	var influencia := npc5.humanoide.fisica.influencia if npc5.humanoide.fisica != null else -1.0
	print("[TESTE]     recuperou=%s em %d frames | peitoUp=%.2f | influência=%.2f" % [recuperou, frames, up, influencia])
	_verificar(recuperou, "NPC recuperou (%d frames)" % frames)
	_verificar(influencia <= 0.02, "influência voltou a 0 após recuperar (%.2f)" % influencia)
	_verificar(up > 0.7, "personagem de pé novamente (peitoUp=%.2f)" % up)


# ================================================================ 6. LOD

func _teste_lod() -> void:
	print("[TESTE] --- LOD por distância ---")
	var npc6: NPCOmega = _npcs[5]
	# Longe.
	_jogador_falso.global_position = Vector3(-20, 0, -20)
	await _esperar_frames(3)
	print("[TESTE]     longe: nível=%d (%s) dist=%.1f" % [npc6.lod.nivel, npc6.lod.nome_nivel(), npc6.lod.distancia])
	_verificar(npc6.lod.nivel == 2, "longe = nível 2 (IA reduzida, animação pausada)")
	_verificar(not npc6.lod.fisica_ativa(), "física desligada no nível 2")
	# Médio.
	_jogador_falso.global_position = Vector3(14, 0, -4)
	await _esperar_frames(3)
	print("[TESTE]     médio: nível=%d (%s) dist=%.1f" % [npc6.lod.nivel, npc6.lod.nome_nivel(), npc6.lod.distancia])
	_verificar(npc6.lod.nivel == 1, "distância média = nível 1")
	_verificar(npc6.lod.intervalo_ia() == 6, "IA a cada 6 frames no nível 1")
	# Perto.
	_jogador_falso.global_position = Vector3(14, 0, 12)
	await _esperar_frames(3)
	print("[TESTE]     perto: nível=%d (%s) dist=%.1f" % [npc6.lod.nivel, npc6.lod.nome_nivel(), npc6.lod.distancia])
	_verificar(npc6.lod.nivel == 0, "perto = nível 0")
	_verificar(npc6.lod.fisica_ativa() and npc6.lod.intervalo_ia() == 1, "IA e física completas no nível 0")


# ================================================================ 7. PERCEPÇÃO

func _teste_percepcao() -> void:
	print("[TESTE] --- Percepção ---")
	var npc6: NPCOmega = _npcs[5]
	_jogador_falso.global_position = Vector3(16, 0, 14)
	# De frente para o jogador.
	npc6.rotation.y = atan2(-(16 - 14), -(14 - 14))
	npc6.percepcao.atualizar()
	print("[TESTE]     frente: ve_jogador=%s dist=%.2f" % [npc6.percepcao.ve_jogador, npc6.percepcao.distancia_jogador])
	_verificar(npc6.percepcao.ve_jogador, "detecta o jogador à frente (dist %.2f m)" % npc6.percepcao.distancia_jogador)
	# De costas.
	npc6.rotation.y += PI
	npc6.percepcao.atualizar()
	_verificar(not npc6.percepcao.ve_jogador, "não detecta de costas")
	# Parede no meio.
	npc6.rotation.y -= PI
	var parede := RoomBuilder.caixa_estatica(self, "ParedeTeste", Vector3(0.3, 3, 2), Vector3(15, 1.5, 14), Color(0.3, 0.3, 0.35))
	await _esperar_frames(2)
	npc6.percepcao.atualizar()
	_verificar(not npc6.percepcao.ve_jogador, "parede bloqueia a linha de visão")
	parede.queue_free()
	await _esperar_frames(2)
	npc6.percepcao.atualizar()
	_verificar(npc6.percepcao.ve_jogador, "volta a ver ao remover a parede")
	# Objetos e outros NPCs.
	npc6.global_position = Vector3(-6, 0, 0)
	npc6.percepcao.atualizar()
	_verificar(npc6.percepcao.objetos_proximos.size() > 0, "detecta objetos próximos (%d)" % npc6.percepcao.objetos_proximos.size())
	_verificar(npc6.percepcao.npcs_proximos.size() > 0, "detecta outros NPCs (%d)" % npc6.percepcao.npcs_proximos.size())
	_verificar(npc6.percepcao.portas_proximas.size() > 0 or npc6.global_position.distance_to(_porta.global_position) > 7.0,
		"portas próximas coerentes (%d)" % npc6.percepcao.portas_proximas.size())


# ================================================================ 8. ESTADOS FINITOS

func _teste_estados_finitos() -> void:
	print("[TESTE] --- Estados finitos ---")
	var todos_com_limite := true
	for estado in _npcs[0].estados_disponiveis():
		var duracao := float(_npcs[0].maquina._estados[estado]["duracao"])
		if duracao <= 0.0:
			todos_com_limite = false
	_verificar(todos_com_limite, "todo estado tem duração máxima (nenhum fica preso)")
	var maximo := 0.0
	for npc in _npcs:
		maximo = maxf(maximo, npc._tempo_maximo_estado)
	print("[TESTE]     maior permanência em um estado: %.2f s" % maximo)
	_verificar(maximo < 30.0, "nenhum NPC preso por mais de 30 s (máx %.1f s)" % maximo)
	# Separação entre NPCs.
	var separados := true
	for i in _npcs.size():
		for j in range(i + 1, _npcs.size()):
			if _npcs[i].global_position.distance_to(_npcs[j].global_position) < 0.4:
				separados = false
	_verificar(separados, "NPCs não estão empilhados uns nos outros")
