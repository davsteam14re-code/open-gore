extends Node3D
## Teste automatizado (headless) da ETAPA 9 - INTERFACE.
## Verifica: tema visual, menu principal com todos os botões, cada overlay abre
## e fecha, botões executam suas ações, menu de pausa, HUD (interação, estado,
## velocidade), configurações que persistem e recarregam, e o sistema de
## salvamento (novo jogo, continuar, salvar, carregar, reiniciar, versão e
## recuperação de arquivo corrompido).
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_interface.tscn --fixed-fps 60

const CENA_MENU := preload("res://scenes/main/main.tscn")
const CENA_JOGADOR := preload("res://scenes/player/player.tscn")
const CENA_HUD := preload("res://scenes/hud/hud.tscn")

var _falhas := 0
var _save_original := ""
var _save_existia := false


func _ready() -> void:
	print("[TESTE] início da ETAPA 9 - INTERFACE")
	_guardar_save()
	await get_tree().process_frame
	await _teste_tema()
	await _teste_menu_principal()
	await _teste_overlays()
	await _teste_pausa()
	await _teste_hud()
	await _teste_configuracoes()
	await _teste_salvamento()
	_restaurar_save()
	print("[TESTE] FIM - falhas: %d" % _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("[TESTE] OK    - " + descricao)
	else:
		_falhas += 1
		printerr("[TESTE] FALHOU - " + descricao)


func _guardar_save() -> void:
	_save_existia = FileAccess.file_exists(SaveManager.CAMINHO)
	if _save_existia:
		var arquivo := FileAccess.open(SaveManager.CAMINHO, FileAccess.READ)
		_save_original = arquivo.get_as_text()
		arquivo.close()


func _restaurar_save() -> void:
	var backup := SaveManager.CAMINHO + ".corrompido"
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup))
	if _save_existia:
		var arquivo := FileAccess.open(SaveManager.CAMINHO, FileAccess.WRITE)
		arquivo.store_string(_save_original)
		arquivo.close()


# ================================================================ 1. TEMA

func _teste_tema() -> void:
	print("[TESTE] --- Tema visual ---")
	var tema := TemaOmega.obter()
	_verificar(tema != null, "tema criado")
	var normal := tema.get_stylebox("normal", "Button") as StyleBoxFlat
	_verificar(normal != null and normal.bg_color.v < 0.3, "botões escuros (brilho %.2f)" % normal.bg_color.v)
	var hover := tema.get_stylebox("hover", "Button") as StyleBoxFlat
	_verificar(hover != null and hover.border_color.r > 0.5 and hover.border_color.g < 0.3,
		"destaque vermelho no hover")
	var painel := tema.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	_verificar(painel != null and painel.bg_color.v < 0.15, "painéis escuros")
	_verificar(tema == TemaOmega.obter(), "tema cacheado (mesma instância)")


# ================================================================ 2. MENU PRINCIPAL

func _teste_menu_principal() -> void:
	print("[TESTE] --- Menu principal ---")
	var menu := CENA_MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var nomes := ["Jogar", "Continuar", "NovoJogo", "Mapas", "Editor", "Personalizacao", "Veiculos", "Configuracoes", "Creditos", "Sair"]
	var presentes := 0
	for nome in nomes:
		if menu.get_node_or_null("Centro/Box/Botoes/" + nome) != null:
			presentes += 1
	_verificar(presentes == nomes.size(), "menu com todos os botões (%d/%d)" % [presentes, nomes.size()])
	_verificar(menu.theme == TemaOmega.obter(), "tema aplicado ao menu")
	# Botões que abrem UI executam a ação.
	(menu.get_node("Centro/Box/Botoes/Mapas") as Button).pressed.emit()
	await get_tree().process_frame
	_verificar(UIManager.tem_overlay() and UIManager._id_atual == "mapas", "botão Mapas abre o seletor")
	UIManager.fechar()
	(menu.get_node("Centro/Box/Botoes/Veiculos") as Button).pressed.emit()
	await get_tree().process_frame
	_verificar(UIManager.tem_overlay() and UIManager._id_atual == "veiculos", "botão Veículos abre o painel")
	UIManager.fechar()
	(menu.get_node("Centro/Box/Botoes/Personalizacao") as Button).pressed.emit()
	await get_tree().process_frame
	_verificar(UIManager._id_atual == "personalizacao", "botão Personalização abre a tela 3D")
	UIManager.fechar()
	await get_tree().process_frame
	# Demais botões têm ação conectada.
	var conectados := 0
	for nome in ["Jogar", "Continuar", "NovoJogo", "Editor", "Configuracoes", "Creditos", "Sair"]:
		var botao := menu.get_node("Centro/Box/Botoes/" + nome) as Button
		if not botao.pressed.get_connections().is_empty():
			conectados += 1
	_verificar(conectados == 7, "todos os botões de navegação conectados (%d/7)" % conectados)
	menu.queue_free()
	await get_tree().process_frame


