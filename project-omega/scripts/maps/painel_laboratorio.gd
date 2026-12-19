class_name PainelLaboratorio
extends Node3D
## Painel de controle do laboratório (Test Room): console 3D interativo que abre
## um painel de UI para criar/remover personagens, NPCs e objetos, testar
## animações, ativar a simulação física, reiniciar estados, alternar câmeras,
## ajustar parâmetros, limpar a sala e trocar modelos.
##
## A API pública (métodos) é usada tanto pelos botões quanto pelos testes
## headless; `historico` registra cada ação executada.

signal acao_realizada(nome: String)

const MODELOS := ["idle", "andar", "correr", "agachar"]
const APARENCIAS := [
	{"superior": Color(0.2, 0.45, 0.7), "inferior": Color(0.2, 0.2, 0.25)},
	{"superior": Color(0.6, 0.2, 0.2), "inferior": Color(0.25, 0.3, 0.2)},
	{"superior": Color(0.2, 0.5, 0.3), "inferior": Color(0.3, 0.25, 0.2)},
]

var laboratorio: Node3D = null
var interacao: InteracaoUniversal
var aberto := false

var personagem: Humanoide = null
var npc_extra: NPCOmega = null
var objeto_extra: ObjetoFisico = null
var camera_observacao: Camera3D = null
var camera_livre: Camera3D = null
var camera_atual := 0  # 0 jogador, 1 observação, 2 livre
var parametros := {"gravidade": 9.8, "velocidade_animacao": 1.0}
var modelo_atual := 0
var animacao_atual := "idle"
var simulacao_fisica := false
var historico: Array = []

var _tela: MeshInstance3D
var _ui: CanvasLayer
var _caixa_botoes: VBoxContainer
var _rotulo_estado: Label
var _ponto_personagem := Vector3(-8, 0, -6)
var _ponto_npc := Vector3(4, 0, -6)
var _ponto_objeto := Vector3(4, 0.6, -2)


func configurar(lab: Node3D, posicao: Vector3, camera_obs: Camera3D, camera_livre_ref: Camera3D) -> void:
	laboratorio = lab
	position = posicao
	camera_observacao = camera_obs
	camera_livre = camera_livre_ref
	_construir_console()
	_construir_ui()


func _construir_console() -> void:
	var base := MeshInstance3D.new()
	base.name = "Console"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.6, 0.9, 0.8)
	mesh.material = RoomBuilder.material(Color(0.16, 0.17, 0.2), 0.5, 0.5)
	base.mesh = mesh
	base.position = Vector3(0, 0.45, 0)
	add_child(base)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.6, 0.9, 0.8)
	col.shape = forma
	col.position = Vector3(0, 0.45, 0)
	# Colisão precisa de um corpo físico como pai direto (para o raio do jogador).
	var corpo := StaticBody3D.new()
	corpo.name = "CorpoSolido"
	corpo.collision_layer = RoomBuilder.CAMADA_OBJETOS
	corpo.collision_mask = 0
	add_child(corpo)
	corpo.add_child(col)
	_tela = MeshInstance3D.new()
	_tela.name = "Tela"
	var tela_mesh := BoxMesh.new()
	tela_mesh.size = Vector3(1.4, 0.7, 0.05)
	_tela.mesh = tela_mesh
	_tela.position = Vector3(0, 0.95, -0.2)
	_tela.rotation_degrees = Vector3(-35, 0, 0)
	_tela.material_override = RoomBuilder.material_emissivo(Color(0.2, 0.75, 0.95), 0.8)
	add_child(_tela)
	interacao = InteracaoUniversal.new()
	interacao.name = "Interacao"
	add_child(interacao)
	interacao.configurar(self, "painel_lab", "Painel do Laboratório",
		[InteracaoUniversal.Acao.USAR, InteracaoUniversal.Acao.EXAMINAR], "pronto")
	interacao.som_padrao = "metal"
	interacao.interagiu.connect(_ao_interagir)


func _ao_interagir(acao: int, _dono: Node, _interator: Node) -> void:
	if acao == InteracaoUniversal.Acao.USAR:
		alternar_painel()


func interagir(jogador: Node3D = null) -> bool:
	return interacao.executar(jogador)


## Texto do HUD para a interação disponível.
func descricao_interacao() -> String:
	return "[E] Usar · Painel do Laboratório"


# ============================================================== UI

