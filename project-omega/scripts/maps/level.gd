extends Node3D
class_name Level
## Constrói o cenário de cada mapa por código, instancia NPCs/portas e
## conecta o HUD ao jogador. Também expõe o modo --auto-teste (headless).

@export_enum("Test Room", "Medium City") var modo: int = 0

const CONCRETO := Color(0.42, 0.42, 0.45)
const CONCRETO_ESCURO := Color(0.3, 0.3, 0.33)
const METAL := Color(0.25, 0.27, 0.3)
const FERRUGEM := Color(0.45, 0.25, 0.15)
const MADEIRA := Color(0.45, 0.32, 0.18)

var _npcs: Array[Node] = []
var _portas: Array[Porta] = []
var _sol: DirectionalLight3D
var _ambiente: Environment
var _ciclo: CicloDiaNoite
var _cidade: ConstrutorCidade
var _sistema_ambiente: SistemaAmbiente
var _sistema_gore: SistemaGore
var _perfil_stats := {}


func _ready() -> void:
	_criar_ambiente()
	match modo:
		0:
			_construir_test_room()
		_:
			_construir_medium_city()

	var hud := get_node_or_null("HUD")
	var jogador := get_node_or_null("Player")
	if hud != null and jogador != null and hud.has_method("vincular"):
		hud.vincular(jogador)

	# Sistema de gore (impactos, sangue, manchas, detritos e som) da cena.
	_sistema_gore = SistemaGore.new()
	_sistema_gore.name = "SistemaGore"
	add_child(_sistema_gore)
	_sistema_gore.configurar_alvo(jogador as Node3D)

	# Otimização: aplica o perfil gráfico da configuração (e reaplica ao mudar).
	_perfil_stats = PerfilGrafico.aplicar(self, SettingsManager.obter_perfil())
	SettingsManager.configuracoes_mudaram.connect(_reaplicar_perfil)

	if "--auto-teste" in OS.get_cmdline_user_args():
		_auto_teste()


func _reaplicar_perfil() -> void:
	_perfil_stats = PerfilGrafico.aplicar(self, SettingsManager.obter_perfil())


func _criar_ambiente() -> void:
	var sistema := SistemaAmbiente.new()
	sistema.name = "Ambiente"
	add_child(sistema)
	_sistema_ambiente = sistema
	_ambiente = sistema.ambiente
	_sol = sistema.sol
	_ciclo = sistema.ciclo


# --- Test Room (laboratório de simulação) ---------------------------------

var _painel: PainelLaboratorio
var _camera_observacao: Camera3D
var _camera_livre: Camera3D


func _construir_test_room() -> void:
	var c := Node3D.new()
	c.name = "Cenario"
	add_child(c)
	_casca_laboratorio(c)
	_zona_simulacao(c)
	_cabine_observacao(c)
	_equipamentos(c)
	_armazenamento(c)
	_iluminacao_tecnica(c)
	_montar_navegacao(c)
	_popular_laboratorio(c)


