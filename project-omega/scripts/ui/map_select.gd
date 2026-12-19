extends Control
## Seleção de mapa: cartões TEST ROOM, MEDIUM CITY e GRAND VALLEY.

const MAPAS := [
	{"nome": "TEST ROOM", "caminho": "res://scenes/maps/test_room.tscn"},
	{"nome": "MEDIUM CITY", "caminho": "res://scenes/maps/medium_city.tscn"},
	{"nome": "GRAND VALLEY", "caminho": "res://scenes/maps/grand_valley.tscn"},
]


func _ready() -> void:
	$Centro/Painel/Margem/Box/Cartoes/TestRoom/Margem/Box/Jogar.pressed.connect(_jogar.bind(MAPAS[0]["caminho"]))
	$Centro/Painel/Margem/Box/Cartoes/MediumCity/Margem/Box/Jogar.pressed.connect(_jogar.bind(MAPAS[1]["caminho"]))
	$Centro/Painel/Margem/Box/Cartoes/GrandValley/Margem/Box/Jogar.pressed.connect(_jogar.bind(MAPAS[2]["caminho"]))
	$Centro/Painel/Margem/Box/Voltar.pressed.connect(func() -> void: UIManager.fechar())


func _jogar(caminho: String) -> void:
	if not ResourceLoader.exists(caminho):
		DebugManager.erro("[MapSelect] Mapa indisponível: " + caminho)
		return
	SaveManager.registrar_mapa(caminho)
	GameManager.iniciar_mapa(caminho)