# ================================================================ 3. OVERLAYS

func _teste_overlays() -> void:
	print("[TESTE] --- Abrir/fechar cada menu ---")
	for id in UIManager.CENAS.keys():
		UIManager.abrir(String(id))
		await get_tree().process_frame
		var abriu := UIManager.tem_overlay() and UIManager._id_atual == String(id)
		UIManager.fechar()
		await get_tree().process_frame
		_verificar(abriu, "menu abre: " + String(id))
		_verificar(not UIManager.tem_overlay(), "menu fecha: " + String(id))


# ================================================================ 4. PAUSA

func _teste_pausa() -> void:
	print("[TESTE] --- Menu de pausa ---")
	GameManager.estado = GameManager.Estado.JOGANDO
	GameManager.pausar()
	await get_tree().process_frame
	_verificar(get_tree().paused and UIManager._id_atual == "pausa", "pausar abre o menu de pausa")
	var overlay: Control = UIManager._overlay
	var nomes := ["Continuar", "Reiniciar", "TrocarMapa", "Configuracoes", "Menu"]
	var presentes := 0
	for nome in nomes:
		if overlay.get_node_or_null("Centro/Painel/Margem/Box/" + nome) != null:
			presentes += 1
	_verificar(presentes == nomes.size(), "menu de pausa com as 5 opções (%d/5)" % presentes)
	(overlay.get_node("Centro/Painel/Margem/Box/Reiniciar") as Button).pressed.get_connections()
	_verificar(not (overlay.get_node("Centro/Painel/Margem/Box/Reiniciar") as Button).pressed.get_connections().is_empty(),
		"Reiniciar tem ação conectada")
	(overlay.get_node("Centro/Painel/Margem/Box/Continuar") as Button).pressed.emit()
	await get_tree().process_frame
	_verificar(not get_tree().paused and GameManager.estado == GameManager.Estado.JOGANDO, "Continuar retoma o jogo")
	# Trocar mapa mantém a pausa e reabre a pausa ao fechar.
	GameManager.pausar()
	await get_tree().process_frame
	overlay = UIManager._overlay
	(overlay.get_node("Centro/Painel/Margem/Box/TrocarMapa") as Button).pressed.emit()
	await get_tree().process_frame
	_verificar(UIManager._id_atual == "mapas", "Trocar mapa abre o seletor de mapas")
	UIManager.fechar()
	await get_tree().process_frame
	_verificar(UIManager._id_atual == "pausa", "fechar o seletor volta ao menu de pausa")
	GameManager.retomar()
	await get_tree().process_frame
	_verificar(UIManager._overlay == null and not get_tree().paused, "retomar fecha a pausa")


# ================================================================ 5. HUD

