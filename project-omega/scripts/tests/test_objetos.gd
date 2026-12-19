extends Node3D
## Teste automatizado (headless) da ETAPA 5 - OBJETOS E INTERAÇÕES.
## Verifica: componente universal de interação, biblioteca de objetos e sons por
## material, portas reutilizáveis (comum/dupla/garagem/portão), janela, escada,
## corrimão, pegar/soltar objeto com o jogador real e o editor sandbox
## (criar/rotacionar/duplicar/remover/limites/salvar/carregar).
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_objetos.tscn --fixed-fps 60

const CENA_JOGADOR := preload("res://scenes/player/player.tscn")
const CENA_EDITOR := preload("res://scenes/editor/editor_sandbox.tscn")
const ARQUIVO_TESTE := "user://teste_sandbox.json"

var _falhas := 0
var _jogador: Player


func _ready() -> void:
	print("[TESTE] início da ETAPA 5 - OBJETOS E INTERAÇÕES")
	_montar_mundo()
	await _jogador_pronto()
	await _teste_interacao_universal()
	await _teste_biblioteca()
	await _teste_portas()
	await _teste_janela_escada_corrimao()
	await _teste_pegar_soltar()
	await _teste_editor()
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
	RoomBuilder.caixa_estatica(self, "Chao", Vector3(60, 0.5, 60), Vector3(0, -0.25, 0), Color(0.4, 0.4, 0.42))


func _jogador_pronto() -> void:
	_jogador = CENA_JOGADOR.instantiate()
	_jogador.position = Vector3(0, 0.3, 0)
	add_child(_jogador)
	await get_tree().process_frame
	await get_tree().process_frame


# ================================================================ 1. INTERAÇÃO UNIVERSAL

func _teste_interacao_universal() -> void:
	print("[TESTE] --- Interação universal ---")
	_verificar(InteracaoUniversal.NOMES_ACAO.size() == 12, "12 ações universais registradas")
	var exigidas := ["abrir", "fechar", "pegar", "soltar", "empurrar", "arrastar", "ativar", "desativar", "sentar", "levantar", "examinar", "usar"]
	var todas := true
	for acao in exigidas:
		if not InteracaoUniversal.NOMES_ACAO.values().has(acao):
			todas = false
	_verificar(todas, "ações: abrir/fechar/pegar/soltar/empurrar/arrastar/ativar/desativar/sentar/levantar/examinar/usar")

	var dono := Node3D.new()
	dono.position = Vector3(0, 1, -1.5)
	add_child(dono)
	var comp := InteracaoUniversal.new()
	dono.add_child(comp)
	comp.configurar(dono, "teste", "Cubo de Teste", [
		InteracaoUniversal.Acao.ABRIR, InteracaoUniversal.Acao.FECHAR,
		InteracaoUniversal.Acao.ATIVAR, InteracaoUniversal.Acao.DESATIVAR,
		InteracaoUniversal.Acao.EXAMINAR], "fechado")
	await get_tree().process_frame

	var disp := comp.disponivel(_jogador)
	_verificar(disp["ok"] and disp["acao"] == InteracaoUniversal.Acao.ABRIR, "ação padrão = abrir quando fechado")
	_verificar(comp.executar(_jogador), "executa abrir")
	_verificar(comp.estado == "aberto", "estado vira aberto")
	_verificar(comp.proxima_acao() == InteracaoUniversal.Acao.FECHAR, "próxima ação = fechar quando aberto")
	_verificar(comp.feedback() != "" and comp.feedback() != "bloqueado: ", "feedback mostrado (%s)" % comp.feedback())
	_verificar(comp.executar(_jogador), "executa fechar")
	_verificar(comp.estado == "fechado", "estado volta a fechado")

	# Bloqueio.
	comp.adicionar_bloqueio("trancada")
	var disp2 := comp.disponivel(_jogador)
	_verificar(not disp2["ok"] and disp2["motivo"] == "trancada", "bloqueio impede a interação (trancada)")
	_verificar(not comp.executar(_jogador), "executar bloqueado retorna false")
	comp.remover_bloqueio("trancada")
	_verificar(comp.disponivel(_jogador)["ok"], "desbloqueado volta a permitir")

	# Distância.
	dono.global_position = Vector3(0, 1, -8)
	var disp3 := comp.disponivel(_jogador)
	_verificar(not disp3["ok"] and disp3["motivo"] == "distancia", "distância impede (%.1f m > %.1f m)" % [disp3["distancia"], comp.alcance])
	dono.global_position = Vector3(0, 1, -1.5)

	# Visibilidade.
	dono.visible = false
	_verificar(not comp.disponivel(_jogador)["ok"] and comp.disponivel(_jogador)["motivo"] == "invisivel", "objeto invisível não interage")
	dono.visible = true

	# Ativar/desativar.
	comp.estado = ""
	comp.ligado = true
	_verificar(comp.executar(_jogador, InteracaoUniversal.Acao.DESATIVAR), "executa desativar")
	_verificar(not comp.ligado and comp.estado == "inativo", "estado inativo")
	_verificar(comp.executar(_jogador, InteracaoUniversal.Acao.ATIVAR), "executa ativar")
	_verificar(comp.ligado and comp.estado == "ativo", "estado ativo")
	dono.queue_free()
	await get_tree().process_frame


