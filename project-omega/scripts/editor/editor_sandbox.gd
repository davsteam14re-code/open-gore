class_name EditorSandbox
extends Node3D
## Editor sandbox dentro do jogo (ETAPA 5): cria, posiciona, rotaciona,
## duplica e remove objetos da biblioteca; painel lateral com categorias e
## busca; grade opcional e alinhamento; salvar/carregar cenário em JSON;
## limites de segurança (quantidade, área e altura).

signal objeto_criado(no: Node3D)
signal objeto_removido(no: Node3D)
signal cenario_salvo(caminho: String)
signal cenario_carregado(caminho: String)

const MAX_OBJETOS := 64
const LIMITE_AREA := 18.0
const ALTURA_MINIMA := 0.2
const ALTURA_MAXIMA := 12.0
const PASSO_GRADE := 0.5
const PASSO_ROTACAO := 15.0
const CAMINHO_PADRAO := "user://sandbox_editor.json"

var grade_ativa := true
var alinhamento_ativo := true
var objetos: Array[Node3D] = []
var item_selecionado := "caixa_papelao"
var objeto_selecionado: Node3D = null

var _camera: Camera3D
var _lista: ItemList
var _busca: LineEdit
var _categoria: OptionButton
var _info: Label
var _mensagem: Label
var _grade_visual: Node3D
var _lista_ids: Array = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_criar_mundo()
	_criar_grade()
	_criar_ui()
	_atualizar_lista()


func _criar_mundo() -> void:
	RoomBuilder.caixa_estatica(self, "Piso", Vector3(44, 0.5, 44), Vector3(0, -0.25, 0), Color(0.3, 0.3, 0.33))
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-55, 35, 0)
	luz.light_energy = 1.1
	luz.shadow_enabled = true
	add_child(luz)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.58, 0.55)
	env.ambient_light_energy = 0.7
	ambiente.environment = env
	add_child(ambiente)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = Vector3(0, 16, 18)
	_camera.fov = 55
	add_child(_camera)
	_camera.look_at(Vector3.ZERO)


func _criar_grade() -> void:
	_grade_visual = Node3D.new()
	_grade_visual.name = "Grade"
	add_child(_grade_visual)
	var cor := Color(0.5, 0.5, 0.55)
	for i in range(-9, 10):
		RoomBuilder.malha_caixa(_grade_visual, "LinhaX%d" % i, Vector3(PASSO_GRADE * 18 * 2, 0.01, 0.02), Vector3(0, 0.005, i * 2), cor)
		RoomBuilder.malha_caixa(_grade_visual, "LinhaZ%d" % i, Vector3(0.02, 0.01, PASSO_GRADE * 36), Vector3(i * 2, 0.005, 0), cor)
	_grade_visual.visible = grade_ativa


func _criar_ui() -> void:
	var camada := CanvasLayer.new()
	camada.name = "UI"
	add_child(camada)
	var painel := PanelContainer.new()
	painel.name = "PainelLateral"
	painel.anchor_left = 1.0
	painel.anchor_right = 1.0
	painel.anchor_bottom = 1.0
	painel.offset_left = -320
	painel.offset_top = 12
	painel.offset_right = -12
	painel.offset_bottom = -12
	camada.add_child(painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)

	var titulo := Label.new()
	titulo.text = "EDITOR SANDBOX"
	titulo.add_theme_font_size_override("font_size", 20)
	caixa.add_child(titulo)

	_categoria = OptionButton.new()
	_categoria.add_item("Todas as categorias")
	for cat in BibliotecaObjetos.CATEGORIAS:
		_categoria.add_item(String(cat).capitalize())
	_categoria.item_selected.connect(func(_i: int) -> void: _atualizar_lista())
	caixa.add_child(_categoria)

	_busca = LineEdit.new()
	_busca.placeholder_text = "Buscar objeto..."
	_busca.text_changed.connect(func(_t: String) -> void: _atualizar_lista())
	caixa.add_child(_busca)

	_lista = ItemList.new()
	_lista.custom_minimum_size = Vector2(0, 260)
	_lista.item_selected.connect(_ao_selecionar_item)
	caixa.add_child(_lista)

	_info = Label.new()
	_info.text = "Selecionado: -"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(_info)

	var botoes := HBoxContainer.new()
	caixa.add_child(botoes)
	for dado in [["Salvar", _botao_salvar], ["Carregar", _botao_carregar], ["Limpar", _botao_limpar]]:
		var botao := Button.new()
		botao.text = String(dado[0])
		botao.pressed.connect(dado[1])
		botoes.add_child(botao)

	var dicas := Label.new()
	dicas.text = "Clique: colocar · Botão direito: remover\nR: girar · Ctrl+D: duplicar · Del: remover\nG: grade · Ctrl+S: salvar · Ctrl+L: carregar"
	dicas.add_theme_font_size_override("font_size", 12)
	dicas.modulate = Color(0.75, 0.75, 0.8)
	caixa.add_child(dicas)

	_mensagem = Label.new()
	_mensagem.text = ""
	_mensagem.modulate = Color(1, 0.85, 0.4)
	caixa.add_child(_mensagem)


