extends Control
## Menu de pausa (aberto pelo GameManager através do UIManager):
## Continuar, Reiniciar, Trocar mapa, Configurações e Menu principal.


func _ready() -> void:
	TemaOmega.aplicar(self)
	$Centro/Painel/Margem/Box/Continuar.pressed.connect(_continuar)
	$Centro/Painel/Margem/Box/Reiniciar.pressed.connect(_reiniciar)
	$Centro/Painel/Margem/Box/TrocarMapa.pressed.connect(func() -> void: UIManager.abrir("mapas"))
	$Centro/Painel/Margem/Box/Configuracoes.pressed.connect(func() -> void: UIManager.abrir("configuracoes"))
	$Centro/Painel/Margem/Box/Menu.pressed.connect(func() -> void: GameManager.ir_para_menu())
	visibility_changed.connect(_ao_visibilidade)


func _ao_visibilidade() -> void:
	if visible:
		$Centro/Painel/Margem/Box/Continuar.grab_focus()


func _continuar() -> void:
	GameManager.retomar()


func _reiniciar() -> void:
	GameManager.reiniciar_mapa()
