extends Node
## GameManager (autoload)
## Responsabilidade: estado global do jogo (menu/jogando/pausado), troca de
## mapas e registro do jogador. É o "dono" da pausa.

enum Estado { MENU, JOGANDO, PAUSADO }

signal estado_mudou(novo_estado: Estado)
signal jogador_registrado(jogador: Node)

const CENA_MENU := "res://scenes/main/main.tscn"

var estado: Estado = Estado.MENU
var jogador: Node = null
var mapa_atual := ""


func _ready() -> void:
	# A pausa precisa continuar sendo detectada com a árvore pausada.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pause"):
		return
	# Se existe UI aberta, ela mesma trata o Esc (UIManager tem prioridade).
	if UIManager.tem_overlay():
		return
	if estado == Estado.JOGANDO:
		pausar()
		get_viewport().set_input_as_handled()


func registrar_jogador(j: Node) -> void:
	jogador = j
	jogador_registrado.emit(j)


func iniciar_mapa(caminho: String) -> void:
	if not ResourceLoader.exists(caminho):
		DebugManager.erro("[GameManager] Mapa não encontrado: " + caminho)
		return
	mapa_atual = caminho
	estado = Estado.JOGANDO
	estado_mudou.emit(estado)
	get_tree().paused = false
	UIManager.fechar()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var erro := get_tree().change_scene_to_file(caminho)
	if erro != OK:
		DebugManager.erro("[GameManager] Falha ao abrir o mapa (erro %d)." % erro)
		estado = Estado.MENU
		estado_mudou.emit(estado)


## Reinicia o mapa atual (usado pelo menu de pausa).
func reiniciar_mapa() -> void:
	var caminho := mapa_atual
	if caminho == "" or not ResourceLoader.exists(caminho):
		caminho = String(SaveManager.dados.get("ultimo_mapa", "res://scenes/maps/test_room.tscn"))
	get_tree().paused = false
	estado = Estado.JOGANDO
	iniciar_mapa(caminho)


func ir_para_menu() -> void:
	estado = Estado.MENU
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	estado_mudou.emit(estado)
	UIManager.fechar()
	var erro := get_tree().change_scene_to_file(CENA_MENU)
	if erro != OK:
		DebugManager.erro("[GameManager] Falha ao voltar ao menu (erro %d)." % erro)


func pausar() -> void:
	if estado != Estado.JOGANDO:
		return
	estado = Estado.PAUSADO
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	estado_mudou.emit(estado)
	UIManager.abrir("pausa")


func retomar() -> void:
	if estado != Estado.PAUSADO:
		return
	estado = Estado.JOGANDO
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	estado_mudou.emit(estado)
	UIManager.fechar()
