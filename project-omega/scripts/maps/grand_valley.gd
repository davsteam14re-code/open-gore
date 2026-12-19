class_name GrandValley
extends Node3D
## GRAND VALLEY (início) - ETAPA 7: primeira fatia jogável de um vale aberto.
## Terreno procedural com colinas e rio, ponte, estradas conectadas, prédios,
## vegetação variada e arquitetura de streaming por regiões (carregar/descarregar
## por proximidade, LOD, culling e limpeza de memória).

const TAMANHO := 160.0
const RESOLUCAO := 80
const PASSO := TAMANHO / RESOLUCAO
const TAMANHO_RIO_X := 28.0

var _gerenciador: GerenciadorStreaming
var _sol: DirectionalLight3D
var _ambiente: Environment
var _ciclo: CicloDiaNoite
var _jogador: Node3D
var _regiao_spawn := Vector3.ZERO
var _sistema_ambiente: SistemaAmbiente
var _agua: Agua
var _efeitos: EfeitosVisuais
var _sistema_gore: SistemaGore
var _perfil_stats := {}


func _ready() -> void:
	_ambiente_e_luz()
	_criar_terreno()
	_criar_rio_e_ponte()
	_criar_estradas()
	_criar_streaming()
	_criar_jogador()
	# Otimização: aplica o perfil gráfico e reaplica ao mudar a configuração.
	_perfil_stats = PerfilGrafico.aplicar(self, SettingsManager.obter_perfil())
	SettingsManager.configuracoes_mudaram.connect(func() -> void:
		_perfil_stats = PerfilGrafico.aplicar(self, SettingsManager.obter_perfil()))
	if "--auto-teste" in OS.get_cmdline_user_args():
		_auto_teste()


# ============================================================== AMBIENTE

func _ambiente_e_luz() -> void:
	_sistema_ambiente = SistemaAmbiente.new()
	_sistema_ambiente.name = "Ambiente"
	add_child(_sistema_ambiente)
	_sistema_ambiente.definir_clima("vento")
	_sol = _sistema_ambiente.sol
	_ambiente = _sistema_ambiente.ambiente
	_ciclo = _sistema_ambiente.ciclo
	_ciclo.definir_hora(9.0)


# ============================================================== TERRENO

## Altura do terreno em (x, z): colinas suaves, vale do rio e estradas planas.
func _altura(x: float, z: float) -> float:
	var h := 2.0 * sin(x * 0.05) + 1.5 * cos(z * 0.045) + 0.9 * sin((x + z) * 0.09)
	h = maxf(h, 0.0) + 0.5
	# Estrada L-O (z~0) e estrada N-S (x~0) achatadas.
	var d_estrada := absf(z)
	if d_estrada < 5.0:
		h = lerpf(0.6, h, smoothstep(3.0, 5.0, d_estrada))
	if absf(x) < 4.0:
		h = lerpf(0.6, h, smoothstep(2.5, 4.0, absf(x)))
	# Vale do rio.
	var d_rio := absf(x - TAMANHO_RIO_X)
	if d_rio < 8.0:
		h = lerpf(-2.2, h, smoothstep(4.5, 8.0, d_rio))
	return h


func _criar_terreno() -> void:
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var indices := PackedInt32Array()
	var alturas := PackedFloat32Array()
	var passos := RESOLUCAO + 1
	for zi in passos:
		for xi in passos:
			var x := -TAMANHO * 0.5 + xi * PASSO
			var z := -TAMANHO * 0.5 + zi * PASSO
			var y := _altura(x, z)
			vertices.append(Vector3(x, y, z))
			var dx := _altura(x + 0.5, z) - _altura(x - 0.5, z)
			var dz := _altura(x, z + 0.5) - _altura(x, z - 0.5)
			normais.append(Vector3(-dx, 0.5, -dz).normalized())
			alturas.append(y)
	for zi in RESOLUCAO:
		for xi in RESOLUCAO:
			var i0 := zi * passos + xi
			indices.append_array([i0, i0 + passos, i0 + 1, i0 + 1, i0 + passos, i0 + passos + 1])
	var malha := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_INDEX] = indices
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Terreno"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.42, 0.24)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = material
	mi.mesh = malha
	add_child(mi)
	# Colisão por heightmap.
	var corpo := StaticBody3D.new()
	corpo.name = "TerrenoColisao"
	corpo.collision_layer = RoomBuilder.CAMADA_MUNDO
	corpo.collision_mask = 0
	add_child(corpo)
	var col := CollisionShape3D.new()
	var forma := HeightMapShape3D.new()
	forma.map_width = passos
	forma.map_depth = passos
	# Em 4.8 o espaçamento vem da escala do nó (1 unidade por célula no shape):
	# escala uniforme PASSO e alturas pré-divididas por PASSO.
	var dados := PackedFloat32Array()
	dados.resize(alturas.size())
	for i in alturas.size():
		dados[i] = alturas[i] / PASSO
	forma.map_data = dados
	col.shape = forma
	col.scale = Vector3(PASSO, PASSO, PASSO)
	corpo.add_child(col)


