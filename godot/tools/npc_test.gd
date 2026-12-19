extends Node3D
## Teste do sistema de NPCs: estados variados, ragdoll hibrido, recuperacao,
## comportamento e otimizacao. Roda com --demo para validacao headless.

var npcs: Array[NPC] = []
var status_box: VBoxContainer
var cam: Camera3D
var _look_anchor: Node3D


func _ready() -> void:
	_build_environment()
	_spawn_npcs()
	_build_ui()
	if OS.get_cmdline_user_args().has("--demo"):
		_run_demo()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0a0e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a4a55")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color("17171f")
	env.fog_density = 0.012
	we.environment = env
	add_child(we)

	MeshKit.static_box(self, Vector3(30, 0.5, 30), Vector3(0, -0.25, 0), "floor_tile", Vector3.ZERO, "Floor")
	MeshKit.static_box(self, Vector3(30, 7, 0.3), Vector3(0, 3.5, -12), "wall_dark", Vector3.ZERO, "BackWall")
	MeshKit.spot(self, Vector3(0, 6.0, 4.0), Vector3(-55, 0, 0), Color(1.0, 0.93, 0.82), 6.0, 18.0, 60.0, true)
	MeshKit.omni(self, Vector3(-4, 2.5, -2), Color(1.0, 0.3, 0.2), 1.5, 8.0, false)
	MeshKit.omni(self, Vector3(4, 2.5, 1), Color(0.5, 0.65, 1.0), 1.1, 9.0, false)

	cam = Camera3D.new()
	cam.fov = 50.0
	cam.position = Vector3(0, 2.3, 8.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.current = true

	_look_anchor = Node3D.new()
	_look_anchor.position = Vector3(0, 1.6, 5.0)
	add_child(_look_anchor)


func _spawn_npcs() -> void:
	var positions := [
		Vector3(-4.5, 0.1, 1.0), Vector3(-1.8, 0.1, 2.2), Vector3(1.0, 0.1, 1.4),
		Vector3(3.8, 0.1, 2.4), Vector3(-4.0, 0.1, -2.2), Vector3(-1.0, 0.1, -2.8),
		Vector3(2.2, 0.1, -2.0), Vector3(5.0, 0.1, -0.6),
	]
	var states := ["idle", "walk", "sit", "kneel", "lie", "run", "idle", "walk"]
	for i in positions.size():
		var n := NPC.new()
		n.name = "NPC_%d" % (i + 1)
		n.position = positions[i]
		n.wander_radius = 2.8
		add_child(n)
		n.setup(_look_anchor)
		npcs.append(n)
		n._set_state(states[i])
	# dois NPCs entram em ragdoll logo depois e um se recupera
	await get_tree().create_timer(0.8).timeout
	if npcs.size() > 5:
		npcs[5]._set_state("ragdoll")
	await get_tree().create_timer(0.8).timeout
	if npcs.size() > 7:
		npcs[7]._set_state("ragdoll")


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 20
	panel.offset_right = 360
	panel.offset_top = 20
	panel.offset_bottom = -20
	panel.theme = UIFactory.build_theme()
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	v.add_child(UIFactory.accent_label("NPC SYSTEM // TESTE", 12))
	v.add_child(UIFactory.label("ESTADOS & RAGDOLL", 24))
	v.add_child(UIFactory.hline())
	status_box = VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 3)
	v.add_child(status_box)
	v.add_child(UIFactory.separator(4))
	_btn(v, "RAGDOLL EM TODOS", func() -> void:
		for n in npcs:
			if is_instance_valid(n) and not n.humanoid.ragdoll.active:
				n._set_state("ragdoll")
	)
	_btn(v, "RECUPERAR TODOS", func() -> void:
		for n in npcs:
			if is_instance_valid(n) and n.humanoid.ragdoll.active:
				n._set_state("recover")
	)
	_btn(v, "RESETAR POSIÇÕES", func() -> void:
		for n in npcs:
			if is_instance_valid(n):
				if n.humanoid.ragdoll.active:
					n.humanoid.revive()
				n._set_state("idle")
	)
	v.add_child(UIFactory.separator(4))
	v.add_child(UIFactory.label("Estados independentes + recuperacao\nautomatica apos ragdoll.", 11, UIFactory.MUTED))


func _btn(parent: VBoxContainer, text: String, action: Callable) -> Button:
	var b := UIFactory.button(text)
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _process(_delta: float) -> void:
	if status_box == null:
		return
	for c in status_box.get_children():
		c.queue_free()
	for i in npcs.size():
		var n := npcs[i]
		if not is_instance_valid(n):
			continue
		var rag := "RAGDOLL" if n.humanoid.ragdoll.active else n.humanoid.balance.state_name()
		status_box.add_child(UIFactory.label("%02d  %-9s  %s" % [i + 1, n.state.to_upper(), rag], 11, UIFactory.MUTED))


func _run_demo() -> void:
	await get_tree().create_timer(1.0).timeout
	_print_states("t=1.0")
	await get_tree().create_timer(2.5).timeout
	_print_states("t=3.5")
	await get_tree().create_timer(2.5).timeout
	_print_states("t=6.0")
	print("NPC TEST DONE")
	get_tree().quit()


func _print_states(tag: String) -> void:
	var parts: Array = []
	for n in npcs:
		if is_instance_valid(n):
			parts.append("%s:%s/%s" % [n.name, n.state, n.humanoid.balance.state_name()])
	print("NPC ", tag, " ", ", ".join(parts))
