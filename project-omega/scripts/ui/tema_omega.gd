class_name TemaOmega
extends RefCounted
## Identidade visual do PROJECT OMEGA: escura, moderna, minimalista, técnica e
## elegante - destaque vermelho, cinza e branco. O Theme é criado uma vez e
## reutilizado por menus, HUD e overlays.

const VERMELHO := Color(0.82, 0.16, 0.12)
const VERMELHO_ESCURO := Color(0.45, 0.09, 0.07)
const CINZA_ESCURO := Color(0.07, 0.07, 0.09)
const CINZA := Color(0.15, 0.15, 0.18)
const CINZA_CLARO := Color(0.55, 0.55, 0.6)
const BRANCO := Color(0.92, 0.92, 0.94)

static var _tema: Theme = null


static func obter() -> Theme:
	if _tema == null:
		_tema = _criar()
	return _tema


## Aplicação num Control (ou num overlay).
static func aplicar(controle: Control) -> void:
	if controle != null:
		controle.theme = obter()


static func _estilo(fundo: Color, borda: Color, largura := 1, raio := 6) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(largura)
	estilo.set_corner_radius_all(raio)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	return estilo


static func _criar() -> Theme:
	var tema := Theme.new()
	tema.default_font_size = 16

	# Texto.
	tema.set_color("font_color", "Label", BRANCO)

	# Botões: cinza escuro com borda, vermelho ao passar/focar.
	tema.set_stylebox("normal", "Button", _estilo(CINZA, Color(0.28, 0.28, 0.32)))
	tema.set_stylebox("hover", "Button", _estilo(Color(0.21, 0.21, 0.25), VERMELHO))
	tema.set_stylebox("pressed", "Button", _estilo(VERMELHO_ESCURO, VERMELHO, 2))
	tema.set_stylebox("focus", "Button", _estilo(Color(0, 0, 0, 0), VERMELHO, 2))
	tema.set_stylebox("disabled", "Button", _estilo(Color(0.1, 0.1, 0.12), Color(0.2, 0.2, 0.22)))
	tema.set_color("font_color", "Button", BRANCO)
	tema.set_color("font_hover_color", "Button", Color(1, 1, 1))
	tema.set_color("font_pressed_color", "Button", Color(1, 0.9, 0.88))

	# Painéis.
	tema.set_stylebox("panel", "PanelContainer", _estilo(Color(0.08, 0.08, 0.1, 0.97), VERMELHO_ESCURO, 1, 10))

	# Campos e listas.
	tema.set_stylebox("normal", "LineEdit", _estilo(Color(0.05, 0.05, 0.07), Color(0.25, 0.25, 0.3)))
	tema.set_color("font_color", "LineEdit", BRANCO)
	tema.set_stylebox("normal", "OptionButton", _estilo(CINZA, Color(0.28, 0.28, 0.32)))
	tema.set_stylebox("hover", "OptionButton", _estilo(Color(0.21, 0.21, 0.25), VERMELHO))
	tema.set_stylebox("panel", "ItemList", _estilo(Color(0.05, 0.05, 0.07), Color(0.22, 0.22, 0.26)))
	tema.set_color("font_color", "ItemList", BRANCO)
	tema.set_color("font_selected_color", "ItemList", Color(1, 1, 1))
	tema.set_stylebox("selected", "ItemList", _estilo(VERMELHO_ESCURO, VERMELHO))

	# Sliders.
	tema.set_stylebox("slider", "HSlider", _estilo(Color(0.18, 0.18, 0.22), Color(0.3, 0.3, 0.34), 1, 3))
	tema.set_stylebox("grabber_area", "HSlider", _estilo(VERMELHO, VERMELHO, 0, 3))

	# Tooltip.
	tema.set_stylebox("panel", "TooltipPanel", _estilo(Color(0.06, 0.06, 0.08), VERMELHO, 1))
	return tema