# ================================================================ 2. BIBLIOTECA

func _teste_biblioteca() -> void:
	print("[TESTE] --- Biblioteca de objetos ---")
	_verificar(BibliotecaObjetos.CATEGORIAS.size() >= 5, "%d categorias na biblioteca" % BibliotecaObjetos.CATEGORIAS.size())
	for categoria in ["mobiliario", "caixas", "ferramentas", "equipamentos", "domesticos"]:
		var lista := BibliotecaObjetos.ids_da_categoria(categoria)
		_verificar(lista.size() >= 2, "categoria %s com %d itens" % [categoria, lista.size()])
	var total := BibliotecaObjetos.ids().size()
	_verificar(total >= 20, "biblioteca com %d objetos" % total)
	var todos_criam := true
	var materiais := {}
	for id in BibliotecaObjetos.ids():
		var no := BibliotecaObjetos.criar(String(id))
		if no == null:
			todos_criam = false
			continue
		materiais[String(BibliotecaObjetos.item(String(id)).get("material", ""))] = true
		add_child(no)
		no.queue_free()
	_verificar(todos_criam, "todos os itens da biblioteca instanciam")
	await get_tree().process_frame
	var sons_ok := true
	for material in materiais:
		var som := BibliotecaObjetos.som_do_material(String(material))
		if not AudioManager._streams.has(som):
			sons_ok = false
	_verificar(sons_ok, "som para cada material (%s)" % str(materiais.keys()))
	# Objeto físico com identificador/nome/categoria/massa/material/colisão/estado.
	var caixa := BibliotecaObjetos.criar("caixa_madeira") as ObjetoFisico
	add_child(caixa)
	await get_tree().process_frame
	_verificar(caixa.identificador == "caixa_madeira" and caixa.nome_objeto == "Caixa de Madeira", "identificador e nome")
	_verificar(caixa.categoria == "caixas" and caixa.material == "madeira", "categoria e material")
	_verificar(is_equal_approx(caixa.mass, 8.0), "massa 8 kg")
	_verificar(caixa.collision_layer == RoomBuilder.CAMADA_OBJETOS and caixa.get_child_count() > 0, "colisão configurada")
	_verificar(caixa.interacao != null and caixa.interacao.acoes.has(InteracaoUniversal.Acao.EXAMINAR), "interações disponíveis")
	caixa.queue_free()
	await get_tree().process_frame


# ================================================================ 3. PORTAS

