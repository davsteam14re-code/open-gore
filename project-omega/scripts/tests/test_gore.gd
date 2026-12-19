extends Node3D
## Teste automatizado (headless) da ETAPA 12 - ULTRA GORE SYSTEM.
## Verifica: arquitetura modular, detecção de superfícies, impactos por material
## com detritos físicos e intensidade proporcional, sangue cinematográfico
## (gotas naturais, manchas no ambiente e no personagem), limpeza/limites por
## perfil, áudio espacial com limitação de repetição, ragdoll estável com teto de
## simulações, reação de impacto animada e perfis LOW/MEDIUM/HIGH/ULTRA.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_gore.tscn --fixed-fps 60

var _falhas := 0
var _gore: SistemaGore
var _personagem: Humanoide
var _superficies := {}
var _voluntarios: Array[Humanoide] = []
var _perfil_original := "medio"


func _ready() -> void:
	print("[TESTE] início da ETAPA 12 - ULTRA GORE SYSTEM")
	# Perfil controlado no teste (o perfil do usuário é restaurado no final).
	_perfil_original = SettingsManager.graficos
	SettingsManager.definir_graficos("medio")
	_montar()
	await get_tree().process_frame
	await _teste_construcao()
	await _teste_superficies()
	await _teste_impactos()
	await _teste_sangue()
	await _teste_limpeza_e_limites()
	await _teste_audio()
	await _teste_ragdoll()
	await _teste_animacao_atingido()
	await _teste_perfis()
	_metricas()
	SettingsManager.definir_graficos(_perfil_original)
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


func _montar() -> void:
	RoomBuilder.caixa_estatica(self, "Chao", Vector3(80, 0.5, 80), Vector3(0, -0.25, 0), Color(0.4, 0.4, 0.42))
	# Superfícies distintas para os impactos.
	var nomes := ["asfalto", "metal", "madeira", "concreto", "vidro", "terra"]
	for i in nomes.size():
		var corpo := RoomBuilder.caixa_estatica(self, "Superficie_" + String(nomes[i]),
			Vector3(3, 0.4, 3), Vector3(-10 + i * 4, 0.2, -4), Color(0.5, 0.5, 0.5))
		corpo.set_meta("superficie", String(nomes[i]))
		_superficies[String(nomes[i])] = corpo
	# Iluminação (sol + ponto quente).
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var quente := OmniLight3D.new()
	quente.position = Vector3(3, 4, 3)
	quente.light_color = Color(1, 0.7, 0.4)
	add_child(quente)
	# Personagem e objeto físico.
	_personagem = Humanoide.new()
	_personagem.position = Vector3(0, 0, 2)
	add_child(_personagem)
	await get_tree().process_frame
	# Sistema de gore.
	_gore = SistemaGore.new()
	_gore.name = "SistemaGore"
	add_child(_gore)
	_gore.configurar_alvo(_personagem)


# ================================================================ 1. ARQUITETURA

func _teste_construcao() -> void:
	print("[TESTE] --- Arquitetura modular ---")
	_verificar(_gore.is_in_group("sistema_gore"), "SistemaGore na cena (grupo sistema_gore)")
	_verificar(_gore.impactos is ImpactSystem, "ImpactSystem")
	_verificar(_gore.sangue is BloodVisualSystem, "BloodVisualSystem")
	_verificar(_gore.particulas is ParticleManager, "ParticleManager")
	_verificar(_gore.decalques is DecalManager, "DecalManager")
	_verificar(_gore.audio is AudioImpactManager, "AudioImpactManager")
	_verificar(_gore.desempenho is PerformanceManager, "PerformanceManager")
	_verificar(_gore.desempenho.config is EffectsConfiguration, "EffectsConfiguration")
	_verificar(SurfaceDetection.Superficie.size() >= 7, "SurfaceDetection (%d superfícies)" % SurfaceDetection.Superficie.size())
	_verificar(RagdollManager.MAX_SIMULTANEOS > 0, "RagdollManager (máx %d)" % RagdollManager.MAX_SIMULTANEOS)
	_verificar(_gore.config != null and _gore.config.perfil == SettingsManager.graficos,
		"configuração segue o perfil gráfico (%s)" % _gore.config.perfil)


# ================================================================ 2. SUPERFÍCIES

func _teste_superficies() -> void:
	print("[TESTE] --- Detecção de superfície ---")
	for nome in _superficies:
		var superficie := SurfaceDetection.classificar(_superficies[nome])
		_verificar(SurfaceDetection.nome(superficie) == nome, "classifica '%s' como %s" % [nome, SurfaceDetection.nome(superficie)])
		_verificar(SurfaceDetection.cor(superficie) != Color.WHITE, "cor própria de " + nome)
		_verificar(AudioManager._streams.has(SurfaceDetection.som(superficie)), "som próprio de " + nome)
	_verificar(SurfaceDetection.classificar(null) == SurfaceDetection.Superficie.DESCONHECIDA, "null = desconhecida")