func _construir_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "UI"
	_ui.visible = false
	add_child(_ui)
	var painel := PanelContainer.new()
	painel.anchor_left = 0.5
	painel.anchor_right = 1.0
	painel.anchor_bottom = 1.0
	painel.offset_left = -8
	painel.offset_top = 12
	painel.offset_right = -12
	painel.offset_bottom = -12
	_ui.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_top", 10)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_bottom", 10)
	painel.add_child(margem)
	_caixa_botoes = VBoxContainer.new()
	_caixa_botoes.add_theme_constant_override("separation", 5)
	margem.add_child(_caixa_botoes)
	var titulo := Label.new()
	titulo.text = "CONTROLE DO LABORATÓRIO"
	titulo.add_theme_font_size_override("font_size", 20)
	_caixa_botoes.add_child(titulo)
	_rotulo_estado = Label.new()
	_rotulo_estado.text = ""
	_rotulo_estado.modulate = Color(0.7, 0.85, 1.0)
	_caixa_botoes.add_child(_rotulo_estado)

	for dado in [
		["Criar personagem", criar_personagem], ["Remover personagem", remover_personagem],
		["Criar NPC", criar_npc], ["Remover NPC", remover_npc],
		["Criar objeto", criar_objeto], ["Remover objeto", remover_objeto],
		["Testar próxima animação", _botao_animacao],
		["Ativar/desativar simulação física", alternar_simulacao_fisica],
		["Reiniciar estados", reiniciar_estados],
		["Alternar câmera", alternar_camera],
		["Gravidade -", _menos_gravidade], ["Gravidade +", _mais_gravidade],
		["Velocidade da animação -", _menos_velocidade], ["Velocidade da animação +", _mais_velocidade],
		["Trocar modelo", trocar_modelo],
		["Limpar sala", limpar_sala],
		["Fechar painel", fechar_painel],
	]:
		var botao := Button.new()
		botao.text = String(dado[0])
		botao.pressed.connect(dado[1])
		_caixa_botoes.add_child(botao)
	_atualizar_rotulo()


func alternar_painel() -> void:
	if aberto:
		fechar_painel()
	else:
		abrir_painel()


func abrir_painel() -> void:
	aberto = true
	_ui.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_atualizar_rotulo()


func fechar_painel() -> void:
	aberto = false
	_ui.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _atualizar_rotulo() -> void:
	if _rotulo_estado == null:
		return
	_rotulo_estado.text = "personagem=%s npc=%s objeto=%s anim=%s físico=%s câmera=%d grav=%.1f vel=%.1f" % [
		"sim" if personagem != null else "não", "sim" if npc_extra != null else "não",
		"sim" if objeto_extra != null else "não", animacao_atual, simulacao_fisica,
		camera_atual, parametros["gravidade"], parametros["velocidade_animacao"]]


func _registrar(nome: String) -> void:
	historico.append(nome)
	acao_realizada.emit(nome)
	_atualizar_rotulo()


# ============================================================== AÇÕES

func _lab() -> Node:
	return laboratorio.get_parent() if laboratorio != null and laboratorio.get_parent() != null else laboratorio


func criar_personagem() -> Humanoide:
	if personagem != null:
		return personagem
	personagem = Humanoide.new()
	personagem.name = "PersonagemPainel"
	personagem.position = _ponto_personagem
	laboratorio.add_child(personagem)
	var traje := GerenciadorTraje.new()
	traje.name = "Traje"
	personagem.add_child(traje)
	traje.setup(personagem)
	_aplicar_aparencia(traje)
	personagem.definir_estado(animacao_atual)
	_registrar("criar_personagem")
	return personagem


func remover_personagem() -> void:
	if personagem == null:
		return
	if simulacao_fisica:
		simulacao_fisica = false
	personagem.queue_free()
	personagem = null
	_registrar("remover_personagem")


func criar_npc() -> NPCOmega:
	if npc_extra != null:
		return npc_extra
	npc_extra = NPCOmega.new()
	npc_extra.name = "NPCPainel"
	npc_extra.position = _ponto_npc
	laboratorio.add_child(npc_extra)
	npc_extra.definir_rotina([
		{"tipo": "caminhar", "destino": Vector3(0, 0, -6)},
		{"tipo": "caminhar", "destino": Vector3(4, 0, -6)},
	])
	_registrar("criar_npc")
	return npc_extra


func remover_npc() -> void:
	if npc_extra == null:
		return
	npc_extra.queue_free()
	npc_extra = null
	_registrar("remover_npc")


func criar_objeto(id := "barril") -> ObjetoFisico:
	if objeto_extra != null:
		remover_objeto()
	var no := BibliotecaObjetos.criar(id)
	if no == null or not (no is ObjetoFisico):
		return null
	objeto_extra = no as ObjetoFisico
	objeto_extra.position = _ponto_objeto
	laboratorio.add_child(objeto_extra)
	_registrar("criar_objeto:" + id)
	return objeto_extra


func remover_objeto() -> void:
	if objeto_extra == null:
		return
	objeto_extra.queue_free()
	objeto_extra = null
	_registrar("remover_objeto")