## Casca da sala industrial (22 x 7 x 18) com portas e anexos (preservada).
func _casca_laboratorio(c: Node3D) -> void:
	RoomBuilder.caixa_estatica(c, "Piso", Vector3(22, 0.5, 18), Vector3(0, -0.25, 0), CONCRETO)
	RoomBuilder.caixa_estatica(c, "Teto", Vector3(22, 0.5, 18), Vector3(0, 7.25, 0), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(c, "ParedeOeste", Vector3(0.5, 7, 18), Vector3(-11.25, 3.5, 0), CONCRETO)
	RoomBuilder.caixa_estatica(c, "ParedeLeste", Vector3(0.5, 7, 18), Vector3(11.25, 3.5, 0), CONCRETO)
	# Parede sul (z=-9) com vão para a porta 1 (centro x=-4).
	RoomBuilder.caixa_estatica(c, "ParedeSulA", Vector3(5.5, 7, 0.5), Vector3(-8.25, 3.5, -9.25), CONCRETO)
	RoomBuilder.caixa_estatica(c, "ParedeSulB", Vector3(13.5, 7, 0.5), Vector3(4.25, 3.5, -9.25), CONCRETO)
	RoomBuilder.caixa_estatica(c, "ParedeSulLintel", Vector3(3, 4, 0.5), Vector3(-4, 5, -9.25), CONCRETO_ESCURO)
	# Parede norte (z=+9) com vão para a porta 2 (centro x=4).
	RoomBuilder.caixa_estatica(c, "ParedeNorteA", Vector3(13.5, 7, 0.5), Vector3(-4.25, 3.5, 9.25), CONCRETO)
	RoomBuilder.caixa_estatica(c, "ParedeNorteB", Vector3(5.5, 7, 0.5), Vector3(8.25, 3.5, 9.25), CONCRETO)
	RoomBuilder.caixa_estatica(c, "ParedeNorteLintel", Vector3(3, 4, 0.5), Vector3(4, 5, 9.25), CONCRETO_ESCURO)
	_anexo(c, -12.5, -4.0)
	_anexo(c, 12.5, 4.0)
	_portas.append(_criar_porta(c, Vector3(-4, 1.5, -9.25)))
	_portas.append(_criar_porta(c, Vector3(4, 1.5, 9.25)))


## Área de simulação: plataformas, rampa e faixas de perigo.
func _zona_simulacao(c: Node3D) -> void:
	RoomBuilder.caixa_estatica(c, "PlataformaA", Vector3(5, 0.4, 3.5), Vector3(-6, 2, -4), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(c, "PlataformaB", Vector3(4, 0.4, 3), Vector3(6, 1.2, 3), CONCRETO_ESCURO)
	var ang := atan2(2.2, 4.0)
	RoomBuilder.caixa_estatica(c, "Rampa", Vector3(4.9, 0.3, 1.8), Vector3(-1.5, 1.1, -4), CONCRETO_ESCURO, Vector3(0, 0, -ang))
	# Faixas de perigo em volta da área de simulação (visual).
	var amarelo := Color(0.95, 0.75, 0.1)
	RoomBuilder.malha_caixa(c, "FaixaSul", Vector3(14, 0.02, 0.18), Vector3(0, 0.01, -7.2), amarelo)
	RoomBuilder.malha_caixa(c, "FaixaLeste", Vector3(0.18, 0.02, 9), Vector3(7.0, 0.01, -2.7), amarelo)
	RoomBuilder.malha_caixa(c, "FaixaOeste", Vector3(0.18, 0.02, 9), Vector3(-7.0, 0.01, -2.7), amarelo)
	# Alvos de treino.
	for i in 3:
		RoomBuilder.malha_caixa(c, "Alvo%d" % i, Vector3(0.5, 0.5, 0.08), Vector3(-2.0 + i * 2.0, 1.5, -8.6), Color(0.8, 0.2, 0.15))


## Cabine de observação com vidro, mesa e painel de controle.
func _cabine_observacao(c: Node3D) -> void:
	# Cabine a oeste: paredes em L, vidro voltado para a sala.
	RoomBuilder.caixa_estatica(c, "CabineParedeN", Vector3(3.5, 3.2, 0.25), Vector3(-9, 1.6, -2.1), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(c, "CabineParedeS", Vector3(3.5, 3.2, 0.25), Vector3(-9, 1.6, 2.1), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(c, "CabineTeto", Vector3(3.5, 0.25, 4.5), Vector3(-9, 3.3, 0), CONCRETO_ESCURO)
	# Vidro (parede leste da cabine), com vão de entrada ao fundo.
	_vidro(c, Vector3(-7.3, 1.55, -0.5), Vector3(0.08, 3.0, 3.0))
	RoomBuilder.caixa_estatica(c, "MolduraVidroSup", Vector3(0.16, 0.15, 3.4), Vector3(-7.3, 3.1, -0.5), METAL)
	RoomBuilder.caixa_estatica(c, "MolduraVidroInf", Vector3(0.16, 0.15, 3.4), Vector3(-7.3, 0.1, -0.5), METAL)
	RoomBuilder.caixa_estatica(c, "MolduraVidroLat", Vector3(0.16, 3.2, 0.15), Vector3(-7.3, 1.6, -2.2), METAL)
	# Mesa de trabalho dentro da cabine.
	RoomBuilder.caixa_estatica(c, "MesaCabine", Vector3(2.2, 0.12, 0.9), Vector3(-9, 1.0, 0.8), MADEIRA)
	RoomBuilder.malha_caixa(c, "TelaCabine", Vector3(0.9, 0.55, 0.06), Vector3(-9, 1.35, 0.45), Color(0.2, 0.8, 1.0), Vector3(0, 0, 0), true)
	# Câmeras: observação (dentro da cabine) e livre (canto alto).
	_camera_observacao = Camera3D.new()
	_camera_observacao.name = "CameraObservacao"
	_camera_observacao.position = Vector3(-8.6, 2.2, 0.2)
	_camera_observacao.fov = 70
	add_child(_camera_observacao)
	_camera_observacao.look_at(Vector3(2, 1.0, -2))
	_camera_livre = Camera3D.new()
	_camera_livre.name = "CameraLivre"
	_camera_livre.position = Vector3(9, 5.5, 7.5)
	_camera_livre.fov = 60
	add_child(_camera_livre)
	_camera_livre.look_at(Vector3(0, 1, 0))
	# Painel na sala, junto ao vidro.
	_painel = PainelLaboratorio.new()
	_painel.name = "PainelLaboratorio"
	c.add_child(_painel)
	_painel.configurar(c, Vector3(-6.0, 0, 3.0), _camera_observacao, _camera_livre)
	_painel.rotation.y = deg_to_rad(-45)


## Equipamentos: racks de servidores e máquinas com telas emissivas.
func _equipamentos(c: Node3D) -> void:
	for i in 3:
		var x := 8.0 + i * 1.1
		RoomBuilder.caixa_estatica(c, "Rack%d" % i, Vector3(0.9, 2.2, 0.7), Vector3(x, 1.1, -8.4), Color(0.13, 0.14, 0.16))
		RoomBuilder.malha_caixa(c, "RackTela%d" % i, Vector3(0.7, 0.18, 0.02), Vector3(x, 1.6, -8.02), Color(0.2, 0.9, 0.6), Vector3.ZERO, true)
		RoomBuilder.malha_caixa(c, "RackLed%d" % i, Vector3(0.7, 0.05, 0.02), Vector3(x, 1.2, -8.02), Color(1.0, 0.5, 0.1), Vector3.ZERO, true)
	# Bancada de calibração no canto nordeste.
	RoomBuilder.caixa_estatica(c, "Bancada", Vector3(2.6, 0.1, 1.0), Vector3(-8.5, 1.0, 6.5), METAL)
	RoomBuilder.caixa_estatica(c, "BancadaPe1", Vector3(0.1, 1.0, 0.1), Vector3(-9.6, 0.5, 6.1), METAL)
	RoomBuilder.caixa_estatica(c, "BancadaPe2", Vector3(0.1, 1.0, 0.1), Vector3(-7.4, 0.5, 6.9), METAL)


## Armazenamento: prateleiras com caixas na parede leste.
func _armazenamento(c: Node3D) -> void:
	for i in 2:
		var z := 3.0 + i * 3.0
		RoomBuilder.caixa_estatica(c, "Prateleira%d" % i, Vector3(0.7, 2.4, 0.12), Vector3(10.3, 1.2, z - 1.5), METAL)
		RoomBuilder.caixa_estatica(c, "Prateleira%dB" % i, Vector3(0.7, 2.4, 0.12), Vector3(10.3, 1.2, z + 1.5), METAL)
		for nivel in 3:
			RoomBuilder.caixa_estatica(c, "PrateleiraNivel%d_%d" % [i, nivel], Vector3(0.7, 0.08, 3.0), Vector3(10.3, 0.4 + nivel * 0.9, z), METAL)
			RoomBuilder.malha_caixa(c, "CaixaEstoque%d_%d" % [i, nivel], Vector3(0.55, 0.55, 0.7), Vector3(10.3, 0.75 + nivel * 0.9, z - 0.8), MADEIRA)


## Iluminação técnica elegante: neutra principal + acentos ciano e âmbar.
func _iluminacao_tecnica(c: Node3D) -> void:
	RoomBuilder.luminaria(c, Vector3(-6, 6.6, 2), true, 0.8)
	RoomBuilder.luminaria(c, Vector3(6, 6.6, -2), true, 0.8)
	RoomBuilder.luminaria(c, Vector3(0, 6.6, 6), false)
	var luz := OmniLight3D.new()
	luz.name = "LuzPrincipal"
	luz.position = Vector3(0, 5.5, 0)
	luz.light_color = Color(1.0, 0.96, 0.9)
	luz.light_energy = 1.3
	luz.omni_range = 20.0
	luz.shadow_enabled = true
	c.add_child(luz)
	# Fitas de LED (emissivas) no teto e na cabine.
	RoomBuilder.malha_caixa(c, "LedCiano1", Vector3(18, 0.06, 0.06), Vector3(0, 6.5, 0), Color(0.25, 0.85, 1.0), Vector3.ZERO, true)
	RoomBuilder.malha_caixa(c, "LedCiano2", Vector3(0.06, 0.06, 14), Vector3(-6.5, 6.5, 0), Color(0.25, 0.85, 1.0), Vector3.ZERO, true)
	RoomBuilder.malha_caixa(c, "LedAmbar", Vector3(3.2, 0.06, 0.06), Vector3(-9, 3.2, 1.6), Color(1.0, 0.6, 0.15), Vector3.ZERO, true)
	var luz_ciano := OmniLight3D.new()
	luz_ciano.position = Vector3(-8.5, 2.6, -1.0)
	luz_ciano.light_color = Color(0.45, 0.8, 1.0)
	luz_ciano.light_energy = 0.8
	luz_ciano.omni_range = 7.0
	luz_ciano.shadow_enabled = false
	c.add_child(luz_ciano)


## Objetos físicos, portas e NPCs com rotinas (preservado).
func _popular_laboratorio(c: Node3D) -> void:
	RoomBuilder.caixa_fisica(c, "Caixa", Vector3(0.7, 0.7, 0.7), Vector3(2.5, 0.6, 2.5), MADEIRA, 8.0)
	RoomBuilder.barril_fisico(c, Vector3(-2.0, 0.8, 3.0), FERRUGEM)
	var cadeira := RoomBuilder.cadeira_fisica(c, Vector3(3.5, 0.1, -3.0), Color(0.35, 0.25, 0.15))
	RoomBuilder.caixa_fisica(c, "CaixaAlta", Vector3(0.6, 0.6, 0.6), Vector3(-6, 2.6, -4), Color(0.5, 0.35, 0.2), 6.0)

	# NPCs modulares: um passeia, um entra no anexo pela porta, um senta.
	var npc1 := _instanciar_npc(Vector3(2, 0, -2), PI)
	npc1.definir_rotina([
		{"tipo": "caminhar", "destino": Vector3(-6, 0, 3)},
		{"tipo": "permanecer", "area": Vector3(-6, 0, 3), "tempo": 2.0},
		{"tipo": "caminhar", "destino": Vector3(6, 0, 4)},
		{"tipo": "caminhar", "destino": Vector3(0, 0, 0)},
	])
	var npc2 := _instanciar_npc(Vector3(-3, 0, -6), 0.5)
	npc2.definir_rotina([
		{"tipo": "entrar_predio", "porta": _portas[0], "destino": Vector3(-4, 0, -12)},
		{"tipo": "caminhar", "destino": Vector3(-4, 0, -5)},
	])
	var npc3 := _instanciar_npc(Vector3(1, 0, -4), 0.0)
	npc3.definir_rotina([
		{"tipo": "usar_mobilia", "movel": cadeira, "tempo": 3.0},
		{"tipo": "caminhar", "destino": Vector3(-2, 0, 0)},
	])


## Vidro transparente estático (malha + colisão).
func _vidro(pai: Node3D, pos: Vector3, tamanho: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Vidro"
	corpo.position = pos
	corpo.collision_layer = RoomBuilder.CAMADA_MUNDO
	corpo.collision_mask = 0
	pai.add_child(corpo)
	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.78, 0.88, 0.28)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05
	material.metallic = 0.2
	mesh.material = material
	malha.mesh = mesh
	corpo.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	col.shape = forma
	corpo.add_child(col)


## Corredor fechado atrás de uma porta (z_centro negativo = sul).
func _anexo(pai: Node3D, z_centro: float, x_centro: float) -> void:
	var dir_z := -1.0 if z_centro < 0 else 1.0
	var prof := 6.0
	RoomBuilder.caixa_estatica(pai, "AnexoPiso", Vector3(6, 0.5, prof), Vector3(x_centro, -0.25, z_centro), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(pai, "AnexoTeto", Vector3(6, 0.5, prof), Vector3(x_centro, 4.25, z_centro), CONCRETO_ESCURO)
	RoomBuilder.caixa_estatica(pai, "AnexoParedeL", Vector3(0.5, 4, prof), Vector3(x_centro - 3.25, 2, z_centro), CONCRETO)
	RoomBuilder.caixa_estatica(pai, "AnexoParedeR", Vector3(0.5, 4, prof), Vector3(x_centro + 3.25, 2, z_centro), CONCRETO)
	RoomBuilder.caixa_estatica(pai, "AnexoFundo", Vector3(6, 4, 0.5), Vector3(x_centro, 2, z_centro + dir_z * prof * 0.5), CONCRETO)


func _criar_porta(pai: Node3D, pos: Vector3) -> Porta:
	var p := Porta.new()
	p.position = pos
	# O Test Room usa a porta deslizante (comportamento original preservado).
	p.tipo = Porta.Tipo.GARAGEM
	pai.add_child(p)
	return p


# --- Medium City ----------------------------------------------------------

func _construir_medium_city() -> void:
	var c := Node3D.new()
	c.name = "Cenario"
	add_child(c)
	var cidade := ConstrutorCidade.new()
	cidade.construir(c)
	_cidade = cidade
	_ciclo.registrar_luzes(cidade.luzes)
	# Luzes dos veículos acendem à noite (ciclo universal).
	_ciclo.mudou_periodo.connect(func(noite: bool) -> void:
		for carro in cidade.carros_estacionados:
			carro.definir_farois(noite))
	_montar_navegacao(c)

	# Pedestres com rotinas pelas calçadas.
	var pontos := [
		[Vector3(-8, 0.15, -6), Vector3(-8, 0.15, 20)],
		[Vector3(8, 0.15, 18), Vector3(8, 0.15, -10)],
		[Vector3(-20, 0.15, 8), Vector3(20, 0.15, 8)],
		[Vector3(-6, 0.15, -30), Vector3(6, 0.15, -30)],
		[Vector3(20, 0.15, -8), Vector3(-14, 0.15, -8)],
		[Vector3(30, 0.15, 8), Vector3(30, 0.15, -10)],
	]
	for i in pontos.size():
		var npc := _instanciar_npc(pontos[i][0], 0.0)
		npc.definir_rotina([
			{"tipo": "caminhar", "destino": pontos[i][1]},
			{"tipo": "permanecer", "area": pontos[i][1], "tempo": 2.0},
			{"tipo": "caminhar", "destino": pontos[i][0]},
			{"tipo": "permanecer", "area": pontos[i][0], "tempo": 2.0},
		])


func _poste(pai: Node3D, pos: Vector3) -> void:
	RoomBuilder.caixa_estatica(pai, "PosteBase", Vector3(0.5, 0.3, 0.5), pos + Vector3(0, 0.15, 0), Color(0.2, 0.2, 0.22))
	RoomBuilder.caixa_estatica(pai, "Poste", Vector3(0.12, 4.2, 0.12), pos + Vector3(0, 2.1, 0), Color(0.2, 0.2, 0.22))
	RoomBuilder.malha_caixa(pai, "Lampada", Vector3(0.5, 0.12, 0.5), pos + Vector3(0, 4.2, 0), Color(1, 0.9, 0.6), Vector3.ZERO, true)
	var luz := OmniLight3D.new()
	luz.position = pos + Vector3(0, 4.0, 0)
	luz.light_color = Color(1, 0.85, 0.6)
	luz.light_energy = 1.2
	luz.omni_range = 9.0
	luz.shadow_enabled = false
	pai.add_child(luz)


# --- NPCs -----------------------------------------------------------------

func _instanciar_npc(pos: Vector3, rot_y := 0.0) -> NPCOmega:
	var npc := NPCOmega.new()
	npc.position = pos
	npc.rotation.y = rot_y
	add_child(npc)
	_npcs.append(npc)
	return npc


# --- Navegação --------------------------------------------------------------

## Assa o navmesh do cenário e cria o NavigationRegion3D (sincroniza o mapa).
func _montar_navegacao(cenario: Node3D) -> NavigationRegion3D:
	cenario.add_to_group("navegavel")
	var nav := NavigationMesh.new()
	nav.cell_size = 0.25
	# Valores múltiplos exatos dos voxels (evita avisos de precisão da engine).
	nav.agent_radius = 0.5
	nav.agent_height = 1.75
	nav.agent_max_climb = 0.25
	nav.set("geometry_parsed_geometry_type", NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS)
	nav.set("geometry_source_geometry_mode", NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN)
	nav.set("geometry_source_group_name", "navegavel")
	var fonte := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, fonte, self)
	NavigationServer3D.bake_from_source_geometry_data(nav, fonte)
	var mapa := get_world_3d().navigation_map
	NavigationServer3D.map_set_use_async_iterations(mapa, false)
	var regiao := NavigationRegion3D.new()
	regiao.name = "RegiaoNav"
	regiao.navigation_mesh = nav
	add_child(regiao)
	for r in NavigationServer3D.map_get_regions(mapa):
		NavigationServer3D.region_set_use_async_iterations(r, false)
	NavigationServer3D.map_force_update(mapa)
	return regiao


# --- Teste automatizado (headless) ---------------------------------------

func _auto_teste() -> void:
	print("[AUTO-TESTE] início (mapa modo %d)" % modo)
	var jogador := get_node_or_null("Player")
	await get_tree().create_timer(0.3).timeout
	if not _portas.is_empty():
		_portas[0].alternar()
		print("[AUTO-TESTE] porta alternada -> aberta=%s" % str(_portas[0].aberta))
	await get_tree().create_timer(0.4).timeout
	if not _npcs.is_empty():
		_npcs[0].alternar_ragdoll()
		print("[AUTO-TESTE] ragdoll ligado")
	await get_tree().create_timer(0.8).timeout
	if jogador != null and not _npcs.is_empty():
		jogador.mirar_em(_npcs[0].global_position + Vector3(0, 1.2, 0))
		jogador.disparar_teste()
		print("[AUTO-TESTE] tiro disparado")
	await get_tree().create_timer(0.6).timeout
	if not _npcs.is_empty():
		_npcs[0].levantar()
		print("[AUTO-TESTE] levantou")
		_npcs[0].alternar_ragdoll()
		print("[AUTO-TESTE] ragdoll de novo")
	await get_tree().create_timer(0.3).timeout
	if modo == 0:
		await _auto_teste_laboratorio()
	else:
		await _auto_teste_cidade()
	if jogador != null:
		await _auto_teste_caminhada(jogador)
	# Fluxo de pausa (UIManager + GameManager).
	GameManager.pausar()
	await get_tree().create_timer(0.3).timeout
	print("[AUTO-TESTE] pausado, overlay=%s" % str(UIManager.tem_overlay()))
	GameManager.retomar()
	await get_tree().create_timer(0.2).timeout
	print("[AUTO-TESTE] retomado, overlay=%s" % str(UIManager.tem_overlay()))
	_imprimir_desempenho()
	await _medir_tempo_por_frame(60)
	print("[AUTO-TESTE] FIM")


## Imprime métricas reais de desempenho (otimização da ETAPA 10).
func _imprimir_desempenho() -> Dictionary:
	var dados := {
		"frame_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fisica_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"memoria_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"corpos_fisicos": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"pares": int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		"npcs": get_tree().get_nodes_in_group("npcs").size(),
		"objetos_cena": get_tree().get_nodes_in_group("objetos").size(),
		"particulas": DebugManager.contar_particulas(get_tree().current_scene),
	}
	print("[DESEMPENHO] frame=%.2f ms (física %.2f ms) | memória=%.1f MB | objetos=%d nós=%d" % [
		float(dados["frame_ms"]), float(dados["fisica_ms"]), float(dados["memoria_mb"]),
		int(dados["objetos"]), int(dados["nos"])])
	print("[DESEMPENHO] corpos físicos=%d pares=%d | npcs=%d objetos=%d partículas=%d | perfil=%s (%s)" % [
		int(dados["corpos_fisicos"]), int(dados["pares"]), int(dados["npcs"]), int(dados["objetos_cena"]),
		int(dados["particulas"]), SettingsManager.graficos, str(_perfil_stats)])
	return dados


## Mede o custo real por frame com o relógio (o FPS da engine não é confiável
## em headless): roda N frames e calcula ms/frame.
func _medir_tempo_por_frame(frames := 60) -> Dictionary:
	var inicio := Time.get_ticks_usec()
	for i in frames:
		await get_tree().physics_frame
	var decorrido_ms := (Time.get_ticks_usec() - inicio) / 1000.0
	var por_frame := decorrido_ms / maxf(float(frames), 1.0)
	print("[DESEMPENHO] %d frames em %.1f ms → %.2f ms/frame (~%.0f fps de lógica)" % [
		frames, decorrido_ms, por_frame, 1000.0 / maxf(por_frame, 0.001)])
	return {"total_ms": decorrido_ms, "ms_por_frame": por_frame}


## Caminhada real: pressiona o comando de andar e mede o deslocamento.
func _auto_teste_caminhada(jogador: Node3D) -> void:
	var inicio := jogador.global_position
	jogador.rotation.y = 0.0
	Input.action_press("move_forward")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var distancia := jogador.global_position.distance_to(inicio)
	var no_chao := (jogador as CharacterBody3D).is_on_floor()
	print("[AUTO-TESTE] caminhou %.2f m (no chão=%s, y=%.2f)" % [distancia, str(no_chao), jogador.global_position.y])
	if distancia < 1.0 or not no_chao:
		push_error("[AUTO-TESTE] FALHA na caminhada (distância %.2f)" % distancia)


func _auto_teste_laboratorio() -> void:
	print("[AUTO-TESTE] laboratório: painel presente=%s" % str(_painel != null))
	if _painel == null:
		return
	var p := _painel
	p.abrir_painel()
	var h := p.criar_personagem()
	print("[AUTO-TESTE] personagem criado=%s" % str(h != null))
	p.testar_animacao("correr")
	await get_tree().create_timer(0.3).timeout
	print("[AUTO-TESTE] animação=%s (estado=%s)" % [p.animacao_atual, h.estado_atual() if h != null else "?"])
	var npc := p.criar_npc()
	print("[AUTO-TESTE] npc criado=%s" % str(npc != null))
	var objeto := p.criar_objeto("barril")
	print("[AUTO-TESTE] objeto criado=%s" % str(objeto != null))
	var cam := p.alternar_camera()
	print("[AUTO-TESTE] câmera=%d (observação=%s)" % [cam, str(_camera_observacao.current)])
	p.alternar_camera()
	p.definir_parametro("velocidade_animacao", 1.5)
	print("[AUTO-TESTE] parâmetros=%s" % str(p.parametros))
	p.trocar_modelo()
	p.reiniciar_estados()
	p.alternar_simulacao_fisica()
	await get_tree().create_timer(0.5).timeout
	p.alternar_simulacao_fisica()
	await get_tree().create_timer(0.5).timeout
	p.remover_personagem()
	p.remover_npc()
	p.remover_objeto()
	p.limpar_sala()
	p.fechar_painel()
	print("[AUTO-TESTE] laboratório limpo: personagem=%s npc=%s objeto=%s ações=%d" % [
		str(p.personagem != null), str(p.npc_extra != null), str(p.objeto_extra != null), p.historico.size()])


func _auto_teste_cidade() -> void:
	print("[AUTO-TESTE] cidade: npcs=%d semáforos=%d interiores=%d carros estacionados=%d luzes=%d" % [
		_npcs.size(), _cidade.semaforos.size(), _cidade.interiores.size(),
		_cidade.carros_estacionados.size(), _cidade.luzes.size()])
	if _ciclo != null:
		_ciclo.definir_hora(12.0)
		print("[AUTO-TESTE] meio-dia: energia do sol=%.2f (dia=%s)" % [_sol.light_energy, str(_ciclo.eh_dia())])
		_ciclo.definir_hora(23.0)
		var acesas := 0
		for luz in _cidade.luzes:
			if luz is Light3D and (luz as Light3D).visible:
				acesas += 1
		print("[AUTO-TESTE] noite: energia do sol=%.2f (dia=%s), %d/%d luzes acesas, faróis do carro=%s" % [
			_sol.light_energy, str(_ciclo.eh_dia()), acesas, _cidade.luzes.size(),
			str(_cidade.carros_estacionados[0].farois_ligados if not _cidade.carros_estacionados.is_empty() else false)])
		_ciclo.definir_hora(10.0)
	if _sistema_ambiente != null:
		_sistema_ambiente.definir_clima("chuva")
		await get_tree().process_frame
		print("[AUTO-TESTE] clima da cidade: %s (chuva=%s, partículas=%d, neblina=%.2f)" % [
			_sistema_ambiente.nome_clima(), str(_sistema_ambiente.chuva_ativa()),
			_sistema_ambiente.chuva_quantidade(), _sistema_ambiente.ambiente.fog_density])
		_sistema_ambiente.definir_clima("limpo")
	var antes := String(_cidade.semaforos[0].estado_luz) if not _cidade.semaforos.is_empty() else "?"
	await get_tree().create_timer(5.0).timeout
	var depois := String(_cidade.semaforos[0].estado_luz) if not _cidade.semaforos.is_empty() else "?"
	print("[AUTO-TESTE] semáforo: %s -> %s" % [antes, depois])
	var interior_ok := true
	for interior in _cidade.interiores:
		if interior.get_child_count() < 6:
			interior_ok = false
	print("[AUTO-TESTE] interior com mobília=%s" % str(interior_ok))

