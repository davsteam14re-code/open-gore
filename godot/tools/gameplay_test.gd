extends Node
## Smoke test de gameplay: Test Room, armas, portas, ragdoll, painel, inventario.

var room: TestRoom


func _ready() -> void:
	var room_scene: PackedScene = load("res://scenes/environments/test_room.tscn")
	room = room_scene.instantiate()
	add_child(room)
	await get_tree().create_timer(0.8).timeout
	print("PLAYER=", room.player != null, " HUD=", room.hud != null)

	var w := room.player.weapons
	print("WEAPON=", w.current_id, " AMMO=", w.ammo_text())
	w.try_fire()
	await get_tree().create_timer(0.25).timeout
	print("AMMO AFTER SHOT=", w.ammo_text())
	w.equip("machete")
	w.try_fire()
	await get_tree().create_timer(0.3).timeout
	w.equip("pistol_9mm")
	w.reload()
	await get_tree().create_timer(1.4).timeout
	print("AMMO AFTER RELOAD=", w.ammo_text())

	var interactables := get_tree().get_nodes_in_group("interactable")
	print("INTERACTABLES=", interactables.size())
	for it in interactables:
		if it is Door:
			it.interact(room.player)
			print("DOOR TOGGLED")
			break
	await get_tree().create_timer(0.8).timeout

	room.open_panel()
	await get_tree().create_timer(0.3).timeout
	room.spawn_character()
	await get_tree().create_timer(0.4).timeout
	print("DUMMIES=", room.get_dummies().size())
	room.set_dummy_expression("anger")
	room.set_dummy_animation(2.0)
	room.toggle_dummy_ragdoll()
	await get_tree().create_timer(1.0).timeout
	print("DUMMY RAGDOLL=", room.selected_dummy.ragdoll.active, " HIPS=", room.selected_dummy.ragdoll.get_hips_position())
	room.add_object("sphere")
	room.set_gravity(4.0)
	await get_tree().create_timer(0.3).timeout
	print("STATS=", room.get_stats())
	room.hud._inventory.open()
	await get_tree().create_timer(0.3).timeout
	room.hud._inventory.close()
	room.close_panel()
	await get_tree().create_timer(0.3).timeout

	room.player.humanoid.toggle_ragdoll()
	await get_tree().create_timer(1.0).timeout
	print("PLAYER RAGDOLL=", room.player.humanoid.ragdoll.active)
	room.player.humanoid.toggle_ragdoll()
	await get_tree().create_timer(0.5).timeout
	print("PLAYER RECOVERED=", not room.player.humanoid.ragdoll.active)
	print("GAMEPLAY TEST DONE")
	get_tree().quit()