func _teste_portas() -> void:
	print("[TESTE] --- Portas reutilizáveis ---")
	# Comum (dobradiça).
	var porta := Porta.new()
	porta.tipo = Porta.Tipo.COMUM
	porta.position = Vector3(4, 1.5, -2)
	add_child(porta)
	_jogador.global_position = Vector3(4, 0.3, 0)
	await get_tree().process_frame
	_verificar(porta.is_in_group("portas"), "porta entra no grupo portas")
	_verificar(is_zero_approx(porta.angulo_painel()), "começa fechada (ângulo 0)")
	_verificar(porta.interagir(_jogador), "interagir abre")
	_verificar(porta.interacao.estado == "aberto", "estado aberto")
	await _esperar_frames(60)
	var angulo := porta.angulo_painel()
	print("[TESTE]     ângulo do painel após abrir: %.1f°" % angulo)
	_verificar(absf(angulo) > porta.angulo_max - 5.0, "painel girou até o limite (%.1f° <= %.1f°)" % [absf(angulo), porta.angulo_max])
	# O painel ao abrir pode empurrar o jogador: volta para perto da porta.
	_jogador.global_position = Vector3(4, 0.3, 0)
	await _esperar_frames(2)
	_verificar(porta.interagir(_jogador), "interagir fecha")
	await _esperar_frames(60)
	_verificar(absf(porta.angulo_painel()) < 2.0, "painel voltou (ângulo %.1f°)" % porta.angulo_painel())

	# Trancada.
	_jogador.global_position = Vector3(4, 0.3, 0)
	await _esperar_frames(2)
	porta.trancada = true
	_verificar(not porta.interagir(_jogador), "porta trancada não abre")
	porta.destrancar()
	_verificar(porta.interagir(_jogador), "destrancada abre")

	# Dupla: dois painéis em sentidos opostos.
	var dupla := Porta.new()
	dupla.tipo = Porta.Tipo.DUPLA
	dupla.position = Vector3(8, 1.5, -2)
	add_child(dupla)
	_jogador.global_position = Vector3(8, 0.3, 0)
	await get_tree().process_frame
	_verificar(dupla._pivos.size() == 2, "porta dupla tem 2 painéis")
	dupla.interagir(_jogador)
	await _esperar_frames(60)
	var a0 := rad_to_deg(dupla._pivos[0].rotation.y)
	var a1 := rad_to_deg(dupla._pivos[1].rotation.y)
	_verificar(signf(a0) != signf(a1) and absf(a0) > 50.0 and absf(a1) > 50.0, "painéis da dupla giram em sentidos opostos (%.0f° / %.0f°)" % [a0, a1])

	# Garagem: sobe.
	var garagem := Porta.new()
	garagem.tipo = Porta.Tipo.GARAGEM
	garagem.position = Vector3(12, 1.5, -2)
	add_child(garagem)
	_jogador.global_position = Vector3(12, 0.3, 0)
	await get_tree().process_frame
	var y_inicial := garagem.position.y
	garagem.interagir(_jogador)
	await _esperar_frames(60)
	_verificar(garagem.position.y > y_inicial + 2.0, "porta de garagem sobe (%.1f -> %.1f)" % [y_inicial, garagem.position.y])

	# Portão: corre para o lado.
	var portao := Porta.new()
	portao.tipo = Porta.Tipo.PORTAO
	portao.position = Vector3(16, 1.5, -2)
	add_child(portao)
	_jogador.global_position = Vector3(16, 0.3, 0)
	await get_tree().process_frame
	var x_inicial := portao.position.x
	portao.interagir(_jogador)
	await _esperar_frames(60)
	_verificar(portao.position.x > x_inicial + 2.0, "portão corre para o lado (%.1f -> %.1f)" % [x_inicial, portao.position.x])
	for no in [porta, dupla, garagem, portao]:
		no.queue_free()
	await get_tree().process_frame


# ================================================================ 4. JANELA / ESCADA / CORRIMÃO

func _teste_janela_escada_corrimao() -> void:
	print("[TESTE] --- Janela, escada e corrimão ---")
	var janela := Janela.new()
	janela.position = Vector3(-4, 1.5, -2)
	add_child(janela)
	_jogador.global_position = Vector3(-4, 0.3, 0)
	await get_tree().process_frame
	_verificar(janela.is_in_group("janelas"), "janela no grupo janelas")
	var x_vidro := janela._vidro.position.x
	_verificar(janela.interagir(_jogador), "abre a janela")
	await _esperar_frames(40)
	_verificar(janela._vidro.position.x > x_vidro + 0.3, "vidro deslizou ao abrir (%.2f -> %.2f)" % [x_vidro, janela._vidro.position.x])
	_verificar(janela.aberta and janela.interacao.estado == "aberto", "estado aberto")
	janela.queue_free()

	var escada := Escada.new()
	add_child(escada)
	escada.construir(10)
	var corrimao := Corrimao.new()
	add_child(corrimao)
	corrimao.construir(3.0)
	await get_tree().process_frame
	_verificar(escada.degraus == 10 and escada.get_child_count() >= 10, "escada com 10 degraus colidíveis")
	_verificar(corrimao.get_child_count() > 0 and corrimao.comprimento == 3.0, "corrimão construído (3 m)")
	escada.queue_free()
	corrimao.queue_free()
	await get_tree().process_frame


# ================================================================ 5. PEGAR E SOLTAR

