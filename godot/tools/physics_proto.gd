extends Node3D
## PROTÓTIPO DE FÍSICA CORPORAL - um personagem humanoide com:
## equilibrio hibrido (animacao <-> PhysicalBoneSimulator3D.influence), ragdoll,
## recuperacao e objetos fisicos de massas diferentes para interagir.

var h: Humanoid
var cam: Camera3D
var status: Label
var _objects: Array = []
var _yaw := 0.55
var _pitch := 0.28
var _dist := 4.8
var _dragging := false


func _ready() -> void:
	_build_environment()
	_build_character()
	_build_props()
	_build_ui()
	if OS.get_cmdline_user_args().has("--demo"):
		_run_demo()


func _run_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	_on_fall()
	var t := 0.0
	for i in 26:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		print("DEMO t=%.1f state=%s ragdoll=%s influence=%.2f hips_y=%.2f" % [t, h.balance.state_name(), h.ragdoll.active, h.balance.influence, h.ragdoll.get_hips_position().y])
	print("PHYSICS PROTO DONE")
	get_tree().quit()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08080c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a4a55")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color("181820")
	env.fog_density = 0.01
	we.environment = env
	add_child(we)

	MeshKit.static_box(self, Vector3(24, 0.5, 24), Vector3(0, -0.25, 0), "floor_tile", Vector3.ZERO, "ProtoFloor")
	MeshKit.static_box(self, Vector3(24, 6, 0.3), Vector3(0, 3, -8), "wall_dark", Vector3.ZERO, "BackWall")
	MeshKit.static_box(self, Vector3(0.3, 6, 24), Vector3(-8, 3, 0), "wall_dark", Vector3.ZERO, "LeftWall")

	MeshKit.spot(self, Vector3(2, 5.6, 3), Vector3(-55, 20, 0), Color(1.0, 0.93, 0.82), 5.5, 15.0, 55.0, true)
	MeshKit.omni(self, Vector3(-3, 2.2, -2), Color(1.0, 0.25, 0.15), 1.8, 8.0, false)
	MeshKit.omni(self, Vector3(3.5, 2.0, 2), Color(0.5, 0.65, 1.0), 1.0, 8.0, false)


func _build_character() -> void:
	h = Humanoid.new()
	h.name = "ProtoHuman"
	h.position = Vector3(0, 0.1, 0)
	add_child(h)
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true


func _build_props() -> void:
	_objects.append(BreakableProp.create(self, Vector3(0.7, 0.7, 0.7), Vector3(-2.2, 0.4, 0.6), "cardboard", 4.0, 30.0))
	_objects.append(BreakableProp.create(self, Vector3(0.7, 0.7, 0.7), Vector3(-2.2, 1.2, 0.6), "wood", 6.0, 40.0))
	_objects.append(MeshKit.rigid_sphere(self, 0.35, Vector3(2.4, 0.4, 0.8), "metal", 14.0, "HeavyBall"))
	_objects.append(MeshKit.rigid_cylinder(self, 0.3, 0.9, Vector3(1.6, 0.5, -1.6), "can", 9.0, Vector3.ZERO, "Barrel"))
	_objects.append(MeshKit.rigid_box(self, Vector3(0.5, 0.5, 0.5), Vector3(0.9, 2.4, 0.4), "metal_dark", 8.0))


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -390
	panel.offset_right = -24
	panel.offset_top = 24
	panel.offset_bottom = -24
	panel.theme = UIFactory.build_theme()
	layer.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UIFactory.accent_label("FÍSICA CORPORAL // PROTÓTIPO", 12))
	v.add_child(UIFactory.label("EQUILÍBRIO HÍBRIDO", 26))
	v.add_child(UIFactory.hline())

	status = UIFactory.label("-", 13, UIFactory.MUTED)
	v.add_child(status)
	v.add_child(UIFactory.separator(6))

	_btn(v, "DESEQUILIBRAR (LEVE)", _on_stagger)
	_btn(v, "QUEDA (FORTE)", _on_fall)
	_btn(v, "LEVANTAR", _on_getup)
	v.add_child(UIFactory.separator(4))
	_btn(v, "EMPURRAR CAIXA PESADA", _on_push_box)
	_btn(v, "ADICIONAR CAIXA", _on_add_box)
	_btn(v, "REINICIAR", _on_reset)
	v.add_child(UIFactory.separator(6))
	v.add_child(UIFactory.label("Arraste na cena para orbitar  •  scroll = zoom", 11, UIFactory.MUTED))
	v.add_child(UIFactory.label("G: desequilibrar / levantar no jogo", 11, UIFactory.MUTED))


func _btn(parent: VBoxContainer, text: String, action: Callable) -> Button:
	var b := UIFactory.button(text)
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		action.call()
	)
	parent.add_child(b)
	return b


func _process(_delta: float) -> void:
	if h and status:
		status.text = "ESTADO: %s\nRAGDOLL: %s\nINFLUÊNCIA FÍSICA: %.2f\nHIPS Y: %.2f m" % [
			h.balance.state_name(),
			"ATIVO" if h.ragdoll.active else "INATIVO",
			h.balance.influence,
			h.ragdoll.get_hips_position().y,
		]
	if cam:
		var target := h.global_position + Vector3(0, 1.0, 0) if h else Vector3(0, 1.0, 0)
		var offset := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist
		cam.global_position = target + offset
		cam.look_at(target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_dist = maxf(2.2, _dist - 0.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_dist = minf(9.0, _dist + 0.4)
	elif event is InputEventMouseMotion and _dragging:
		_yaw -= event.relative.x * 0.006
		_pitch = clampf(_pitch + event.relative.y * 0.004, 0.02, 1.2)


func _on_stagger() -> void:
	if h and not h.ragdoll.active:
		h.balance.lose_balance(0.6, Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)))


func _on_fall() -> void:
	if h and not h.ragdoll.active:
		h.balance.lose_balance(1.7, Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)))


func _on_getup() -> void:
	if h:
		h.balance.start_recover()


func _on_push_box() -> void:
	var b := MeshKit.rigid_box(self, Vector3(0.8, 0.8, 0.8), Vector3(0, 1.2, 3.0), "wood", 12.0)
	b.linear_velocity = Vector3(0, 0, -8)
	_objects.append(b)


func _on_add_box() -> void:
	var b := MeshKit.rigid_box(self, Vector3(0.6, 0.6, 0.6), Vector3(randf_range(-1, 1), 2.8, randf_range(-0.5, 0.5)), "cardboard", 5.0)
	_objects.append(b)


func _on_reset() -> void:
	for o in _objects:
		if is_instance_valid(o):
			o.queue_free()
	_objects.clear()
	if h:
		if h.ragdoll.active:
			h.revive()
		h.global_position = Vector3(0, 0.1, 0)


func demo_balance() -> void:
	await get_tree().create_timer(0.6).timeout
	if h:
		h.balance.lose_balance(1.6, Vector3(0.8, 0.1, -0.4))
