extends Control
## Créditos do PROJECT OMEGA.


func _ready() -> void:
	$Centro/Painel/Margem/Box/Voltar.pressed.connect(func() -> void: UIManager.fechar())
