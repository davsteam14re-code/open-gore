extends Node3D
## Teste automatizado (headless) da ETAPA 10 - OTIMIZAÇÃO.
## Verifica: perfis gráficos aplicados à cena (sombras, distância, efeitos,
## partículas), orçamento de IA completa por quadro, painel de diagnóstico e
## visualizadores (colisão/navegação/articulações/áreas de interação) e limites
## de memória/pooling. Imprime métricas reais ao final.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_otimizacao.tscn --fixed-fps 60

var _falhas := 0
var _jogador_falso: CharacterBody3D
var _npcs: Array = []
var _particulas: CPUParticles3D


func _ready() -> void:
	print("[TESTE] início da ETAPA 10 - OTIMIZAÇÃO")
	_montar()
	await get_tree().process_frame
	await _teste_perfil_grafico()
	await _teste_orcamento_npcs()
	await _teste_diagnostico()
	_teste_limites()
	await _medir()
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
	RoomBuilder.caixa_estatica(self, "Chao", Vector3(60, 0.5, 60), Vector3(0, -0.25, 0), Color(0.4, 0.4, 0.42))
	_jogador_falso = CharacterBody3D.new()
	_jogador_falso.add_to_group("player")
	_jogador_falso.collision_layer = RoomBuilder.CAMADA_JOGADOR
	var col := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	col.shape = capsula
	col.position.y = 0.85
	_jogador_falso.add_child(col)
	add_child(_jogador_falso)
	_particulas = CPUParticles3D.new()
	_particulas.amount = 20
	_particulas.emitting = false
	add_child(_particulas)


# ================================================================ 1. PERFIL GRÁFICO

func _teste_perfil_grafico() -> void:
	print("[TESTE] --- Perfis gráficos ---")
	var raiz := Node3D.new()
	add_child(raiz)
	var camera := Camera3D.new()
	raiz.add_child(camera)
	var sol := DirectionalLight3D.new()
	raiz.add_child(sol)
	var sistema := SistemaAmbiente.new()
	raiz.add_child(sistema)
	var efeitos := EfeitosVisuais.new()
	raiz.add_child(efeitos)
	var particulas := CPUParticles3D.new()
	particulas.amount = 20
	raiz.add_child(particulas)
	await get_tree().process_frame

	var stats_baixo := PerfilGrafico.aplicar(raiz, SettingsManager.PERFIS["baixo"])
	print("[TESTE]     baixo: %s" % str(stats_baixo))
	_verificar(int(stats_baixo["cameras"]) == 1 and int(stats_baixo["sombras"]) >= 1 and int(stats_baixo["efeitos"]) == 2 and int(stats_baixo["particulas"]) >= 1,
		"perfil alcança câmera, sol, ambiente, efeitos e partículas")
	_verificar(is_equal_approx(camera.far, 60.0), "distância de visão baixa (far=%.0f)" % camera.far)
	_verificar(not sol.shadow_enabled, "sombras desligadas no perfil baixo")
	_verificar(efeitos.qualidade == 0, "qualidade dos efeitos baixa (%d)" % efeitos.qualidade)
	_verificar(particulas.amount == 10, "partículas reduzidas (20 -> %d)" % particulas.amount)

	PerfilGrafico.aplicar(raiz, SettingsManager.PERFIS["ultra"])
	_verificar(is_equal_approx(camera.far, 250.0), "distância de visão ultra (far=%.0f)" % camera.far)
	_verificar(sol.shadow_enabled, "sombras ligadas no ultra")
	_verificar(efeitos.qualidade == 2, "qualidade máxima dos efeitos (%d)" % efeitos.qualidade)
	_verificar(particulas.amount == 20, "partículas em escala cheia (%d)" % particulas.amount)

	# Reaplicar não acumula (idempotente).
	PerfilGrafico.aplicar(raiz, SettingsManager.PERFIS["baixo"])
	PerfilGrafico.aplicar(raiz, SettingsManager.PERFIS["baixo"])
	_verificar(particulas.amount == 10, "reaplicar não acumula (partículas=%d)" % particulas.amount)

	# Perfis disponíveis no SettingsManager.
	_verificar(SettingsManager.PRESETS_GRAFICOS.size() == 4, "4 perfis (baixo/médio/alto/ultra)")
	SettingsManager.definir_graficos("baixo")
	_verificar(is_equal_approx(float(SettingsManager.obter_perfil()["distancia_visao"]), 60.0), "perfil atual vem das configurações")
	SettingsManager.definir_graficos("medio")
	raiz.queue_free()
	await get_tree().process_frame


# ================================================================ 2. ORÇAMENTO DE NPCs

func _teste_orcamento_npcs() -> void:
	print("[TESTE] --- Orçamento de IA por quadro ---")
	for i in 10:
		var ang := TAU * i / 10.0
		var npc := NPCOmega.new()
		npc.position = Vector3(cos(ang) * 5.0, 0, sin(ang) * 5.0)
		add_child(npc)
		await get_tree().process_frame
		npc.definir_rotina([{"tipo": "permanecer", "area": npc.global_position, "tempo": 30.0}])
		_npcs.append(npc)
	await _esperar_frames(20)
	var completos := 0
	for npc in _npcs:
		if npc.lod.nivel == 0:
			completos += 1
	print("[TESTE]     10 NPCs próximos: %d com IA completa (limite %d)" % [completos, NPCOmega.LIMITE_IA_COMPLETA])
	_verificar(completos <= NPCOmega.LIMITE_IA_COMPLETA, "no máximo %d NPCs com IA completa" % NPCOmega.LIMITE_IA_COMPLETA)
	_verificar(completos >= 1, "algum NPC recebeu IA completa (%d)" % completos)