# ============================================================== RIO / PONTE

func _criar_rio_e_ponte() -> void:
	# Água animada (shader com ondas) + área de colisão.
	_agua = Agua.new()
	_agua.name = "Rio"
	add_child(_agua)
	_agua.position = Vector3(TAMANHO_RIO_X, -1.0, 0)
	_agua.configurar(Vector2(15, TAMANHO), -1.0)
	# Ponte na estrada L-O sobre o rio.
	RoomBuilder.caixa_estatica(self, "PonteTabuleiro", Vector3(17, 0.3, 9), Vector3(TAMANHO_RIO_X, 0.47, 0), Color(0.42, 0.4, 0.36))
	for lado in [-1.0, 1.0]:
		RoomBuilder.caixa_estatica(self, "PonteGuarda%d" % int(lado), Vector3(17, 0.9, 0.3), Vector3(TAMANHO_RIO_X, 1.0, lado * 4.2), Color(0.45, 0.35, 0.25))
		RoomBuilder.caixa_estatica(self, "PontePilar%d" % int(lado), Vector3(1.0, 2.5, 8.0), Vector3(TAMANHO_RIO_X + lado * 5.0, -0.5, 0), Color(0.35, 0.33, 0.3))


# ============================================================== ESTRADAS

func _criar_estradas() -> void:
	RoomBuilder.malha_caixa(self, "EstradaLO", Vector3(TAMANHO, 0.03, 6), Vector3(0, 0.62, 0), Color(0.25, 0.24, 0.23))
	RoomBuilder.malha_caixa(self, "EstradaNS", Vector3(6, 0.03, TAMANHO), Vector3(0, 0.62, 0), Color(0.25, 0.24, 0.23))
	for i in range(-7, 8):
		RoomBuilder.malha_caixa(self, "Faixa%d" % i, Vector3(2.2, 0.01, 0.15), Vector3(i * 10.0, 0.64, 0), Color(0.85, 0.8, 0.55))
	# Placa de boas-vindas no spawn.
	RoomBuilder.caixa_estatica(self, "PlacaPoste", Vector3(0.12, 2.0, 0.12), _regiao_spawn + Vector3(3, 1.0, 2), Color(0.35, 0.28, 0.2))
	RoomBuilder.malha_caixa(self, "Placa", Vector3(2.4, 0.8, 0.08), _regiao_spawn + Vector3(3, 2.2, 2), Color(0.3, 0.5, 0.3))


# ============================================================== STREAMING

func _criar_streaming() -> void:
	_gerenciador = GerenciadorStreaming.new()
	_gerenciador.name = "Streaming"
	add_child(_gerenciador)
	var definicoes := [
		["Vila", Vector3(-60, 0, 0), _conteudo_vila],
		["Campos", Vector3(-30, 0, 0), _conteudo_campos],
		["Centro", Vector3(0, 0, 0), _conteudo_centro],
		["Ponte", Vector3(30, 0, 0), _conteudo_ponte],
		["Floresta", Vector3(60, 0, 0), _conteudo_floresta],
	]
	for definicao in definicoes:
		var regiao := RegiaoStreaming.new()
		regiao.position = definicao[1]
		add_child(regiao)
		regiao.configurar(String(definicao[0]), definicao[2])
		_gerenciador.registrar(regiao)


func _criar_jogador() -> void:
	var cena := load("res://scenes/player/player.tscn") as PackedScene
	_jogador = cena.instantiate()
	_jogador.position = _regiao_spawn + Vector3(0, _altura(0, 0) + 1.2, 0)
	add_child(_jogador)
	_gerenciador.configurar(_jogador)
	_efeitos = EfeitosVisuais.new()
	_efeitos.name = "Efeitos"
	add_child(_efeitos)
	_efeitos.configurar(_jogador)
	_sistema_gore = SistemaGore.new()
	_sistema_gore.name = "SistemaGore"
	add_child(_sistema_gore)
	_sistema_gore.configurar_alvo(_jogador)
	# HUD.
	var hud_cena := load("res://scenes/hud/hud.tscn") as PackedScene
	var hud := hud_cena.instantiate()
	add_child(hud)
	if hud.has_method("vincular"):
		hud.vincular(_jogador)