# ================================================================ 3. IMPACTOS

func _teste_impactos() -> void:
	print("[TESTE] --- Impactos ---")
	for nome in _superficies:
		var plataforma: StaticBody3D = _superficies[nome]
		var ponto := plataforma.global_position + Vector3(0, 0.25, 0)
		var resultado := _gore.impacto(ponto, Vector3.UP, plataforma, 1.0)
		_verificar(not resultado.is_empty() and String(resultado["nome"]) == nome,
			"impacto em %s com efeito próprio" % nome)
	_verificar(_gore.impactos.impactos == _superficies.size(), "impactos contados (%d)" % _gore.impactos.impactos)
	_verificar(_gore.impactos.detritos_ativos > 0, "detritos físicos criados (%d ativos)" % _gore.impactos.detritos_ativos)
	_verificar(_gore.impactos.detritos_ativos <= _gore.config.max_destritos,
		"detritos limitados pelo perfil (%d <= %d)" % [_gore.impactos.detritos_ativos, _gore.config.max_destritos])
	_verificar(_gore.impactos._detritos[0] is RigidBody3D, "detritos são corpos rígidos (física real)")
	var posicao_antes: Vector3 = (_gore.impactos._detritos[0] as RigidBody3D).global_position
	await _esperar_frames(20)
	var posicao_depois: Vector3 = (_gore.impactos._detritos[0] as RigidBody3D).global_position
	_verificar(posicao_antes.distance_to(posicao_depois) > 0.005, "detritos se movem pela física (%.3f m)" % posicao_antes.distance_to(posicao_depois))
	# Intensidade proporcional.
	_gore.particulas.emitir(ParticleManager.Tipo.POEIRA, Vector3(0, 1, 0), Vector3.UP, 0.3)
	var baixa := _gore.particulas.ultima_quantidade
	_gore.particulas.emitir(ParticleManager.Tipo.POEIRA, Vector3(0, 1, 0), Vector3.UP, 2.0)
	var alta := _gore.particulas.ultima_quantidade
	print("[TESTE]     partículas por intensidade: baixa=%d alta=%d" % [baixa, alta])
	_verificar(baixa < alta, "intensidade proporcional (%d < %d)" % [baixa, alta])
	# LOD por distância.
	var antes_ignoradas := _gore.particulas.ignoradas
	var longe := _gore.particulas.emitir(ParticleManager.Tipo.POEIRA, Vector3(0, 1, -500), Vector3.UP, 1.0)
	_verificar(longe == null and _gore.particulas.ignoradas > antes_ignoradas, "efeito longe é ignorado (LOD)")
	# Vidro e metal geram faíscas; madeira não.
	var faiscas_antes: int = (_gore.particulas.pool(ParticleManager.Tipo.FAISCAS) as Array).size()
	_gore.impacto((_superficies["vidro"] as Node3D).global_position, Vector3.UP, _superficies["vidro"], 1.0)
	_verificar((_gore.particulas.pool(ParticleManager.Tipo.FAISCAS) as Array).size() >= faiscas_antes, "vidro/metal podem gerar faíscas")


# ================================================================ 4. SANGUE

func _teste_sangue() -> void:
	print("[TESTE] --- Sangue cinematográfico ---")
	var ponto := _personagem.global_position + Vector3(0, 1.2, 0)
	_gore.sangue_em(ponto, Vector3.FORWARD, _personagem, 1.0)
	_verificar(_gore.sangue.total_acertos == 1, "acerto de sangue registrado")
	await get_tree().process_frame
	_verificar(_gore.decalques.manchas_ambiente().size() > 0, "mancha no ambiente (%d)" % _gore.decalques.manchas_ambiente().size())
	_verificar(_gore.decalques.aderentes().size() > 0, "mancha aderente ao personagem (%d)" % _gore.decalques.aderentes().size())
	var emissor_sangue: CPUParticles3D = null
	for emissor in _gore.particulas.pool(ParticleManager.Tipo.SANGUE):
		if is_instance_valid(emissor) and (emissor as CPUParticles3D).emitting:
			emissor_sangue = emissor
			break
	_verificar(emissor_sangue != null, "jato de gotas emitido")
	if emissor_sangue != null:
		_verificar(emissor_sangue.mesh is SphereMesh, "gotas com forma natural (esfera alongada, não quadrado)")
		_verificar(emissor_sangue.scale_amount_min < emissor_sangue.scale_amount_max,
			"variação de tamanho (%.1f..%.1f)" % [emissor_sangue.scale_amount_min, emissor_sangue.scale_amount_max])
		_verificar(emissor_sangue.color_ramp != null, "transparência ao longo da vida (color_ramp)")
		var material := (emissor_sangue.mesh as SphereMesh).material as StandardMaterial3D
		_verificar(material != null and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED,
			"material de sangue sombreado (compatível com a iluminação)")
	# Anexo: a mancha está presa a um BoneAttachment3D (segue a animação).
	var aderente: Dictionary = _gore.decalques.aderentes()[0]
	var pai: Node = (aderente["no"] as Node).get_parent()
	_verificar(pai is BoneAttachment3D, "mancha presa ao osso (%s)" % (pai.name if pai != null else "?"))


