extends Control
## Menu principal do PROJECT OMEGA: navegação entre jogo, mapas e ajustes.

@onready var _titulo: Label = $Centro/Box/Titulo
@onready var _botao_jogar: Button = $Centro/Box/Botoes/Jogar


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	GameManager.estado = GameManager.Estado.MENU
	TemaOmega.aplicar(self)
	_botao_jogar.grab_focus()

	_botao_jogar.pressed.connect(_jogar)
	$Centro/Box/Botoes/Continuar.pressed.connect(_continuar)
	$Centro/Box/Botoes/NovoJogo.pressed.connect(_novo_jogo)
	$Centro/Box/Botoes/Mapas.pressed.connect(func() -> void: UIManager.abrir("mapas"))
	$Centro/Box/Botoes/Editor.pressed.connect(func() -> void: GameManager.iniciar_mapa("res://scenes/editor/editor_sandbox.tscn"))
	$Centro/Box/Botoes/Personalizacao.pressed.connect(func() -> void: UIManager.abrir("personalizacao"))
	$Centro/Box/Botoes/Veiculos.pressed.connect(func() -> void: UIManager.abrir("veiculos"))
	$Centro/Box/Botoes/Configuracoes.pressed.connect(func() -> void: UIManager.abrir("configuracoes"))
	$Centro/Box/Botoes/Creditos.pressed.connect(func() -> void: UIManager.abrir("creditos"))
	$Centro/Box/Botoes/Sair.pressed.connect(_sair)
	_animar_titulo()


## Abre o último mapa jogado (ou o Test Room, se o save apontar para algo inexistente).
func _jogar() -> void:
	var mapa := String(SaveManager.dados.get("ultimo_mapa", "res://scenes/maps/test_room.tscn"))
	if not ResourceLoader.exists(mapa):
		mapa = "res://scenes/maps/test_room.tscn"
	GameManager.iniciar_mapa(mapa)


## Continua a partir do save existente.
func _continuar() -> void:
	GameManager.iniciar_mapa(SaveManager.mapa_para_continuar())


## Começa do zero e abre o Test Room.
func _novo_jogo() -> void:
	SaveManager.novo_jogo()
	GameManager.iniciar_mapa("res://scenes/maps/test_room.tscn")


func _sair() -> void:
	get_tree().quit()


func _animar_titulo() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_titulo, "modulate:a", 0.72, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_titulo, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
