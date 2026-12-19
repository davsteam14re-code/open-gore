extends Node
## Teste de boot headless: valida autoloads, classes globais e sintese de audio.


func _ready() -> void:
	print("BOOT OK")
	print("Loc: ", Loc.t("play"))
	print("Item: ", ItemDatabase.display_name("pistol_9mm"))
	var s := AudioManager.get_stream("ui_click")
	print("SFX ui_click: ", s.get_length(), "s")
	var mat := MaterialLibrary.get_mat("wall")
	print("Material wall: ", mat.albedo_color)
	print("Mapas: ", GameState.MAPS.keys())
	get_tree().quit()
