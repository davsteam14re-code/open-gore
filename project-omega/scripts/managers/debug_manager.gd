extends Node
## DebugManager (autoload)
## Logs padronizados e painel de diagnóstico (F1) da ETAPA 10: FPS, tempo de
## frame, memória, corpos físicos, partículas, NPCs, objetos, erros/avisos e
## visualizadores opcionais (colisão, navegação, articulações, áreas de
## interação) - todos desativáveis.
## Nunca deve derrubar o jogo por causa de um detalhe de debug.

var overlay_ativo := false
var contador_avisos := 0
var contador_erros := 0

## Visualizadores opcionais.
var visualizar_colisao := false
var visualizar_navegacao := false
var visualizar_articulacoes := false
var visualizar_interacoes := false

var _camada: CanvasLayer
var _painel: PanelContainer
var _rotulo: Label
var _caixas := {}
var _desenho: Node3D
var _malha_debug: MeshInstance3D
var _im: ImmediateMesh
var _material: StandardMaterial3D
var _tempo := 0.0
var _estatisticas := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camada = CanvasLayer.new()
	_camada.layer = 200
	add_child(_camada)
	_criar_painel()


func _criar_painel() -> void:
	_painel = PanelContainer.new()
	_painel.position = Vector2(10, 8)
	_painel.custom_minimum_size = Vector2(380, 0)
	_painel.visible = false
	_camada.add_child(_painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 4)
	_painel.add_child(caixa)
	var titulo := Label.new()
	titulo.text = "DIAGNÓSTICO  ·  F1 fecha"
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	caixa.add_child(titulo)
	_rotulo = Label.new()
	_rotulo.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6))
	_rotulo.add_theme_font_size_override("font_size", 13)
	caixa.add_child(_rotulo)
	var separador := HSeparator.new()
	caixa.add_child(separador)
	var titulo2 := Label.new()
	titulo2.text = "Visualizadores"
	titulo2.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	caixa.add_child(titulo2)
	for dado in [["colisao", "Colisão"], ["navegacao", "Navegação"], ["articulacoes", "Articulações"], ["interacoes", "Áreas de interação"]]:
		var caixa_botao := CheckBox.new()
		caixa_botao.text = String(dado[1])
		caixa_botao.toggled.connect(func(ativo: bool) -> void: alternar_visualizador(String(dado[0]), ativo))
		caixa.add_child(caixa_botao)
		_caixas[String(dado[0])] = caixa_botao


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("editor"):
		alternar_overlay()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not overlay_ativo:
		return
	_tempo += delta
	if _tempo >= 0.2:
		_tempo = 0.0
		_estatisticas = _medir()
		if _rotulo != null:
			_rotulo.text = _texto_estatisticas(_estatisticas)
	_atualizar_visualizadores()


func _medir() -> Dictionary:
	var cena := get_tree().current_scene
	return {
		"fps": Engine.get_frames_per_second(),
		"frame_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fisica_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"memoria_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"corpos_fisicos": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"pares_colisao": int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		"npcs": get_tree().get_nodes_in_group("npcs").size(),
		"objetos_cena": get_tree().get_nodes_in_group("objetos").size(),
		"particulas": _contar_particulas(cena),
		"erros": contador_erros,
		"avisos": contador_avisos,
	}


func _texto_estatisticas(e: Dictionary) -> String:
	return "\n".join([
		"FPS: %d   frame: %.2f ms (física %.2f ms)" % [int(e["fps"]), float(e["frame_ms"]), float(e["fisica_ms"])],
		"Memória: %.1f MB   objetos: %d   nós: %d" % [float(e["memoria_mb"]), int(e["objetos"]), int(e["nos"])],
		"Corpos físicos: %d   pares de colisão: %d" % [int(e["corpos_fisicos"]), int(e["pares_colisao"])],
		"NPCs: %d   objetos de cena: %d   partículas: %d" % [int(e["npcs"]), int(e["objetos_cena"]), int(e["particulas"])],
		"Erros: %d   avisos: %d" % [int(e["erros"]), int(e["avisos"])],
	])


## Estatísticas atuais (atualizadas a cada 0,2 s com o painel aberto).
func estatisticas() -> Dictionary:
	if _estatisticas.is_empty():
		_estatisticas = _medir()
	return _estatisticas


func _contar_particulas(no: Node) -> int:
	if no == null:
		return 0
	var total := 1 if (no is CPUParticles3D or no is GPUParticles3D) else 0
	for filho in no.get_children():
		total += _contar_particulas(filho)
	return total


## Contagem pública de partículas numa subárvore (usada pelos mapas/testes).
func contar_particulas(no: Node) -> int:
	return _contar_particulas(no)


