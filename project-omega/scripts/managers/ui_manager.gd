extends Node
## UIManager (autoload)
## Responsabilidade: gerenciar overlays de UI (pausa, configurações, mapas,
## personalização, créditos) numa CanvasLayer própria, com apenas um aberto.

signal overlay_aberto(id: String)
signal overlay_fechado(id: String)

const CENAS := {
	"pausa": "res://scenes/ui/pause_menu.tscn",
	"configuracoes": "res://scenes/ui/settings_panel.tscn",
	"creditos": "res://scenes/ui/credits_panel.tscn",
	"mapas": "res://scenes/ui/map_select.tscn",
	"personalizacao": "res://scenes/ui/customization_panel.tscn",
	"veiculos": "res://scenes/ui/veiculos_panel.tscn",
}

var _camada: CanvasLayer
var _overlay: Control = null
var _id_atual := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camada = CanvasLayer.new()
	_camada.name = "CamadaUI"
	_camada.layer = 100
	_camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_camada)


func _unhandled_input(evento: InputEvent) -> void:
	if _overlay == null:
		return
	if not (evento.is_action_pressed("reject") or evento.is_action_pressed("pause")):
		return
	get_viewport().set_input_as_handled()
	if _id_atual == "pausa":
		GameManager.retomar()
	else:
		fechar()  # reabre o menu de pausa se o jogo estava pausado


func tem_overlay() -> bool:
	return _overlay != null and is_instance_valid(_overlay)


func abrir(id: String) -> void:
	if not CENAS.has(id):
		DebugManager.erro("[UIManager] Overlay desconhecido: " + id)
		return
	_fechar_interno(false)
	var caminho: String = CENAS[id]
	if not ResourceLoader.exists(caminho):
		DebugManager.erro("[UIManager] Cena de UI não encontrada: " + caminho)
		return
	var recurso := load(caminho) as PackedScene
	if recurso == null:
		DebugManager.erro("[UIManager] Falha ao carregar UI: " + caminho)
		return
	var instancia := recurso.instantiate()
	if instancia is not Control:
		DebugManager.erro("[UIManager] UI não é Control: " + caminho)
		instancia.queue_free()
		return
	_overlay = instancia
	_id_atual = id
	_camada.add_child(_overlay)
	if _overlay is Control:
		TemaOmega.aplicar(_overlay)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay_aberto.emit(id)


func fechar() -> void:
	_fechar_interno(true)


func _fechar_interno(restaurar_pausa: bool) -> void:
	if _overlay != null and is_instance_valid(_overlay):
		var id := _id_atual
		_overlay.queue_free()
		_overlay = null
		_id_atual = ""
		overlay_fechado.emit(id)
	else:
		_overlay = null
		_id_atual = ""
	# Se o jogo está pausado, nunca deixar a tela sem UI.
	if restaurar_pausa and get_tree().paused and GameManager.estado == GameManager.Estado.PAUSADO:
		abrir("pausa")
		return
	if not get_tree().paused and GameManager.estado == GameManager.Estado.JOGANDO:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