# ============================================================== CONTEÚDO DAS REGIÕES

func _casa_regiao(regiao: RegiaoStreaming, local: Vector3, cor: Color) -> void:
	var y := _altura(regiao.global_position.x + local.x, regiao.global_position.z + local.z)
	RoomBuilder.caixa_estatica(regiao, "Casa", Vector3(6, 3.2, 5), Vector3(local.x, y + 1.6, local.z), cor)
	RoomBuilder.malha_caixa(regiao, "Telhado", Vector3(7, 0.3, 6), Vector3(local.x, y + 3.4, local.z), Color(0.45, 0.2, 0.15))
	RoomBuilder.malha_caixa(regiao, "Janela", Vector3(1.0, 0.9, 0.06), Vector3(local.x, y + 2.0, local.z - 2.53), Color(0.5, 0.65, 0.75), Vector3.ZERO, true)
	RoomBuilder.malha_caixa(regiao, "Porta", Vector3(0.9, 1.9, 0.06), Vector3(local.x + 1.6, y + 0.95, local.z - 2.53), Color(0.25, 0.18, 0.12))


func _arvore_regiao(regiao: RegiaoStreaming, local: Vector3, detalhe := true) -> void:
	var y := _altura(regiao.global_position.x + local.x, regiao.global_position.z + local.z)
	var corpo := StaticBody3D.new()
	corpo.name = "Arvore"
	corpo.position = Vector3(local.x, y, local.z)
	regiao.add_child(corpo)
	var escala := 0.8 + fposmod(local.x * 0.13 + local.z * 0.07, 0.6)
	var tronco := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.15 * escala
	mesh.bottom_radius = 0.22 * escala
	mesh.height = 2.4 * escala
	mesh.material = RoomBuilder.material(Color(0.32, 0.22, 0.12))
	tronco.mesh = mesh
	tronco.position.y = 1.2 * escala
	corpo.add_child(tronco)
	var copa := MeshInstance3D.new()
	var copa_mesh := SphereMesh.new()
	copa_mesh.radius = 1.5 * escala
	copa_mesh.height = 2.8 * escala
	copa_mesh.material = RoomBuilder.material(Color(0.18, 0.38, 0.16))
	copa.mesh = copa_mesh
	copa.position.y = 3.2 * escala
	corpo.add_child(copa)
	if detalhe:
		corpo.set_meta("detalhe", true)


func _lampiao(regiao: RegiaoStreaming, local: Vector3) -> void:
	var y := _altura(regiao.global_position.x + local.x, regiao.global_position.z + local.z)
	RoomBuilder.caixa_estatica(regiao, "LampiaoPoste", Vector3(0.1, 3.0, 0.1), Vector3(local.x, y + 1.5, local.z), Color(0.25, 0.25, 0.27))
	RoomBuilder.malha_caixa(regiao, "LampiaoLuz", Vector3(0.35, 0.2, 0.35), Vector3(local.x, y + 3.0, local.z), Color(1, 0.9, 0.6), Vector3.ZERO, true)
	var luz := OmniLight3D.new()
	luz.position = Vector3(local.x, y + 2.8, local.z)
	luz.light_color = Color(1, 0.85, 0.6)
	luz.light_energy = 0.9
	luz.omni_range = 8.0
	luz.shadow_enabled = false
	regiao.add_child(luz)


func _conteudo_vila(regiao: RegiaoStreaming) -> void:
	_casa_regiao(regiao, Vector3(-6, 0, 8), Color(0.75, 0.68, 0.55))
	_casa_regiao(regiao, Vector3(6, 0, 10), Color(0.65, 0.6, 0.5))
	_casa_regiao(regiao, Vector3(-8, 0, -7), Color(0.7, 0.62, 0.52))
	_lampiao(regiao, Vector3(0, 0, 5))
	_arvore_regiao(regiao, Vector3(4, 0, -4))
	_arvore_regiao(regiao, Vector3(-10, 0, 2))


func _conteudo_campos(regiao: RegiaoStreaming) -> void:
	# Celeiro.
	var y := _altura(-30, 10)
	RoomBuilder.caixa_estatica(regiao, "Celeiro", Vector3(10, 6, 8), Vector3(0, y + 3.0, 12), Color(0.5, 0.35, 0.25))
	RoomBuilder.malha_caixa(regiao, "CeleiroTelhado", Vector3(10.6, 0.35, 8.6), Vector3(0, y + 6.2, 12), Color(0.35, 0.2, 0.15))
	# Cerca.
	for i in 8:
		RoomBuilder.caixa_estatica(regiao, "Cerca%d" % i, Vector3(0.12, 1.0, 0.12), Vector3(-12 + i * 3.2, y + 0.5, -6), Color(0.55, 0.45, 0.3))
	RoomBuilder.malha_caixa(regiao, "CercaTrava", Vector3(24, 0.1, 0.08), Vector3(-1, y + 0.8, -6), Color(0.5, 0.4, 0.28))
	for i in 5:
		_arvore_regiao(regiao, Vector3(-14 + i * 6, 0, -12))