func _teste_hud() -> void:
	print("[TESTE] --- HUD ---")
	var hud := CENA_HUD.instantiate()
	add_child(hud)
	var jogador := CENA_JOGADOR.instantiate()
	jogador.position = Vector3(0, 0.3, 0)
	add_child(jogador)
	await get_tree().process_frame
	hud.vincular(jogador)
	await get_tree().process_frame
	_verificar(hud._estado != null and hud._estado.text != "", "HUD mostra o estado do personagem (%s)" % hud._estado.text)
	_verificar(hud._info_sandbox.text != "", "HUD mostra informações do sandbox (%s)" % hud._info_sandbox.text)
	# Indicação de interação: porta à frente do jogador.
	var porta := Porta.new()
	porta.position = Vector3(0, 1.5, -2.5)
	add_child(porta)
	await get_tree().process_frame
	jogador.mirar_em(porta.global_position)
	await get_tree().physics_frame
	jogador.atualizar_prompt()
	await get_tree().process_frame
	_verificar("Porta" in hud._prompt.text, "HUD indica a interação com a porta (%s)" % hud._prompt.text)
	# Velocidade em veículo.
	var carro := Carro.new()
	add_child(carro)
	await get_tree().process_frame
	jogador.veiculo = carro
	carro.freeze = true
	carro.linear_velocity = Vector3(0, 0, -10)
	await get_tree().process_frame
	_verificar("km/h" in hud._velocidade.text, "HUD mostra a velocidade do veículo (%s)" % hud._velocidade.text)
	jogador.veiculo = null
	await get_tree().process_frame
	_verificar(hud._velocidade.text == "", "velocidade some fora do veículo")
	jogador.queue_free()
	hud.queue_free()
	porta.queue_free()
	carro.queue_free()
	await get_tree().process_frame


# ================================================================ 6. CONFIGURAÇÕES

func _teste_configuracoes() -> void:
	print("[TESTE] --- Configurações ---")
	var padrao := {
		"graficos": SettingsManager.graficos, "resolucao": SettingsManager.resolucao,
		"tela_cheia": SettingsManager.tela_cheia, "volume_master": SettingsManager.volume_master,
		"volume_musica": SettingsManager.volume_musica, "volume_sfx": SettingsManager.volume_sfx,
		"sensibilidade": SettingsManager.sensibilidade, "inverter_y": SettingsManager.inverter_y,
		"fov": SettingsManager.fov,
	}
	SettingsManager.definir_graficos("ultra")
	SettingsManager.definir_resolucao(1600, 900)
	SettingsManager.definir_tela_cheia(true)
	SettingsManager.definir_volume_master(0.45)
	SettingsManager.definir_volume_musica(0.35)
	SettingsManager.definir_volume_sfx(0.55)
	SettingsManager.definir_sensibilidade(0.5)
	SettingsManager.definir_inverter_y(true)
	SettingsManager.definir_fov(90)
	_verificar(SettingsManager.graficos == "ultra", "preset de gráficos aplicado (ultra)")
	_verificar(FileAccess.file_exists(SettingsManager.CAMINHO_ARQUIVO), "arquivo de configurações gravado")
	# "Reinicia" os valores em memória e recarrega do arquivo.
	SettingsManager.graficos = "medio"
	SettingsManager.resolucao = Vector2i(1280, 720)
	SettingsManager.tela_cheia = false
	SettingsManager.volume_master = 0.8
	SettingsManager.volume_musica = 0.7
	SettingsManager.volume_sfx = 0.9
	SettingsManager.sensibilidade = 0.3
	SettingsManager.inverter_y = false
	SettingsManager.fov = 78
	SettingsManager.carregar()
	_verificar(SettingsManager.graficos == "ultra" and SettingsManager.resolucao == Vector2i(1600, 900) and SettingsManager.tela_cheia,
		"vídeo persiste e recarrega (%s, %s, tela cheia=%s)" % [SettingsManager.graficos, str(SettingsManager.resolucao), str(SettingsManager.tela_cheia)])
	_verificar(is_equal_approx(SettingsManager.volume_master, 0.45) and is_equal_approx(SettingsManager.volume_musica, 0.35) and is_equal_approx(SettingsManager.volume_sfx, 0.55),
		"áudio persiste e recarrega (%.2f/%.2f/%.2f)" % [SettingsManager.volume_master, SettingsManager.volume_musica, SettingsManager.volume_sfx])
	_verificar(SettingsManager.inverter_y and is_equal_approx(SettingsManager.sensibilidade, 0.5) and is_equal_approx(SettingsManager.fov, 90),
		"controles e câmera persistem")
	# Restaura os valores originais.
	SettingsManager.graficos = String(padrao["graficos"])
	SettingsManager.resolucao = padrao["resolucao"]
	SettingsManager.tela_cheia = padrao["tela_cheia"]
	SettingsManager.volume_master = padrao["volume_master"]
	SettingsManager.volume_musica = padrao["volume_musica"]
	SettingsManager.volume_sfx = padrao["volume_sfx"]
	SettingsManager.sensibilidade = padrao["sensibilidade"]
	SettingsManager.inverter_y = padrao["inverter_y"]
	SettingsManager.fov = padrao["fov"]
	SettingsManager.aplicar()
	SettingsManager.salvar()