# ================================================================ 3. DIAGNÓSTICO

func _teste_diagnostico() -> void:
	print("[TESTE] --- Painel de diagnóstico ---")
	DebugManager.alternar_overlay()
	await _esperar_frames(10)
	_verificar(DebugManager.overlay_ativo and DebugManager._painel.visible, "painel abre com F1")
	var stats := DebugManager.estatisticas()
	print("[TESTE]     %s" % str(stats))
	_verificar(stats.has("fps") and stats.has("frame_ms") and stats.has("memoria_mb") and stats.has("corpos_fisicos")
		and stats.has("particulas") and stats.has("npcs") and stats.has("objetos_cena") and stats.has("erros") and stats.has("avisos"),
		"painel tem FPS, frame, memória, corpos, partículas, NPCs, objetos, erros e avisos")
	_verificar(float(stats["memoria_mb"]) > 1.0, "memória medida (%.1f MB)" % float(stats["memoria_mb"]))
	_verificar(int(stats["nos"]) > 0 and int(stats["npcs"]) == 10, "nós e NPCs contados (%d nós, %d NPCs)" % [int(stats["nos"]), int(stats["npcs"])])
	var texto := DebugManager._texto_estatisticas(stats)
	_verificar("FPS" in texto and "Memória" in texto and "Erros" in texto, "texto do painel completo")

	# Visualizadores de colisão e navegação.
	DebugManager.alternar_visualizador("colisao", true)
	_verificar(get_tree().debug_collisions_hint, "visualizador de colisão liga")
	DebugManager.alternar_visualizador("colisao", false)
	_verificar(not get_tree().debug_collisions_hint, "visualizador de colisão desliga")
	DebugManager.alternar_visualizador("navegacao", true)
	_verificar(get_tree().debug_navigation_hint, "visualizador de navegação liga")
	DebugManager.alternar_visualizador("navegacao", false)
	_verificar(not get_tree().debug_navigation_hint, "visualizador de navegação desliga")

	# Articulações: ragdoll ativo desenha linhas entre ossos físicos.
	var h := Humanoide.new()
	add_child(h)
	await get_tree().process_frame
	h.obter_fisica().iniciar_ragdoll(false)
	await _esperar_frames(5)
	DebugManager.alternar_visualizador("articulacoes", true)
	await _esperar_frames(3)
	var superficies := DebugManager._im.get_surface_count() if DebugManager._im != null else 0
	_verificar(superficies > 0, "articulações desenhadas (%d superfícies)" % superficies)
	DebugManager.alternar_visualizador("articulacoes", false)

	# Áreas de interação: porta com componente universal.
	var porta := Porta.new()
	porta.position = Vector3(3, 1.5, 3)
	add_child(porta)
	await get_tree().process_frame
	DebugManager.alternar_visualizador("interacoes", true)
	await _esperar_frames(3)
	_verificar(DebugManager._im.get_surface_count() > 0, "áreas de interação desenhadas")
	DebugManager.alternar_visualizador("interacoes", false)
	_verificar(not DebugManager._desenho.visible, "visualizadores desativáveis (desenho invisível)")
	DebugManager.alternar_overlay()
	h.queue_free()
	porta.queue_free()
	await get_tree().process_frame


# ================================================================ 4. LIMITES

func _teste_limites() -> void:
	print("[TESTE] --- Limites e pooling ---")
	_verificar(NPCOmega.LIMITE_IA_COMPLETA <= 8, "limite de IA completa definido (%d)" % NPCOmega.LIMITE_IA_COMPLETA)
	_verificar(AudioManager.MAX_ESPACIAIS > 0 and AudioManager.jogadores_espaciais() <= AudioManager.MAX_ESPACIAIS,
		"pool de áudio espacial limitado (%d)" % AudioManager.jogadores_espaciais())
	_verificar(EditorSandbox.MAX_OBJETOS > 0, "limite de objetos do editor (%d)" % EditorSandbox.MAX_OBJETOS)
	_verificar(EfeitosVisuais.LIMITE_POR_TIPO > 0, "pool de efeitos por tipo (%d)" % EfeitosVisuais.LIMITE_POR_TIPO)
	_verificar(RegiaoStreaming.new().raio_carregar < 100.0, "streaming com raio de carga controlado")


# ================================================================ 5. MÉTRICAS

func _medir() -> void:
	print("[TESTE] --- Métricas reais ---")
	var dados := {
		"fps": Engine.get_frames_per_second(),
		"frame_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fisica_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"memoria_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"corpos_fisicos": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"pares": int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		"particulas": DebugManager.contar_particulas(self),
	}
	print("[MÉTRICAS] fps=%d frame=%.2f ms (física %.2f ms) | memória=%.1f MB | objetos=%d nós=%d | corpos físicos=%d pares=%d | partículas=%d" % [
		int(dados["fps"]), float(dados["frame_ms"]), float(dados["fisica_ms"]), float(dados["memoria_mb"]),
		int(dados["objetos"]), int(dados["nos"]), int(dados["corpos_fisicos"]), int(dados["pares"]), int(dados["particulas"])])
	# Medição real por relógio (o FPS da engine não é confiável em headless).
	var inicio := Time.get_ticks_usec()
	await _esperar_frames(60)
	var decorrido_ms := (Time.get_ticks_usec() - inicio) / 1000.0
	print("[MÉTRICAS] 60 frames em %.1f ms → %.2f ms/frame (~%.0f fps de lógica, headless)" % [
		decorrido_ms, decorrido_ms / 60.0, 60000.0 / maxf(decorrido_ms, 0.001)])
	_verificar(float(dados["memoria_mb"]) > 0.0 and int(dados["objetos"]) > 0 and decorrido_ms > 0.0, "métricas coletadas com sucesso")

