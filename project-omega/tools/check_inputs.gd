extends SceneTree
## Verifica se os eventos gerados casam com as ações do InputMap.

func _init() -> void:
	var falhas := 0
	var testes := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"run": KEY_SHIFT, "jump": KEY_SPACE, "crouch": KEY_CTRL, "interact": KEY_E,
		"ragdoll": KEY_G, "camera_toggle": KEY_V, "pause": KEY_ESCAPE, "accept": KEY_ENTER,
		"reject": KEY_ESCAPE, "inventory": KEY_TAB, "editor": KEY_F1,
	}
	for acao in testes:
		var ev := InputEventKey.new()
		ev.physical_keycode = testes[acao]
		ev.pressed = true
		if not InputMap.event_is_action(ev, acao):
			falhas += 1
			printerr("[TESTE] ação não casou: ", acao)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	if not InputMap.event_is_action(mouse, "shoot"):
		falhas += 1
		printerr("[TESTE] ação não casou: shoot")
	print("[TESTE] InputMap ok" if falhas == 0 else "[TESTE] %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)