func _atualizar_lista() -> void:
	_lista.clear()
	_lista_ids = []
	var filtro := _busca.text.to_lower() if _busca != null else ""
	for id in BibliotecaObjetos.ids():
		var def := BibliotecaObjetos.item(String(id))
		var cat := String(def.get("categoria", ""))
		if _categoria != null and _categoria.selected > 0:
			if cat != BibliotecaObjetos.CATEGORIAS[_categoria.selected - 1]:
				continue
		var nome := String(def.get("nome", id))
		if filtro != "" and not filtro in nome.to_lower() and not filtro in String(id).to_lower():
			continue
		_lista.add_item("%s  [%s]" % [nome, cat])
		_lista_ids.append(String(id))
	if _lista_ids.has(item_selecionado):
		_lista.select(_lista_ids.find(item_selecionado))


func _ao_selecionar_item(indice: int) -> void:
	if indice >= 0 and indice < _lista_ids.size():
		item_selecionado = String(_lista_ids[indice])
		_info.text = "Selecionado: " + item_selecionado


# ============================================================== API

## Cria um objeto da biblioteca (com grade/alinhamento e limites de segurança).
func criar(id: String, posicao: Vector3) -> Node3D:
	if objetos.size() >= MAX_OBJETOS:
		_avisar("Limite de %d objetos atingido." % MAX_OBJETOS)
		return null
	if not posicao_valida(posicao):
		_avisar("Posição fora da área permitida.")
		return null
	var def := BibliotecaObjetos.item(id)
	if def.is_empty():
		_avisar("Item inexistente: " + id)
		return null
	var no := BibliotecaObjetos.criar(id)
	if no == null:
		return null
	add_child(no)
	no.global_position = _ajustar_posicao(posicao)
	no.set_meta("id_biblioteca", id)
	objetos.append(no)
	objeto_selecionado = no
	objeto_criado.emit(no)
	return no


func remover(no: Node3D) -> bool:
	if no == null or not objetos.has(no):
		return false
	objetos.erase(no)
	objeto_removido.emit(no)
	no.queue_free()
	if objeto_selecionado == no:
		objeto_selecionado = null
	return true


func duplicar(no: Node3D) -> Node3D:
	if no == null or not objetos.has(no):
		return null
	return criar(String(no.get_meta("id_biblioteca", "caixa_papelao")), no.global_position + Vector3(0.8, 0, 0.8))


func girar(no: Node3D, graus := PASSO_ROTACAO) -> void:
	if no == null:
		return
	if alinhamento_ativo:
		graus = snappedf(graus, PASSO_ROTACAO)
	no.rotation.y += deg_to_rad(graus)


func mover(no: Node3D, posicao: Vector3) -> bool:
	if no == null or not posicao_valida(posicao):
		return false
	no.global_position = _ajustar_posicao(posicao)
	return true


func alternar_grade() -> bool:
	grade_ativa = not grade_ativa
	if _grade_visual != null:
		_grade_visual.visible = grade_ativa
	return grade_ativa


func limpar() -> void:
	for no in objetos:
		if is_instance_valid(no):
			no.queue_free()
	objetos.clear()
	objeto_selecionado = null


func contar() -> int:
	return objetos.size()


func posicao_valida(posicao: Vector3) -> bool:
	return absf(posicao.x) <= LIMITE_AREA and absf(posicao.z) <= LIMITE_AREA \
		and posicao.y >= ALTURA_MINIMA and posicao.y <= ALTURA_MAXIMA


