class_name MainMenu
extends Control
## Menu principal cinematografico com fundo 3D animado (SubViewport), vitrine do
## personagem e telas integradas: mapas, personagens, ferramentas, configuracoes,
## creditos. Tudo funcional e persistente.

const PREVIEWS := {
	"test_room": "res://assets/icons/map_test_room.png",
	"medium_city": "res://assets/icons/map_city.png",
}

var _stage: Node3D
var _stage_char: Humanoid
var _stage_cam: Camera3D
var _cam_angle := 0.7
var _cam_dist := 3.9
var _target_dist := 3.9

var _main_col: VBoxContainer
var _content_panel: PanelContainer
var _content_vbox: VBoxContainer
var _screen_title: Label
var _back_btn: Button
var _current := ""
var _loading: Control
var _loading_label: Label
var _status_label: Label
var _swatches: Dictionary = {}
var _config_preview: Dictionary = {}
var _dragging_stage := false
var _orbit_hold := 0.0


func _ready() -> void:
	Loc.language = Settings.language
	_config_preview = GameState.character_config.duplicate()
	_build_stage()
	_build_overlay()
	_build_ui()
	_build_loading()
	AudioManager.play_music("music_menu", -14.0)
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()


func _process(delta: float) -> void:
	if _orbit_hold > 0.0:
		_orbit_hold -= delta
	else:
		_cam_angle += delta * 0.07
	_cam_dist = lerpf(_cam_dist, _target_dist, 1.0 - exp(-delta * 3.0))
	if _stage_cam and _stage_char:
		var pos := Vector3(sin(_cam_angle) * _cam_dist, 1.65 + sin(_cam_angle * 0.7) * 0.12, cos(_cam_angle) * _cam_dist)
		_stage_cam.position = pos
		_stage_cam.look_at(Vector3(0, 1.08, 0), Vector3.UP)
		_stage_char.set_look_target(_stage_cam.global_position)
		if _stage_char.ragdoll and not _stage_char.ragdoll.active:
			var dir := _stage_cam.global_position - _stage_char.global_position
			dir.y = 0.0
			var target_yaw := atan2(-dir.x, -dir.z)
			_stage_char.rotation.y = lerp_angle(_stage_char.rotation.y, target_yaw, 1.0 - exp(-delta * 2.2))


# ================================================================== palco 3D

