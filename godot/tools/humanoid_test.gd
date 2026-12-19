extends Node3D
## Teste headless do Humanoid: construcao, animacao, ragdoll e recuperacao.


func _ready() -> void:
	MeshKit.static_box(self, Vector3(20, 0.5, 20), Vector3(0, -0.25, 0), "concrete")
	var h := Humanoid.new()
	h.name = "TestHuman"
	h.is_player = true
	h.config = GameState.character_config.duplicate()
	add_child(h)
	await get_tree().process_frame
	print("BONES=", h.skeleton.get_bone_count())
	print("ANIM=", h.anim_player.current_animation, " len=", h.anim_player.current_animation_length)
	h.set_locomotion(3.0)
	h.set_look_target(Vector3(2, 1.6, -3))
	h.set_expression("anger", 1.0, 2.0)
	await get_tree().create_timer(0.4).timeout
	print("WALK POS=", h.anim_player.current_animation_position)
	h.toggle_ragdoll()
	await get_tree().create_timer(1.2).timeout
	print("RAGDOLL HIPS=", h.ragdoll.get_hips_position())
	print("RAGDOLL ACTIVE=", h.ragdoll.active)
	h.apply_damage(10.0, h.global_position + Vector3(0, 1.4, -0.2), Vector3.FORWARD)
	await get_tree().create_timer(0.6).timeout
	h.toggle_ragdoll()
	await get_tree().create_timer(0.4).timeout
	print("RECOVERED=", not h.ragdoll.active, " HP=", h.health)
	print("HUMANOID TEST DONE")
	get_tree().quit()
