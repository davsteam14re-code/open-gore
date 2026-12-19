class_name ControlPanelUI
extends CanvasLayer
## UI do painel de controle do Test Room: personagens, animacoes, expressoes,
## camera, gravidade, spawn de objetos e estatisticas.

var room: Node

var _panel: PanelContainer
var _chars: VBoxContainer
var _stats: Label
var _camera_label: Label
var _gravity: HSlider
var _gravity_val: Label


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func open(r: Node) -> void:
	room = r
	visible = true
	_refresh_chars()
	if room:
		_gravity.set_value_no_signal(room.get_gravity())
		_gravity_val.text = "%.1f m/s²" % room.get_gravity()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	if not visible or room == null:
		return
	var st: Dictionary = room.get_stats()
	_stats.text = "FPS %d      CORPOS %d      PERSONAGENS %d" % [st["fps"], st["bodies"], st["characters"]]
	if room.player:
		_camera_label.text = "CÂMERA: " + room.player.camera_rig.mode_name()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIFactory.build_theme()
	add_child(root)

	var margin := MarginContainer.new()
	margin.anchor_left = 1.0
	margin.anchor_right = 1.0
	margin.anchor_top = 0.0
	margin.anchor_bottom = 1.0
	margin.offset_left = -570
	margin.offset_right = -24
	margin.offset_top = 24
	margin.offset_bottom = -24
	root.add_child(margin)

	_panel = PanelContainer.new()
	margin.add_child(_panel)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 18)
	inner.add_theme_constant_override("margin_right", 18)
	inner.add_theme_constant_override("margin_top", 14)
	inner.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(inner)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	inner.add_child(v)

	var header := HBoxContainer.new()
	v.add_child(header)
	var title := UIFactory.label(Loc.t("control_panel"), 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := UIFactory.button("✕", 40)
	close.custom_minimum_size = Vector2(40, 34)
	close.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if room:
			room.close_panel()
	)
	header.add_child(close)
	v.add_child(UIFactory.hline())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)

	_section(content, "PERSONAGENS")
	_chars = VBoxContainer.new()
	_chars.add_theme_constant_override("separation", 4)
	content.add_child(_chars)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	content.add_child(row1)
	_btn(row1, Loc.t("spawn_character"), func() -> void: room.spawn_character(); _refresh_chars())
	_btn(row1, Loc.t("clear_characters"), func() -> void: room.clear_characters(); _refresh_chars())

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	content.add_child(row2)
	_btn(row2, Loc.t("clear_objects"), func() -> void: room.clear_objects())
	_btn(row2, "LIMPAR SANGUE", func() -> void: GoreManager.clear_world_gore())
	var row2b := HBoxContainer.new()
	content.add_child(row2b)
	_btn(row2b, Loc.t("reset_simulation"), func() -> void: room.reset_simulation(); _refresh_chars())

	_section(content, Loc.t("test_animations"))
	var anim_row := HBoxContainer.new()
	anim_row.add_theme_constant_override("separation", 6)
	content.add_child(anim_row)
	_btn(anim_row, Loc.t("idle"), func() -> void: room.set_dummy_animation(0.0); _refresh_chars())
	_btn(anim_row, Loc.t("walk"), func() -> void: room.set_dummy_animation(2.0); _refresh_chars())
	_btn(anim_row, Loc.t("run"), func() -> void: room.set_dummy_animation(5.5); _refresh_chars())
	_btn(anim_row, Loc.t("ragdoll"), func() -> void: room.toggle_dummy_ragdoll(); _refresh_chars())

	_section(content, Loc.t("expression"))
	var expr_row := HBoxContainer.new()
	expr_row.add_theme_constant_override("separation", 4)
	content.add_child(expr_row)
	for e in [["neutral", "neutral"], ["fear", "fear"], ["pain", "pain"], ["anger", "anger"], ["surprise", "surprise"]]:
		_btn(expr_row, Loc.t(e[1]), func() -> void: room.set_dummy_expression(e[0]))

	_section(content, "CÂMERA")
	_camera_label = UIFactory.label("-", 13, UIFactory.MUTED)
	content.add_child(_camera_label)
	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 6)
	content.add_child(cam_row)
	_btn(cam_row, "1ª PESSOA", func() -> void: room.set_camera("first"))
	_btn(cam_row, "3ª PESSOA", func() -> void: room.set_camera("third"))
	_btn(cam_row, "LIVRE", func() -> void: room.set_camera("free"))

	_section(content, "FÍSICA")
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 8)
	content.add_child(grow)
	grow.add_child(UIFactory.label(Loc.t("physics_gravity"), 14, UIFactory.MUTED))
	_gravity = UIFactory.slider(9.8, 0.0, 20.0, 0.5)
	_gravity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gravity.value_changed.connect(func(val: float) -> void:
		_gravity_val.text = "%.1f m/s²" % val
		if room:
			room.set_gravity(val)
	)
	grow.add_child(_gravity)
	_gravity_val = UIFactory.label("9.8 m/s²", 13)
	grow.add_child(_gravity_val)

	var obj_row := HBoxContainer.new()
	obj_row.add_theme_constant_override("separation", 6)
	content.add_child(obj_row)
	_btn(obj_row, "ESFERA", func() -> void: room.add_object("sphere"))
	_btn(obj_row, "CAIXA", func() -> void: room.add_object("box"))
	_btn(obj_row, "BARRIL", func() -> void: room.add_object("barrel"))

	_section(content, "ESTATÍSTICAS")
	_stats = UIFactory.label("FPS -", 13, UIFactory.MUTED)
	content.add_child(_stats)


func _section(parent: VBoxContainer, text: String) -> void:
	parent.add_child(UIFactory.separator(4))
	parent.add_child(UIFactory.accent_label(text, 12))
	parent.add_child(UIFactory.hline())


func _btn(parent: HBoxContainer, text: String, action: Callable) -> Button:
	var b := UIFactory.button(text)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		action.call()
	)
	parent.add_child(b)
	return b


func _refresh_chars() -> void:
	if _chars == null or room == null:
		return
	for c in _chars.get_children():
		c.queue_free()
	var ds: Array = room.get_dummies()
	if ds.is_empty():
		_chars.add_child(UIFactory.label("Nenhum personagem. Crie um.", 13, UIFactory.MUTED))
		return
	for d in ds:
		var rag := "RAGDOLL" if d.ragdoll.active else "EM PÉ"
		var b := UIFactory.button("%s  •  HP %d  •  %s" % [d.name, int(d.health), rag])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 13)
		if d == room.selected_dummy:
			b.add_theme_color_override("font_color", UIFactory.ACCENT)
			b.text = "▶ " + b.text
		b.pressed.connect(func() -> void:
			room.select_dummy(d)
			AudioManager.play_ui("ui_click")
			_refresh_chars()
		)
		_chars.add_child(b)