func _build_stage() -> void:
	var container := SubViewportContainer.new()
	container.name = "Background3D"
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.stretch_shrink = 2
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)

	var vp := SubViewport.new()
	vp.name = "MenuViewport"
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(vp)

	_stage = Node3D.new()
	_stage.name = "Stage"
	vp.add_child(_stage)

	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("06060a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("4a4a55")
	e.ambient_light_energy = 0.65
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color("1a1620")
	e.fog_density = 0.02
	we.environment = e
	_stage.add_child(we)

	MeshKit.static_box(_stage, Vector3(22, 0.3, 22), Vector3(0, -0.15, 0), "metal_dark", Vector3.ZERO, "StageFloor")
	MeshKit.cylinder(_stage, 2.3, 0.24, Vector3(0, 0.0, 0), "metal", Vector3.ZERO, "StagePlatform", 32)
	MeshKit.cylinder(_stage, 2.1, 0.26, Vector3(0, 0.01, 0), "floor_tile", Vector3.ZERO, "StagePlatformTop", 32)
	MeshKit.box(_stage, Vector3(16, 6, 0.3), Vector3(0, 3, -5.5), "wall_dark")
	for i in 5:
		MeshKit.box(_stage, Vector3(0.08, 5.0, 0.12), Vector3(-6.0 + i * 3.0, 2.6, -5.3), "metal_dark")
	MeshKit.box(_stage, Vector3(15.8, 0.08, 0.12), Vector3(0, 1.0, -5.3), "accent")
	MeshKit.box(_stage, Vector3(15.8, 0.04, 0.12), Vector3(0, 4.4, -5.3), "metal")
	# caixas de cenario
	MeshKit.static_box(_stage, Vector3(1.2, 1.2, 1.2), Vector3(-4.2, 0.6, -2.0), "cardboard", Vector3(0, 20, 0), "Crate")
	MeshKit.static_box(_stage, Vector3(1.0, 1.0, 1.0), Vector3(-3.5, 1.6, -2.2), "cardboard", Vector3(0, -12, 0), "Crate")
	MeshKit.static_box(_stage, Vector3(1.4, 1.0, 0.9), Vector3(4.0, 0.5, -2.4), "wood", Vector3(0, 30, 0), "Crate")
	MeshKit.cylinder(_stage, 0.45, 1.0, Vector3(4.6, 0.5, -1.2), "can", Vector3.ZERO, "Barrel", 16)

	var spot := MeshKit.spot(_stage, Vector3(0, 5.5, 2.0), Vector3(-58, 0, 0), Color(1.0, 0.94, 0.84), 8.0, 15.0, 48.0, true)
	spot.shadow_enabled = true
	MeshKit.omni(_stage, Vector3(-3.0, 2.0, -2.0), Color(1.0, 0.2, 0.12), 1.6, 7.0, false)
	MeshKit.omni(_stage, Vector3(3.2, 2.2, 1.6), Color(0.45, 0.65, 1.0), 1.4, 8.0, false)
	MeshKit.omni(_stage, Vector3(1.2, 2.4, 3.2), Color(1.0, 0.9, 0.78), 2.2, 8.0, false)

	_stage_cam = Camera3D.new()
	_stage_cam.fov = 48.0
	_stage_cam.position = Vector3(0, 1.7, 4.8)
	_stage.add_child(_stage_cam)
	_stage_cam.current = true

	_stage_char = Humanoid.new()
	_stage_char.name = "MenuCharacter"
	_stage_char.config = _config_preview.duplicate()
	_stage_char.position = Vector3(0, 0.12, 0)
	_stage.add_child(_stage_char)
	_stage_char.set_expression("neutral", 1.0, 0.1)


# ================================================================== overlay

func _build_overlay() -> void:
	var gradient := ColorRect.new()
	gradient.name = "GradientOverlay"
	gradient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gradient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = load("res://assets/materials/ui_gradient.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = shader
	gradient.material = sm
	add_child(gradient)


# ================================================================== UI base

func _build_ui() -> void:
	var ui := Control.new()
	ui.name = "UI"
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.theme = UIFactory.build_theme()
	add_child(ui)

	_main_col = VBoxContainer.new()
	_main_col.name = "MainColumn"
	_main_col.anchor_left = 0.0
	_main_col.anchor_top = 0.5
	_main_col.anchor_right = 0.0
	_main_col.anchor_bottom = 0.5
	_main_col.offset_left = 64
	_main_col.offset_right = 500
	_main_col.offset_top = -330
	_main_col.offset_bottom = 330
	_main_col.add_theme_constant_override("separation", 6)
	ui.add_child(_main_col)

	var kicker := UIFactory.accent_label("LAB 07  //  SIMULATION SUITE", 13)
	_main_col.add_child(kicker)
	var logo := Label.new()
	logo.text = "ADVANCED\nPHYSICS\nSANDBOX"
	logo.add_theme_font_size_override("font_size", 46)
	logo.add_theme_color_override("font_color", UIFactory.TEXT)
	logo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	logo.add_theme_constant_override("shadow_offset_y", 4)
	_main_col.add_child(logo)
	var sub := UIFactory.label("Física • Ragdoll • Gore • Sandbox", 15, UIFactory.MUTED)
	_main_col.add_child(sub)
	var line := ColorRect.new()
	line.color = UIFactory.ACCENT
	line.custom_minimum_size = Vector2(72, 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_main_col.add_child(line)
	_main_col.add_child(UIFactory.separator(12))

	_mk_button(Loc.t("play"), func() -> void: _start_map(GameState.current_map), _main_col)
	_mk_button(Loc.t("map_select"), func() -> void: _show_screen("maps"), _main_col)
	_mk_button(Loc.t("characters"), func() -> void: _show_screen("characters"), _main_col)
	_mk_button(Loc.t("tools"), func() -> void: _show_screen("tools"), _main_col)
	_mk_button(Loc.t("settings"), func() -> void: _show_screen("settings"), _main_col)
	_mk_button(Loc.t("credits"), func() -> void: _show_screen("credits"), _main_col)
	_mk_button(Loc.t("quit"), func() -> void: get_tree().quit(), _main_col)

	# painel de conteudo (mapas, personagens, ferramentas, config, creditos)
	_content_panel = PanelContainer.new()
	_content_panel.name = "ContentPanel"
	_content_panel.anchor_top = 0.0
	_content_panel.anchor_bottom = 1.0
	_content_panel.visible = false
	ui.add_child(_content_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_content_panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	v.add_child(header)
	_back_btn = UIFactory.button("‹ " + Loc.t("back"), 120)
	_back_btn.custom_minimum_size = Vector2(120, 36)
	_back_btn.add_theme_font_size_override("font_size", 14)
	_back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_back")
		_close_screen()
	)
	header.add_child(_back_btn)
	_screen_title = UIFactory.label("", 22)
	_screen_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_screen_title)
	v.add_child(UIFactory.hline())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_right", 20)
	scroll.add_child(content_margin)
	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 10)
	content_margin.add_child(_content_vbox)

	# rodape
	var footer := UIFactory.label("v0.1.0  ·  Godot 4.8  ·  Compatibility (OpenGL)", 11, UIFactory.MUTED)
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = 24
	footer.offset_top = -30
	footer.offset_right = 600
	footer.offset_bottom = -10
	ui.add_child(footer)
	var hint := UIFactory.label("Mouse + teclado  ·  Assets 100% procedurais", 11, UIFactory.MUTED)
	hint.anchor_left = 1.0
	hint.anchor_top = 1.0
	hint.anchor_right = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -400
	hint.offset_right = -24
	hint.offset_top = -30
	hint.offset_bottom = -10
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.add_child(hint)


func _build_loading() -> void:
	_loading = Control.new()
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.visible = false
	add_child(_loading)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.014, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var spinner := LoadingSpinner.new()
	spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(spinner)
	_loading_label = UIFactory.label(Loc.t("loading"), 20)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_loading_label)
	var sub := UIFactory.label("Preparando simulação...", 12, UIFactory.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)