func _conteudo_centro(regiao: RegiaoStreaming) -> void:
	# Praça de spawn: poço, bancos e mercado.
	RoomBuilder.caixa_estatica(regiao, "Poco", Vector3(2.2, 0.9, 2.2), Vector3(5, _altura(5, 4) + 0.45, 4), Color(0.45, 0.45, 0.48))
	RoomBuilder.malha_caixa(regiao, "PocoAgua", Vector3(1.6, 0.05, 1.6), Vector3(5, _altura(5, 4) + 0.85, 4), Color(0.2, 0.4, 0.55))
	for i in 2:
		RoomBuilder.caixa_estatica(regiao, "Banco%d" % i, Vector3(1.6, 0.1, 0.5), Vector3(-3 - i * 3, _altura(-3, 6) + 0.55, 6), Color(0.4, 0.3, 0.2))
	RoomBuilder.caixa_estatica(regiao, "Mercado", Vector3(3, 2.0, 2), Vector3(-6, _altura(-6, -3) + 1.0, -3), Color(0.6, 0.45, 0.3))
	_lampiao(regiao, Vector3(0, 0, 6))
	_arvore_regiao(regiao, Vector3(8, 0, -5))
	_arvore_regiao(regiao, Vector3(-9, 0, 7))


func _conteudo_ponte(regiao: RegiaoStreaming) -> void:
	# Moinho à beira do rio.
	var y := _altura(22, 8)
	RoomBuilder.caixa_estatica(regiao, "Moinho", Vector3(5, 7, 5), Vector3(-8, y + 3.5, 8), Color(0.6, 0.55, 0.45))
	RoomBuilder.malha_caixa(regiao, "MoinhoTelhado", Vector3(5.6, 0.3, 5.6), Vector3(-8, y + 7.2, 8), Color(0.4, 0.25, 0.2))
	var helice := Node3D.new()
	helice.position = Vector3(-5.4, y + 5.0, 8)
	regiao.add_child(helice)
	RoomBuilder.malha_caixa(helice, "HeliceA", Vector3(0.2, 3.4, 0.12), Vector3.ZERO, Color(0.45, 0.35, 0.25))
	RoomBuilder.malha_caixa(helice, "HeliceB", Vector3(3.4, 0.2, 0.12), Vector3.ZERO, Color(0.45, 0.35, 0.25))
	_arvore_regiao(regiao, Vector3(-12, 0, -6))
	_arvore_regiao(regiao, Vector3(12, 0, 10))


func _conteudo_floresta(regiao: RegiaoStreaming) -> void:
	# Vegetação variada com MultiMesh (instancing) - só copas, barato.
	var multimesh := MultiMeshInstance3D.new()
	multimesh.name = "FlorestaInstanciada"
	multimesh.set_meta("detalhe", true)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := SphereMesh.new()
	mesh.radius = 1.2
	mesh.height = 2.6
	mesh.material = RoomBuilder.material(Color(0.16, 0.35, 0.15))
	mm.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	mm.instance_count = 40
	for i in 40:
		var x := rng.randf_range(-18, 18)
		var z := rng.randf_range(-18, 18)
		if absf(z) < 5.0:
			z += 8.0
		var y := _altura(regiao.global_position.x + x, regiao.global_position.z + z)
		var escala := rng.randf_range(0.6, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(escala, escala, escala)), Vector3(x, y + 2.2 * escala, z)))
	multimesh.multimesh = mm
	regiao.add_child(multimesh)
	# Algumas árvores com colisão.
	for i in 5:
		_arvore_regiao(regiao, Vector3(-12 + i * 6, 0, 8 + i * 2))
	# Pedras.
	for i in 3:
		var y2 := _altura(regiao.global_position.x + i * 4.0, regiao.global_position.z - 10)
		RoomBuilder.caixa_estatica(regiao, "Pedra%d" % i, Vector3(1.2, 0.7, 1.0), Vector3(i * 4.0 - 4, y2 + 0.3, -10), Color(0.45, 0.45, 0.47))


# ============================================================== AUTO-TESTE