func _teste_pegar_soltar() -> void:
	print("[TESTE] --- Pegar e soltar objeto ---")
	_jogador.global_position = Vector3(0, 0.3, 0)
	await _esperar_frames(3)
	var caixa := BibliotecaObjetos.criar("caixa_papelao") as ObjetoFisico
	caixa.position = Vector3(0, 0.55, -1.5)
	add_child(caixa)
	await _esperar_frames(10)
	# Interação pelo jogador real (raycast + tecla E).
	_jogador.mirar_em(caixa.global_position)
	_jogador.interagir_teste()
	await _esperar_frames(6)
	print("[TESTE]     carregado=%s dist jogador=%.2f m congelado=%s camada=%d" % [
		caixa.carregado(), caixa.global_position.distance_to(_jogador.global_position), caixa.freeze, caixa.collision_layer])
	_verificar(caixa.carregado(), "pegou a caixa pela interação do jogador")
	_verificar(caixa.freeze and caixa.collision_layer == 0, "caixa presa e sem colisão enquanto carregada")
	var pos_caixa := caixa.global_position
	_jogador.global_position += Vector3(2, 0, 0)
	await _esperar_frames(10)
	var seguiu := (caixa.global_position - pos_caixa).length()
	_verificar(seguiu > 0.8 and caixa.global_position.distance_to(_jogador.global_position) < 1.6,
		"caixa acompanha o jogador (seguiu %.2f m, distância %.2f m)" % [seguiu, caixa.global_position.distance_to(_jogador.global_position)])
	_verificar(caixa.interacao.estado == "carregado", "estado carregado")
	# Soltar.
	_verificar(caixa.interagir(_jogador), "solta pela interação")
	await _esperar_frames(80)
	print("[TESTE]     após soltar: y=%.2f estado=%s congelado=%s camada=%d velocidade=%.1f" % [
		caixa.global_position.y, caixa.interacao.estado, caixa.freeze, caixa.collision_layer, caixa.linear_velocity.length()])
	_verificar(not caixa.carregado() and not caixa.freeze, "soltou (física de volta)")
	_verificar(caixa.collision_layer == RoomBuilder.CAMADA_OBJETOS, "colisão restaurada")
	_verificar(caixa.global_position.y < 0.6, "caixa caiu ao chão (y=%.2f)" % caixa.global_position.y)
	_verificar(caixa.interacao.estado == "solto", "estado solto")
	caixa.queue_free()
	await get_tree().process_frame


# ================================================================ 6. EDITOR SANDBOX

func _teste_editor() -> void:
	print("[TESTE] --- Editor sandbox ---")
	var editor := CENA_EDITOR.instantiate() as EditorSandbox
	add_child(editor)
	await get_tree().process_frame
	_verificar(editor._camera != null and editor._lista != null, "editor com câmera e painel lateral")
	_verificar(editor._categoria != null and editor._busca != null, "painel com categorias e busca")

	# Criar com grade.
	_verificar(editor.grade_ativa, "grade ligada por padrão")
	var mesa := editor.criar("mesa", Vector3(1.13, 0.2, 2.26))
	_verificar(mesa != null, "criou mesa")
	_verificar(is_equal_approx(mesa.global_position.x, 1.0) and is_equal_approx(mesa.global_position.z, 2.5),
		"grade alinhou a posição (%.2f, %.2f)" % [mesa.global_position.x, mesa.global_position.z])
	var caixa := editor.criar("caixa_papelao", Vector3(-2, 0.2, 1))
	var barril := editor.criar("barril", Vector3(3, 0.2, -1))
	_verificar(editor.contar() == 3, "editor com 3 objetos")

	# Rotacionar (alinhamento de 15°).
	editor.girar(caixa, 20.0)
	_verificar(is_equal_approx(rad_to_deg(caixa.rotation.y), 15.0), "rotação alinhada em 15° (%.0f°)" % rad_to_deg(caixa.rotation.y))

	# Duplicar e remover.
	var copia := editor.duplicar(barril)
	_verificar(copia != null and editor.contar() == 4, "duplicou (4 objetos)")
	_verificar(editor.remover(copia), "removeu a cópia")
	_verificar(editor.contar() == 3, "voltou a 3 objetos")

	# Limites de segurança.
	var fora := editor.criar("mesa", Vector3(100, 0.2, 0))
	_verificar(fora == null, "posição fora da área é recusada")
	_verificar(not editor.posicao_valida(Vector3(0, -1, 0)), "altura inválida recusada")
	_verificar(editor.posicao_valida(Vector3(5, 0.2, 5)), "posição válida aceita")
	while editor.contar() < EditorSandbox.MAX_OBJETOS:
		if editor.criar("lampada", Vector3(0, 0.2, 0)) == null:
			break
	var excedente := editor.criar("lampada", Vector3(0, 0.2, 0))
	_verificar(editor.contar() == EditorSandbox.MAX_OBJETOS and excedente == null,
		"limite de %d objetos respeitado" % EditorSandbox.MAX_OBJETOS)

	# Salvar e carregar.
	_verificar(editor.salvar(ARQUIVO_TESTE), "cenário salvo em JSON")
	_verificar(FileAccess.file_exists(ARQUIVO_TESTE), "arquivo do cenário existe")
	editor.limpar()
	_verificar(editor.contar() == 0, "limpar remove tudo")
	_verificar(editor.carregar(ARQUIVO_TESTE), "cenário carregado")
	_verificar(editor.contar() == EditorSandbox.MAX_OBJETOS, "mesma quantidade restaurada (%d)" % editor.contar())
	var mesa_restaurada: Node3D = null
	for no in editor.objetos:
		if no != null and String(no.get_meta("id_biblioteca", "")) == "mesa":
			mesa_restaurada = no
			break
	_verificar(mesa_restaurada != null and is_equal_approx(mesa_restaurada.global_position.x, 1.0),
		"mesa restaurada na posição salva")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	editor.queue_free()
	await get_tree().process_frame