func _apply_layout() -> void:
	var vp := get_viewport_rect().size
	var narrow := vp.x < 980
	_main_col.offset_left = 40 if narrow else 64
	_main_col.offset_right = minf(500 if not narrow else vp.x - 40, vp.x - 30)
	_content_panel.offset_left = 40 if narrow else 64
	_content_panel.offset_right = minf(720.0, vp.x - (40 if narrow else 64))
	_content_panel.offset_top = 40
	_content_panel.offset_bottom = -56
	for b in _main_col.get_children():
		if b is Button:
			b.custom_minimum_size.x = minf(320.0, vp.x - 100.0)
			b.custom_minimum_size.y = 42


# ================================================================== navegacao

func _mk_button(text: String, action: Callable, parent: Node, min_w: float = 320.0) -> Button:
	var b := UIFactory.button(text, min_w)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_entered.connect(func() -> void: AudioManager.play_ui("ui_hover", -14.0))
	b.focus_entered.connect(func() -> void: AudioManager.play_ui("ui_hover", -16.0))
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		action.call()
	)
	parent.add_child(b)
	return b


func _show_screen(id: String) -> void:
	var screen_changed := _current != id
	_current = id
	_main_col.visible = false
	_content_panel.visible = true
	_back_btn.visible = true
	for c in _content_vbox.get_children():
		c.queue_free()
	match id:
		"maps": _screen_maps()
		"characters": _screen_characters()
		"tools": _screen_tools()
		"settings": _screen_settings()
		"credits": _screen_credits()
	if screen_changed:
		_target_dist = 2.5 if id == "characters" else 3.9
	_content_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_content_panel, "modulate:a", 1.0, 0.18)


func _close_screen() -> void:
	_current = ""
	_content_panel.visible = false
	_main_col.visible = true
	_target_dist = 3.9
	if _stage_char and _stage_char.ragdoll.active:
		_stage_char.revive()


func _unhandled_input(event: InputEvent) -> void:
	if _current == "characters":
		_handle_stage_input(event)
	if event.is_action_pressed("pause") and _current != "":
		_close_screen()
		get_viewport().set_input_as_handled()


func _handle_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var over_panel := _content_panel.get_global_rect().has_point(mb.global_position)
			_dragging_stage = mb.pressed and not over_panel
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_dist = clampf(_target_dist - 0.35, 1.7, 6.0)
			_orbit_hold = 3.0
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_dist = clampf(_target_dist + 0.35, 1.7, 6.0)
			_orbit_hold = 3.0
	elif event is InputEventMouseMotion and _dragging_stage:
		var mm := event as InputEventMouseMotion
		_cam_angle -= mm.relative.x * 0.008
		_orbit_hold = 3.0


func _section(title: String) -> void:
	_content_vbox.add_child(UIFactory.separator(6))
	_content_vbox.add_child(UIFactory.accent_label(title, 12))
	_content_vbox.add_child(UIFactory.hline())


# ================================================================== tela: mapas

