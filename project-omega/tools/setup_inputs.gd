extends SceneTree
## Gera o InputMap do PROJECT OMEGA em project.godot (idempotente).
## Uso: godot --headless --path . --script res://tools/setup_inputs.gd
## Rode novamente sempre que alterar as teclas abaixo.

const TECLAS := {
	"move_forward": [KEY_W],
	"move_back": [KEY_S],
	"move_left": [KEY_A],
	"move_right": [KEY_D],
	"run": [KEY_SHIFT],
	"jump": [KEY_SPACE],
	"crouch": [KEY_CTRL],
	"interact": [KEY_E],
	"ragdoll": [KEY_G],
	"camera_toggle": [KEY_V],
	"pause": [KEY_ESCAPE],
	"accept": [KEY_ENTER],
	"reject": [KEY_ESCAPE],
	"inventory": [KEY_TAB],
	"editor": [KEY_F1],
}


func _init() -> void:
	for acao in TECLAS:
		var eventos: Array = []
		for tecla in TECLAS[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			eventos.append(ev)
		ProjectSettings.set_setting("input/" + acao, {"deadzone": 0.2, "events": eventos})

	# Botão esquerdo do mouse = atirar.
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	ProjectSettings.set_setting("input/shoot", {"deadzone": 0.2, "events": [mouse]})

	var erro := ProjectSettings.save()
	if erro == OK:
		print("[setup_inputs] InputMap salvo em project.godot.")
	else:
		printerr("[setup_inputs] Falha ao salvar project.godot: ", erro)
	quit(0 if erro == OK else 1)