func _ajustar_posicao(posicao: Vector3) -> Vector3:
	var p := posicao
	if grade_ativa:
		p.x = snappedf(p.x, PASSO_GRADE)
		p.z = snappedf(p.z, PASSO_GRADE)
	p.y = clampf(p.y, ALTURA_MINIMA, ALTURA_MAXIMA)
	return p


## Salva o cenário em JSON (id, posição e rotação de cada objeto).
func salvar(caminho := CAMINHO_PADRAO) -> bool:
	var dados := {"versao": 1, "objetos": []}
	for no in objetos:
		if not is_instance_valid(no):
			continue
		dados["objetos"].append({
			"id": String(no.get_meta("id_biblioteca", "")),
			"posicao": [no.global_position.x, no.global_position.y, no.global_position.z],
			"rotacao": rad_to_deg(no.rotation.y),
		})
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		_avisar("Não foi possível salvar em " + caminho)
		return false
	arquivo.store_string(JSON.stringify(dados, "  "))
	arquivo.close()
	cenario_salvo.emit(caminho)
	_avisar("Cenário salvo (%d objetos)." % objetos.size())
	return true


## Carrega o cenário salvo (recria todos os objetos).
func carregar(caminho := CAMINHO_PADRAO) -> bool:
	if not FileAccess.file_exists(caminho):
		_avisar("Arquivo não encontrado: " + caminho)
		return false
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	var dados = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	if not (dados is Dictionary):
		_avisar("Arquivo inválido.")
		return false
	limpar()
	var lista: Array = (dados as Dictionary).get("objetos", [])
	for entrada in lista:
		if not (entrada is Dictionary):
			continue
		var p: Array = entrada.get("posicao", [0, 0.2, 0])
		var no := criar(String(entrada.get("id", "")), Vector3(float(p[0]), float(p[1]), float(p[2])))
		if no != null:
			no.rotation.y = deg_to_rad(float(entrada.get("rotacao", 0.0)))
	cenario_carregado.emit(caminho)
	_avisar("Cenário carregado (%d objetos)." % objetos.size())
	return true


# ============================================================== ENTRADA

func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_colocar_do_mouse()
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			_remover_do_mouse()
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_R:
				if objeto_selecionado != null:
					girar(objeto_selecionado)
			KEY_G:
				alternar_grade()
			KEY_DELETE:
				if objeto_selecionado != null:
					remover(objeto_selecionado)
			KEY_D:
				if evento.ctrl_pressed and objeto_selecionado != null:
					objeto_selecionado = duplicar(objeto_selecionado)
			KEY_S:
				if evento.ctrl_pressed:
					salvar()
			KEY_L:
				if evento.ctrl_pressed:
					carregar()


func _ponto_do_mouse() -> Variant:
	if _camera == null:
		return null
	var mouse := get_viewport().get_mouse_position()
	var origem := _camera.project_ray_origin(mouse)
	var direcao := _camera.project_ray_normal(mouse)
	return Plane(Vector3.UP, 0.0).intersects_ray(origem, direcao)


func _colocar_do_mouse() -> void:
	var ponto = _ponto_do_mouse()
	if ponto != null:
		criar(item_selecionado, (ponto as Vector3) + Vector3(0, ALTURA_MINIMA, 0))


func _remover_do_mouse() -> void:
	var mouse := get_viewport().get_mouse_position()
	var origem := _camera.project_ray_origin(mouse)
	var direcao := _camera.project_ray_normal(mouse)
	var consulta := PhysicsRayQueryParameters3D.create(origem, origem + direcao * 100.0,
		RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_OBJETOS)
	var acerto := get_world_3d().direct_space_state.intersect_ray(consulta)
	if acerto.is_empty():
		return
	var alvo: Node = acerto.get("collider")
	while alvo != null:
		if objetos.has(alvo):
			remover(alvo)
			return
		alvo = alvo.get_parent()


func _botao_salvar() -> void:
	salvar()


func _botao_carregar() -> void:
	carregar()


func _botao_limpar() -> void:
	limpar()


func _avisar(texto: String) -> void:
	if _mensagem != null:
		_mensagem.text = texto