func _screen_maps() -> void:
	_screen_title.text = Loc.t("map_select").to_upper()
	_content_vbox.add_child(UIFactory.label("Dois cenários principais, carregamento separado e recursos liberados ao trocar.", 13, UIFactory.MUTED))
	for id in ["test_room", "medium_city"]:
		_content_vbox.add_child(_map_card(id))


func _map_card(id: String) -> Control:
	var panel := PanelContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(210, 132)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.texture = _preview_texture(id)
	h.add_child(preview)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	v.add_child(UIFactory.accent_label(str(GameState.MAPS[id]["tag"]), 11))
	v.add_child(UIFactory.label(Loc.t(GameState.MAPS[id]["name_key"]), 24))
	var desc := UIFactory.label(Loc.t(GameState.MAPS[id]["desc_key"]), 13, UIFactory.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var enter := _mk_button(Loc.t("enter"), func() -> void: _start_map(id), v, 0)
	enter.custom_minimum_size = Vector2(0, 36)
	enter.add_theme_font_size_override("font_size", 15)
	return panel


func _preview_texture(id: String) -> Texture2D:
	var path: String = PREVIEWS.get(id, "")
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	var grad := Gradient.new()
	grad.set_color(0, Color("1a1016"))
	grad.set_color(1, Color("5a2018") if id == "test_room" else Color("182430"))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 1)
	tex.width = 512
	tex.height = 320
	return tex


func _start_map(id: String) -> void:
	_loading.visible = true
	_loading_label.text = Loc.t("loading") + "  •  " + Loc.t(GameState.MAPS[id]["name_key"])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(0.2).timeout
	GameState.start_game(id)


# ================================================================== tela: personagens

func _screen_characters_legacy() -> void:
	_screen_title.text = Loc.t("characters").to_upper()
	_content_vbox.add_child(UIFactory.label("Personalize o sujeito da simulação. O preview 3D à direita reage em tempo real.", 13, UIFactory.MUTED))

	_color_row("PELE", "skin", ["c98d6b", "8a5a44", "e0b090", "6a4030", "f0c8a8"])
	_color_row("CABELO", "hair", ["221913", "3a2a1a", "6a4a2a", "b08040", "d8d0c0", "8a2020"])
	_color_row("JAQUETA", "jacket", ["26282e", "3a4a5a", "4a2a2a", "2a3a2a", "5a4a3a", "141414"])
	_color_row("CAMISA", "shirt", ["6d2530", "2b4a66", "3a5a3a", "6a5a2a", "3a3a44", "7a3a5a"])
	_color_row("CALÇA", "pants", ["2c2e33", "1e2024", "3a3a2a", "2a3040", "4a3a2a"])

	_section(Loc.t("expression"))
	var expr_row := HBoxContainer.new()
	expr_row.add_theme_constant_override("separation", 6)
	_content_vbox.add_child(expr_row)
	for e in [["neutral", "neutral"], ["fear", "fear"], ["pain", "pain"], ["anger", "anger"], ["surprise", "surprise"]]:
		var b := UIFactory.button(Loc.t(e[1]))
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			if _stage_char:
				_stage_char.set_expression(e[0], 1.0, 4.0)
		)
		expr_row.add_child(b)

	_section(Loc.t("animation"))
	var anim_row := HBoxContainer.new()
	anim_row.add_theme_constant_override("separation", 6)
	_content_vbox.add_child(anim_row)
	for a in [["idle", 0.0], ["walk", 2.0], ["run", 5.5]]:
		var b := UIFactory.button(Loc.t(a[0]))
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			if _stage_char:
				if _stage_char.ragdoll.active:
					_stage_char.revive()
				_stage_char.set_locomotion(a[1])
		)
		anim_row.add_child(b)
	var rag := UIFactory.button(Loc.t("ragdoll"))
	rag.custom_minimum_size = Vector2(0, 34)
	rag.add_theme_font_size_override("font_size", 12)
	rag.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if _stage_char:
			_stage_char.toggle_ragdoll()
	)
	anim_row.add_child(rag)

	_content_vbox.add_child(UIFactory.separator(6))
	var save := UIFactory.button(Loc.t("save_config"))
	save.pressed.connect(func() -> void:
		GameState.character_config = _config_preview.duplicate()
		GameState.save_character_config()
		AudioManager.play_ui("pickup", -6.0)
		if _status_label:
			_status_label.text = Loc.t("saved")
			var tw := create_tween()
			tw.tween_interval(1.6)
			tw.tween_property(_status_label, "modulate:a", 0.0, 0.5)
	)
	_content_vbox.add_child(save)
	_status_label = UIFactory.accent_label("", 12)
	_content_vbox.add_child(_status_label)


