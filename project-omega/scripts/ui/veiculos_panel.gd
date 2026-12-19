extends Control
## Painel de veículos: catálogo rápido (carro, avião, helicóptero) e atalho
## para testá-los no mapa Medium City. UI construída em código com o tema.

const ITENS := [
	["CARRO", "VehicleBody3D com suspensão, tração, portas, faróis, setas e buzina. E para entrar/sair, V alterna a câmera."],
	["AVIÃO", "RigidBody3D com sustentação, arrasto, empuxo e controles de arfagem, rolagem e guinada."],
	["HELICÓPTERO", "RigidBody3D com rotores animados, coletivo, estabilizador e pouso estável."],
]


func _ready() -> void:
	TemaOmega.aplicar(self)
	_construir()


func _construir() -> void:
	var escurecer := ColorRect.new()
	escurecer.color = Color(0, 0, 0, 0.55)
	escurecer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escurecer)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := PanelContainer.new()
	centro.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_top", 22)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_bottom", 22)
	painel.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 12)
	margem.add_child(caixa)
	var titulo := Label.new()
	titulo.text = "VEÍCULOS"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", TemaOmega.VERMELHO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	for item in ITENS:
		var nome := Label.new()
		nome.text = String(item[0])
		nome.add_theme_font_size_override("font_size", 20)
		caixa.add_child(nome)
		var descricao := Label.new()
		descricao.text = String(item[1])
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		descricao.custom_minimum_size = Vector2(560, 0)
		descricao.modulate = Color(0.75, 0.75, 0.8)
		caixa.add_child(descricao)
	var abrir := Button.new()
	abrir.text = "Abrir Medium City (rua com carro)"
	abrir.custom_minimum_size = Vector2(0, 44)
	abrir.pressed.connect(func() -> void:
		UIManager.fechar()
		GameManager.iniciar_mapa("res://scenes/maps/medium_city.tscn"))
	caixa.add_child(abrir)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(0, 42)
	voltar.pressed.connect(func() -> void: UIManager.fechar())
	caixa.add_child(voltar)