# ================================================================ 7. SALVAMENTO

func _teste_salvamento() -> void:
	print("[TESTE] --- Salvamento ---")
	SaveManager.novo_jogo()
	_verificar(SaveManager.tem_save(), "novo jogo cria o arquivo de save")
	_verificar(int(SaveManager.dados["tiros"]) == 0 and int(SaveManager.dados["partidas"]) == 1,
		"novo jogo zera o progresso (partidas=%d)" % int(SaveManager.dados["partidas"]))
	SaveManager.registrar_estatistica("tiros", 5)
	SaveManager.dados["ultimo_mapa"] = "res://scenes/maps/medium_city.tscn"
	SaveManager.salvar()
	_verificar(SaveManager.mapa_para_continuar() == "res://scenes/maps/medium_city.tscn", "continuar aponta para o último mapa")
	SaveManager.dados["tiros"] = 0
	SaveManager.carregar()
	_verificar(int(SaveManager.dados["tiros"]) == 5, "carregar restaura os dados salvos (%d tiros)" % int(SaveManager.dados["tiros"]))
	_verificar(int(SaveManager.dados["versao"]) == SaveManager.VERSAO, "versão dos dados (%d)" % SaveManager.VERSAO)
	# Arquivo corrompido: recuperado com os padrões e backup preservado.
	var arquivo := FileAccess.open(SaveManager.CAMINHO, FileAccess.WRITE)
	arquivo.store_string("{isto nao e um json valido!!!")
	arquivo.close()
	SaveManager.carregar()
	_verificar(FileAccess.file_exists(SaveManager.CAMINHO + ".corrompido"), "arquivo corrompido preservado como backup")
	_verificar(int(SaveManager.dados.get("versao", -1)) == SaveManager.VERSAO and SaveManager.dados.has("cores"),
		"save recuperado com os padrões válidos")
	var lido := FileAccess.open(SaveManager.CAMINHO, FileAccess.READ)
	var json := JSON.new()
	_verificar(json.parse(lido.get_as_text()) == OK and json.data is Dictionary, "save recuperado é JSON válido")
	lido.close()
	# Validação: tipos estranhos não quebram o carregamento.
	var arquivo2 := FileAccess.open(SaveManager.CAMINHO, FileAccess.WRITE)
	arquivo2.store_string(JSON.stringify({"versao": 1, "tiros": "abc", "cores": "quebrado", "ultimo_mapa": 42}))
	arquivo2.close()
	SaveManager.carregar()
	_verificar(typeof(SaveManager.dados.get("tiros")) == TYPE_INT and typeof(SaveManager.dados.get("cores")) == TYPE_DICTIONARY,
		"dados inválidos são saneados na validação")
	# Reiniciar.
	SaveManager.reiniciar()
	_verificar(int(SaveManager.dados["tiros"]) == 0 and int(SaveManager.dados["partidas"]) == 1, "reiniciar zera o progresso")