func _auto_teste() -> void:
	print("[AUTO-TESTE] início GRAND VALLEY")
	await get_tree().create_timer(0.3).timeout
	_gerenciador.atualizar(_jogador.global_position)
	await get_tree().process_frame
	var centro := _gerenciador.regiao_por_nome("Centro")
	var ponte := _gerenciador.regiao_por_nome("Ponte")
	var vila := _gerenciador.regiao_por_nome("Vila")
	print("[AUTO-TESTE] regiões=%d carregadas=%d descarregadas=%d" % [
		_gerenciador.regioes.size(), _gerenciador.carregadas(), _gerenciador.descarregadas()])
	print("[AUTO-TESTE] LOD: centro=%d ponte=%d vila=%d (0 detalhado, 1 simples, 2 descarregado)" % [
		centro.nivel_lod, ponte.nivel_lod, vila.nivel_lod])
	var antigo_centro_nos := centro.contar_nos()
	# Move o jogador para leste e atualiza o streaming.
	_jogador.global_position = Vector3(60, _altura(60, 0) + 1.0, 0)
	_gerenciador.atualizar(_jogador.global_position)
	await get_tree().process_frame
	print("[AUTO-TESTE] após mover para x=60: carregadas=%d cargas=%d descargas=%d" % [
		_gerenciador.carregadas(), _gerenciador.total_carregamentos, _gerenciador.total_descargas])
	print("[AUTO-TESTE] Centro descarregada=%s nós=%d (antes %d) | Floresta lod=%d" % [
		str(not centro.carregada), centro.contar_nos(), antigo_centro_nos,
		_gerenciador.regiao_por_nome("Floresta").nivel_lod])
	# Caminhada no terreno.
	var inicio := _jogador.global_position
	Input.action_press("move_forward")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var distancia := _jogador.global_position.distance_to(inicio)
	print("[AUTO-TESTE] caminhou %.2f m no terreno (y final=%.2f, no chão=%s)" % [
		distancia, _jogador.global_position.y, str((_jogador as CharacterBody3D).is_on_floor())])
	# Volta ao spawn.
	_jogador.global_position = Vector3(0, _altura(0, 0) + 1.2, 0)
	_gerenciador.atualizar(_jogador.global_position)
	await get_tree().process_frame
	print("[AUTO-TESTE] de volta ao spawn: carregadas=%d" % _gerenciador.carregadas())
	# Ambiente: clima, água e efeitos.
	_sistema_ambiente.definir_clima("chuva")
	await get_tree().process_frame
	print("[AUTO-TESTE] clima=%s vento=%.2f chuva=%s partículas=%d neblina=%.2f" % [
		_sistema_ambiente.nome_clima(), _sistema_ambiente.vento, str(_sistema_ambiente.chuva_ativa()),
		_sistema_ambiente.chuva_quantidade(), _sistema_ambiente.ambiente.fog_density])
	_sistema_ambiente.definir_clima("vento")
	_efeitos.poeira(_jogador.global_position + Vector3(1, 0, 0))
	_efeitos.respingo(Vector3(TAMANHO_RIO_X, -1.0, 0))
	_efeitos.folhas(_jogador.global_position + Vector3(-1, 0, 0))
	print("[AUTO-TESTE] efeitos: emitidos=%d ignorados=%d ativos=%d" % [_efeitos.emitidos, _efeitos.ignorados, _efeitos.ativos()])
	print("[AUTO-TESTE] água: anima=%s área=%s velocidade=%.1f" % [
		str(_agua.anima()), str(_agua.area != null), _agua.velocidade()])
	AudioManager.tocar_espacial("madeira", _jogador.global_position, "passos", -10.0)
	print("[AUTO-TESTE] áudio espacial: emissores=%d" % AudioManager.jogadores_espaciais())
	var nos_carregados := 0
	for regiao in _gerenciador.regioes:
		if regiao.carregada:
			nos_carregados += regiao.contar_nos()
	print("[DESEMPENHO] fps=%d frame=%.2f ms | memória=%.1f MB | corpos físicos=%d | nós carregados nas regiões=%d | perfil=%s" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0),
		int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		nos_carregados, SettingsManager.graficos])
	var inicio_medicao := Time.get_ticks_usec()
	for i in 60:
		await get_tree().physics_frame
	var decorrido_ms := (Time.get_ticks_usec() - inicio_medicao) / 1000.0
	print("[DESEMPENHO] 60 frames em %.1f ms → %.2f ms/frame (~%.0f fps de lógica)" % [
		decorrido_ms, decorrido_ms / 60.0, 60000.0 / maxf(decorrido_ms, 0.001)])
	print("[AUTO-TESTE] FIM")