func _color_row(label_text: String, key: String, palette: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(row)
	var l := UIFactory.label(label_text, 13, UIFactory.MUTED)
	l.custom_minimum_size = Vector2(90, 0)
	row.add_child(l)
	for hex in palette:
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		b.tooltip_text = "#" + hex
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(hex)
		sb.set_corner_radius_all(16)
		var selected: bool = str(_config_preview.get(key, "")) == hex
		sb.border_color = Color.WHITE if selected else Color(1, 1, 1, 0.15)
		sb.set_border_width_all(2 if selected else 1)
		b.add_theme_stylebox_override("normal", sb)
		var hover := sb.duplicate()
		hover.border_color = UIFactory.ACCENT
		b.add_theme_stylebox_override("hover", hover)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click", -10.0)
			_config_preview[key] = hex
			GameState.character_config[key] = hex
			if _stage_char:
				_stage_char.set_config(_config_preview)
			_show_screen("characters")
		)
		row.add_child(b)


# ================================================================== tela: ferramentas

func _screen_tools() -> void:
	_screen_title.text = Loc.t("tools").to_upper()
	var cur := UIFactory.label("Equipada: " + ItemDatabase.display_name(GameState.equipped_weapon), 13, UIFactory.MUTED)
	_content_vbox.add_child(cur)
	for cat in ["weapons", "melee"]:
		_section(ItemDatabase.category_name(cat))
		for id in ItemDatabase.ids_in_category(cat):
			_content_vbox.add_child(_weapon_row(id, cur))


func _weapon_row(id: String, title_label: Label) -> Control:
	var def := ItemDatabase.get_item(id)
	var panel := PanelContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(86, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var path: String = def.get("icon", "")
	if path != "" and ResourceLoader.exists(path):
		icon.texture = load(path) as Texture2D
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UIFactory.label(ItemDatabase.display_name(id), 17))
	var stats := "Dano %.0f  ·  Cadência %.1f/s" % [float(def.get("damage", 0)), float(def.get("fire_rate", 0))]
	if int(def.get("mag", 0)) > 0:
		stats += "  ·  Pente %d" % int(def.get("mag", 0))
	v.add_child(UIFactory.label(stats, 12, UIFactory.MUTED))
	var b := UIFactory.button("EQUIPADO" if GameState.equipped_weapon == id else Loc.t("equip"), 100)
	b.custom_minimum_size = Vector2(100, 34)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		GameState.equipped_weapon = id
		title_label.text = "Equipada: " + ItemDatabase.display_name(id)
		_show_screen("tools")
	)
	h.add_child(b)
	return panel


# ================================================================== tela: configuracoes