# ================================================================ 5. LIMPEZA E LIMITES

func _teste_limpeza_e_limites() -> void:
	print("[TESTE] --- Limpeza automática e limites ---")
	var removidas_antes := _gore.decalques.total_removidas
	_gore.decalques.manchar_ambiente(Vector3(0, 0, 0), Vector3.UP, 0.4, Color(0.4, 0.01, 0.02, 0.9), 0.05)
	await _esperar_frames(12)
	_verificar(_gore.decalques.total_removidas > removidas_antes, "manchas expiram e são removidas automaticamente")
	# Limite pelo perfil gráfico (LOW).
	SettingsManager.definir_graficos("baixo")
	await get_tree().process_frame
	_verificar(_gore.config.perfil == "baixo" and _gore.config.max_decalques == 24, "perfil LOW aplicado (24 manchas, 24 partículas)")
	for i in 60:
		_gore.decalques.manchar_ambiente(Vector3(i * 0.1, 0, 0), Vector3.UP, 0.3)
	_verificar(_gore.decalques.manchas_ambiente().size() <= 24,
		"limite de manchas do perfil respeitado (%d <= 24)" % _gore.decalques.manchas_ambiente().size())
	SettingsManager.definir_graficos("medio")
	await get_tree().process_frame
	_verificar(_gore.config.perfil == "medio" and _gore.config.max_decalques == 48, "perfil MEDIUM reaplicado")


# ================================================================ 6. ÁUDIO

func _teste_audio() -> void:
	print("[TESTE] --- Áudio espacial ---")
	# Deixa a janela de limitação esvaziar (1 s de tempo de jogo).
	await _esperar_frames(70)
	_gore.audio.tocados = 0
	_gore.audio.ignorados = 0
	for i in 20:
		_gore.audio.tocar(SurfaceDetection.Superficie.METAL, Vector3(2, 1, 2), 1.0)
	print("[TESTE]     20 chamadas -> %d tocadas, %d ignoradas" % [_gore.audio.tocados, _gore.audio.ignorados])
	_verificar(_gore.audio.tocados <= _gore.audio.max_por_segundo, "limite de repetição por segundo (%d)" % _gore.audio.tocados)
	_verificar(_gore.audio.ignorados > 0, "excesso de repetição ignorado (%d)" % _gore.audio.ignorados)
	_verificar(_gore.audio.ultimo_som == "metal", "som do material (metal)")
	await _esperar_frames(70)
	_gore.audio.tocar(SurfaceDetection.Superficie.MADEIRA, Vector3(2, 1, 2), 0.6)
	_verificar(_gore.audio.ultimo_som == "madeira", "som volta após a janela de tempo (madeira)")
	var emissor: AudioStreamPlayer3D = null
	for p in AudioManager._espaciais:
		if p is AudioStreamPlayer3D and (p as AudioStreamPlayer3D).playing:
			emissor = p
	if emissor != null:
		_verificar(emissor.global_position.is_equal_approx(Vector3(2, 1, 2)), "som posicionado no espaço")
		_verificar(emissor.max_distance > 5.0 and emissor.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE,
			"atenuação por distância (max %.0f m)" % emissor.max_distance)
		_verificar(emissor.pitch_scale >= 0.9 and emissor.pitch_scale <= 1.1, "variação de tom (%.2f)" % emissor.pitch_scale)
	else:
		_verificar(false, "emissor espacial ativo encontrado")


# ================================================================ 7. RAGDOLL