func testar_animacao(nome: String) -> void:
	animacao_atual = nome
	if personagem != null:
		personagem.definir_estado(nome)
	_registrar("testar_animacao:" + nome)


func _botao_animacao() -> void:
	var indice := MODELOS.find(animacao_atual)
	testar_animacao(String(MODELOS[(indice + 1) % MODELOS.size()]))


## Ativa/desativa o ragdoll do personagem do painel.
func alternar_simulacao_fisica() -> bool:
	if personagem == null:
		criar_personagem()
	var f := personagem.obter_fisica()
	if simulacao_fisica:
		if f.estado != FisicaHumanoide.Estado.ANIMACAO:
			f.encerrar_ragdoll()
		simulacao_fisica = false
	else:
		if f.iniciar_ragdoll(false):
			f.empurrar(Vector3(0, 40, 20), "chest")
		simulacao_fisica = true
	_registrar("simulacao_fisica:" + str(simulacao_fisica))
	return simulacao_fisica


## Reinicia todos os estados do laboratório (poses, rotinas e objetos).
func reiniciar_estados() -> void:
	if personagem != null:
		var f := personagem.obter_fisica()
		if f.estado != FisicaHumanoide.Estado.ANIMACAO:
			f.encerrar_ragdoll()
		simulacao_fisica = false
		personagem.definir_estado("idle")
		animacao_atual = "idle"
	if npc_extra != null:
		npc_extra.definir_rotina([
			{"tipo": "caminhar", "destino": Vector3(0, 0, -6)},
			{"tipo": "caminhar", "destino": Vector3(4, 0, -6)},
		])
	if objeto_extra != null:
		objeto_extra.global_position = _ponto_objeto
		objeto_extra.linear_velocity = Vector3.ZERO
		objeto_extra.angular_velocity = Vector3.ZERO
	_registrar("reiniciar_estados")


## Alterna a câmera: jogador -> observação -> livre -> jogador.
func alternar_camera() -> int:
	camera_atual = (camera_atual + 1) % 3
	var jogador := get_tree().get_first_node_in_group("player") as Node
	match camera_atual:
		0:
			if camera_observacao != null:
				camera_observacao.current = false
			if camera_livre != null:
				camera_livre.current = false
			if jogador != null:
				var cam: Variant = jogador.get("_camera")
				if cam is Camera3D:
					(cam as Camera3D).current = true
		1:
			if camera_observacao != null:
				camera_observacao.current = true
		2:
			if camera_livre != null:
				camera_livre.current = true
	_registrar("alternar_camera:%d" % camera_atual)
	return camera_atual


func definir_parametro(nome: String, valor: float) -> void:
	parametros[nome] = valor
	if nome == "gravidade":
		var espaco := get_world_3d().space
		PhysicsServer3D.area_set_param(espaco, PhysicsServer3D.AREA_PARAM_GRAVITY, valor)
	elif nome == "velocidade_animacao" and personagem != null:
		personagem.animador.speed_scale = valor
	_registrar("parametro:%s=%.1f" % [nome, valor])


func _menos_gravidade() -> void:
	definir_parametro("gravidade", maxf(1.0, float(parametros["gravidade"]) - 2.0))


func _mais_gravidade() -> void:
	definir_parametro("gravidade", float(parametros["gravidade"]) + 2.0)


func _menos_velocidade() -> void:
	definir_parametro("velocidade_animacao", maxf(0.2, float(parametros["velocidade_animacao"]) - 0.2))


func _mais_velocidade() -> void:
	definir_parametro("velocidade_animacao", float(parametros["velocidade_animacao"]) + 0.2)


## Troca a aparência do personagem (modelo de traje).
func trocar_modelo() -> void:
	if personagem == null:
		criar_personagem()
	modelo_atual = (modelo_atual + 1) % APARENCIAS.size()
	for filho in personagem.get_children():
		if filho is GerenciadorTraje:
			_aplicar_aparencia(filho)
	_registrar("trocar_modelo:%d" % modelo_atual)


func _aplicar_aparencia(traje: GerenciadorTraje) -> void:
	var apar: Dictionary = APARENCIAS[modelo_atual]
	traje.definir_cor("superior", apar["superior"])
	traje.definir_cor("inferior", apar["inferior"])


## Remove o que o painel criou e restaura o laboratório.
func limpar_sala() -> void:
	if personagem != null:
		personagem.queue_free()
		personagem = null
	if npc_extra != null:
		npc_extra.queue_free()
		npc_extra = null
	if objeto_extra != null:
		objeto_extra.queue_free()
		objeto_extra = null
	simulacao_fisica = false
	animacao_atual = "idle"
	camera_atual = 0
	if camera_observacao != null:
		camera_observacao.current = false
	if camera_livre != null:
		camera_livre.current = false
	_registrar("limpar_sala")