# ============================================================== VISUALIZADORES

func alternar_visualizador(nome: String, ativo: bool) -> void:
	match nome:
		"colisao":
			visualizar_colisao = ativo
		"navegacao":
			visualizar_navegacao = ativo
		"articulacoes":
			visualizar_articulacoes = ativo
		"interacoes":
			visualizar_interacoes = ativo
	if _caixas.has(nome) and (_caixas[nome] as CheckBox).button_pressed != ativo:
		(_caixas[nome] as CheckBox).set_pressed_no_signal(ativo)
	_atualizar_visualizadores()


func _atualizar_visualizadores() -> void:
	get_tree().debug_collisions_hint = visualizar_colisao
	get_tree().debug_navigation_hint = visualizar_navegacao
	var precisa := visualizar_articulacoes or visualizar_interacoes
	if precisa and (_desenho == null or not is_instance_valid(_desenho) or not _desenho.is_inside_tree()):
		_criar_desenho()
	if _desenho == null or not is_instance_valid(_desenho):
		return
	_desenho.visible = precisa
	if precisa:
		_redesenhar()


func _criar_desenho() -> void:
	_desenho = Node3D.new()
	_desenho.name = "DesenhoDebug"
	_malha_debug = MeshInstance3D.new()
	_im = ImmediateMesh.new()
	_malha_debug.mesh = _im
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.no_depth_test = false
	_malha_debug.material_override = _material
	_desenho.add_child(_malha_debug)
	var cena := get_tree().current_scene
	if cena != null:
		cena.add_child(_desenho)


func _redesenhar() -> void:
	if _im == null:
		return
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	var cena := get_tree().current_scene
	if cena == null:
		_im.surface_end()
		return
	if visualizar_articulacoes:
		_desenhar_articulacoes(cena)
	if visualizar_interacoes:
		_desenhar_interacoes(cena)
	_im.surface_end()


func _desenhar_articulacoes(raiz: Node) -> void:
	var corpos := {}
	_coletar_corpos_fisicos(raiz, corpos)
	for nome in corpos:
		var pb: PhysicalBone3D = corpos[nome]
		var esqueleto := pb.get_parent().get_parent() as Skeleton3D
		if esqueleto == null:
			continue
		var idx := esqueleto.find_bone(String(pb.bone_name))
		idx = esqueleto.get_bone_parent(idx)
		while idx >= 0:
			var nome_pai := String(esqueleto.get_bone_name(idx))
			if corpos.has(nome_pai):
				_linha(pb.global_position, (corpos[nome_pai] as PhysicalBone3D).global_position, Color(1.0, 0.35, 0.2))
				break
			idx = esqueleto.get_bone_parent(idx)


func _coletar_corpos_fisicos(no: Node, corpos: Dictionary) -> void:
	if no is PhysicalBone3D:
		corpos[String((no as PhysicalBone3D).bone_name)] = no
	for filho in no.get_children():
		_coletar_corpos_fisicos(filho, corpos)


func _desenhar_interacoes(raiz: Node) -> void:
	if raiz == null:
		return
	for filho in raiz.get_children():
		if filho is InteracaoUniversal:
			var comp := filho as InteracaoUniversal
			if comp.dono != null and is_instance_valid(comp.dono):
				_circulo(comp.dono.global_position, comp.alcance, Color(0.3, 0.7, 1.0))
		_desenhar_interacoes(filho)


func _linha(a: Vector3, b: Vector3, cor: Color) -> void:
	_im.surface_set_color(cor)
	_im.surface_add_vertex(a)
	_im.surface_set_color(cor)
	_im.surface_add_vertex(b)


func _circulo(centro: Vector3, raio: float, cor: Color) -> void:
	var segmentos := 24
	var anterior := centro + Vector3(raio, 0, 0)
	for i in range(1, segmentos + 1):
		var ang := TAU * float(i) / segmentos
		var atual := centro + Vector3(cos(ang) * raio, 0.02, sin(ang) * raio)
		_linha(anterior, atual, cor)
		anterior = atual


# ============================================================== OVERLAY

func alternar_overlay() -> void:
	overlay_ativo = not overlay_ativo
	if _painel != null:
		_painel.visible = overlay_ativo
	if overlay_ativo:
		_atualizar_visualizadores()


func info(msg: String) -> void:
	print("[INFO] ", msg)


func aviso(msg: String) -> void:
	contador_avisos += 1
	push_warning(msg)
	print("[AVISO] ", msg)


func erro(msg: String) -> void:
	contador_erros += 1
	push_error(msg)
	printerr("[ERRO] ", msg)