func _screen_settings() -> void:
	_screen_title.text = Loc.t("settings").to_upper()

	var gfx := UIFactory.option([Loc.t("low"), Loc.t("medium"), Loc.t("high"), Loc.t("ultra")], Settings.graphics_preset)
	gfx.item_selected.connect(func(i: int) -> void: Settings.set_value("graphics", i))
	_setting_row(Loc.t("graphics"), gfx)

	var res_options := ["1280 x 720", "1600 x 900", "1920 x 1080"]
	var res_values := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	var res_idx := res_values.find(Settings.resolution)
	if res_idx < 0:
		res_options.append("%d x %d" % [Settings.resolution.x, Settings.resolution.y])
		res_values.append(Settings.resolution)
		res_idx = res_values.size() - 1
	var res := UIFactory.option(res_options, res_idx)
	res.item_selected.connect(func(i: int) -> void: Settings.set_value("resolution", res_values[i]))
	_setting_row(Loc.t("resolution"), res)

	var fs := UIFactory.check(Loc.t("fullscreen"), Settings.fullscreen)
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	_setting_row("", fs)

	var fps_options := ["30", "60", "120", "144", "240", Loc.t("unlimited")]
	var fps_values := [30, 60, 120, 144, 240, 0]
	var fps_idx := fps_values.find(Settings.fps_limit)
	if fps_idx < 0:
		fps_idx = 2
	var fps := UIFactory.option(fps_options, fps_idx)
	fps.item_selected.connect(func(i: int) -> void: Settings.set_value("fps_limit", fps_values[i]))
	_setting_row(Loc.t("fps_limit"), fps)

	var shadow := UIFactory.option([Loc.t("low"), Loc.t("medium"), Loc.t("high"), Loc.t("ultra")], Settings.shadow_quality)
	shadow.item_selected.connect(func(i: int) -> void: Settings.set_value("shadow_quality", i))
	_setting_row(Loc.t("shadows"), shadow)

	var dist := _slider_row(Loc.t("render_distance"), Settings.render_distance, 40.0, 150.0, 5.0)
	dist.drag_ended.connect(func(_changed: bool) -> void: Settings.set_value("render_distance", dist.value))

	_section("ÁUDIO")
	var master := _slider_row(Loc.t("master"), Settings.master_volume, 0.0, 1.0, 0.01)
	master.drag_ended.connect(func(_c: bool) -> void: Settings.set_value("master", master.value))
	var music := _slider_row(Loc.t("music"), Settings.music_volume, 0.0, 1.0, 0.01)
	music.drag_ended.connect(func(_c: bool) -> void: Settings.set_value("music", music.value))
	var sfx := _slider_row(Loc.t("sfx"), Settings.sfx_volume, 0.0, 1.0, 0.01)
	sfx.drag_ended.connect(func(_c: bool) -> void: Settings.set_value("sfx", sfx.value))

	_section("CONTROLE")
	var sens := _slider_row(Loc.t("sensitivity"), Settings.sensitivity, 0.05, 0.8, 0.01)
	sens.drag_ended.connect(func(_c: bool) -> void: Settings.set_value("sensitivity", sens.value))
	var inv := UIFactory.check(Loc.t("invert_y"), Settings.invert_y)
	inv.toggled.connect(func(on: bool) -> void: Settings.set_value("invert_y", on))
	_setting_row("", inv)

	_section(Loc.t("language"))
	var lang := UIFactory.option(["Português (Brasil)", "English"], 0 if Settings.language == "pt_BR" else 1)
	lang.item_selected.connect(func(i: int) -> void:
		Settings.set_value("language", "pt_BR" if i == 0 else "en")
		call_deferred("_show_screen", "settings")
	)
	_setting_row("", lang)

	_content_vbox.add_child(UIFactory.separator(6))
	var reset := UIFactory.button(Loc.t("default"))
	reset.pressed.connect(func() -> void:
		Settings.set_value("graphics", 1)
		Settings.set_value("shadow_quality", 2)
		Settings.set_value("render_distance", 80.0)
		Settings.set_value("master", 0.8)
		Settings.set_value("music", 0.55)
		Settings.set_value("sfx", 0.85)
		Settings.set_value("sensitivity", 0.22)
		Settings.set_value("fps_limit", 120)
		_show_screen("settings")
	)
	_content_vbox.add_child(reset)


func _setting_row(text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(row)
	if text != "":
		var l := UIFactory.label(text, 14, UIFactory.MUTED)
		l.custom_minimum_size = Vector2(190, 0)
		row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)


func _slider_row(text: String, value: float, min_v: float, max_v: float, step: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(row)
	var l := UIFactory.label(text, 14, UIFactory.MUTED)
	l.custom_minimum_size = Vector2(190, 0)
	row.add_child(l)
	var s := UIFactory.slider(value, min_v, max_v, step)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)
	var vl := UIFactory.label(_fmt_value(value, step), 12, UIFactory.MUTED)
	vl.custom_minimum_size = Vector2(58, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(vl)
	s.set_meta("value_label", vl)
	s.value_changed.connect(func(v: float) -> void: vl.text = _fmt_value(v, step))
	return s


func _fmt_value(v: float, step: float) -> String:
	if step >= 1.0:
		return "%d" % int(v)
	return "%.2f" % v


# ================================================================== tela: creditos

func _screen_credits() -> void:
	_screen_title.text = Loc.t("credits").to_upper()
	var t := UIFactory.label(Loc.t("credits_text"), 15, UIFactory.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_vbox.add_child(t)
	_content_vbox.add_child(UIFactory.separator(8))
	_content_vbox.add_child(UIFactory.label("Godot Engine 4.8 · renderer Compatibility (OpenGL)", 12, UIFactory.MUTED))
	_content_vbox.add_child(UIFactory.label("Licenças de terceiros: nenhum asset externo foi utilizado.", 12, UIFactory.MUTED))


func _screen_characters() -> void:
	_screen_title.text = Loc.t("characters").to_upper()
	CharacterScreen.build(_content_vbox, _stage_char, _config_preview, func() -> void: _show_screen("characters"))