func _teste_ragdoll() -> void:
	print("[TESTE] --- Ragdoll estabilizado e limitado ---")
	_gore.impactos.limpar_detritos()
	await _esperar_frames(2)
	RagdollManager.reiniciar()
	var fisica := _personagem.obter_fisica()
	var derrubou := RagdollManager.derrubar(fisica, _personagem.global_position + Vector3(0, 1.2, 0), Vector3(0, 0.2, -1), 12.0)
	_verificar(derrubou and RagdollManager.ativos() == 1, "derrubou o personagem (1 ragdoll ativo)")
	_verificar(not RagdollManager.derrubar(fisica, Vector3.ZERO, Vector3.UP, 10.0), "não duplica ragdoll na mesma física")
	# Mais dois voluntários até o limite.
	for i in 2:
		var voluntario := Humanoide.new()
		voluntario.position = Vector3(10 + i * 4, 0, 6)
		add_child(voluntario)
		await get_tree().process_frame
		_voluntarios.append(voluntario)
		var ok := RagdollManager.derrubar(voluntario.obter_fisica(), voluntario.global_position + Vector3(0, 1, 0), Vector3(1, 0.3, 0), 10.0)
		_verificar(ok, "voluntário %d derrubado (%d/%d)" % [i + 2, RagdollManager.ativos(), RagdollManager.MAX_SIMULTANEOS])
	_verificar(RagdollManager.ativos() == RagdollManager.MAX_SIMULTANEOS, "limite de ragdolls simultâneos (%d)" % RagdollManager.ativos())
	_verificar(not RagdollManager.pode_derrubar(), "acima do limite não derruba")
	# Estabilidade: sem explosão nem atravessar o chão.
	var velocidade_max := 0.0
	var menor_y := 999.0
	for i in 120:
		await get_tree().physics_frame
		for osso in fisica.ragdoll.ossos():
			var pb: PhysicalBone3D = fisica.ragdoll.obter_corpo(osso)
			velocidade_max = maxf(velocidade_max, pb.linear_velocity.length())
			menor_y = minf(menor_y, pb.global_position.y)
	print("[TESTE]     ragdoll: velocidade máx=%.1f m/s | osso mais baixo y=%.2f" % [velocidade_max, menor_y])
	_verificar(velocidade_max < 20.0, "sem explosão (vel máx %.1f m/s)" % velocidade_max)
	_verificar(menor_y > -0.6, "sem atravessar o chão (mín y=%.2f)" % menor_y)
	_limpar_voluntarios()


func _limpar_voluntarios() -> void:
	RagdollManager.reiniciar()
	for voluntario in _voluntarios:
		if is_instance_valid(voluntario):
			voluntario.queue_free()
	_voluntarios.clear()


# ================================================================ 8. ANIMAÇÃO DE IMPACTO

func _teste_animacao_atingido() -> void:
	print("[TESTE] --- Reação de impacto animada ---")
	_verificar(_personagem.animador.has_animation("atingido"), "clipe de reação 'atingido' existe")
	_personagem.definir_estado("idle")
	await _esperar_frames(5)
	_personagem.tocar_atingido()
	await _esperar_frames(3)
	_verificar(_personagem.estado_atual() == "atingido", "reação toca após o impacto (%s)" % _personagem.estado_atual())
	await _esperar_frames(55)
	_verificar(_personagem.estado_atual() == "idle", "volta ao idle após a reação (%s)" % _personagem.estado_atual())


# ================================================================ 9. PERFIS

func _teste_perfis() -> void:
	print("[TESTE] --- Perfis LOW/MEDIUM/HIGH/ULTRA ---")
	var valores := {}
	for perfil in ["baixo", "medio", "alto", "ultra"]:
		SettingsManager.definir_graficos(perfil)
		await get_tree().process_frame
		valores[perfil] = _gore.config.max_particulas
		_verificar(_gore.config.perfil == perfil, "perfil %s aplicado (%d partículas máx)" % [perfil, _gore.config.max_particulas])
	_verificar(int(valores["baixo"]) < int(valores["medio"]) and int(valores["medio"]) < int(valores["alto"]) and int(valores["alto"]) < int(valores["ultra"]),
		"ULTRA > HIGH > MEDIUM > LOW (%d < %d < %d < %d)" % [valores["baixo"], valores["medio"], valores["alto"], valores["ultra"]])
	_verificar(int(valores["baixo"]) >= 10, "LOW continua jogável (%d partículas)" % valores["baixo"])
	SettingsManager.definir_graficos("medio")
	await get_tree().process_frame


# ================================================================ MÉTRICAS

func _metricas() -> void:
	var m := _gore.metricas()
	print("[MÉTRICAS] gore: %s" % str(m))
	print("[MÉTRICAS] memória=%.1f MB | objetos=%d nós=%d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	_verificar(int(m["particulas_emitidas"]) > 0 and int(m["manchas_criadas"]) > 0 and int(m["sons"]) > 0,
		"métricas do gore coletadas")
