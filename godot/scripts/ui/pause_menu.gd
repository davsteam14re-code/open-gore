class_name PauseMenu
extends Control
## Menu de pausa com configuracoes funcionais aplicadas na hora e persistidas.

signal resumed
signal main_menu_requested
signal quit_requested

var _settings_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)

	var title := UIFactory.title(Loc.t("pause"), 40)
	v.add_child(title)
	v.add_child(UIFactory.hline())
	v.add_child(UIFactory.separator(6))

	var resume := UIFactory.button(Loc.t("resume"))
	resume.pressed.connect(func() -> void: resumed.emit())
	v.add_child(resume)

	var settings_btn := UIFactory.button(Loc.t("settings"))
	settings_btn.pressed.connect(_toggle_settings)
	v.add_child(settings_btn)

	var menu := UIFactory.button(Loc.t("main_menu"))
	menu.pressed.connect(func() -> void: main_menu_requested.emit())
	v.add_child(menu)

	var quit := UIFactory.button(Loc.t("quit"))
	quit.pressed.connect(func() -> void: quit_requested.emit())
	v.add_child(quit)

	v.add_child(UIFactory.separator(4))
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 8)
	_settings_box.visible = false
	v.add_child(_settings_box)
	_build_settings(_settings_box)


func _build_settings(parent: VBoxContainer) -> void:
	parent.add_child(UIFactory.hline())
	parent.add_child(UIFactory.accent_label(Loc.t("settings"), 13))

	var master := _slider_row(parent, Loc.t("master"), Settings.master_volume, 0.0, 1.0)
	master.value_changed.connect(func(v: float) -> void: Settings.set_value("master", v))
	var music := _slider_row(parent, Loc.t("music"), Settings.music_volume, 0.0, 1.0)
	music.value_changed.connect(func(v: float) -> void: Settings.set_value("music", v))
	var sfx := _slider_row(parent, Loc.t("sfx"), Settings.sfx_volume, 0.0, 1.0)
	sfx.value_changed.connect(func(v: float) -> void: Settings.set_value("sfx", v))
	var sens := _slider_row(parent, Loc.t("sensitivity"), Settings.sensitivity, 0.05, 0.8)
	sens.value_changed.connect(func(v: float) -> void: Settings.set_value("sensitivity", v))

	var gfx_row := HBoxContainer.new()
	gfx_row.add_child(UIFactory.label(Loc.t("graphics"), 15, UIFactory.MUTED))
	var gfx := UIFactory.option([Loc.t("low"), Loc.t("medium"), Loc.t("high"), Loc.t("ultra")], Settings.graphics_preset)
	gfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gfx.item_selected.connect(func(i: int) -> void: Settings.set_value("graphics", i))
	gfx_row.add_child(gfx)
	parent.add_child(gfx_row)

	var fs := UIFactory.check(Loc.t("fullscreen"), Settings.fullscreen)
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	parent.add_child(fs)


func _slider_row(parent: VBoxContainer, text: String, value: float, min_v: float, max_v: float) -> HSlider:
	var row := HBoxContainer.new()
	var l := UIFactory.label(text, 15, UIFactory.MUTED)
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	var s := UIFactory.slider(value, min_v, max_v)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)
	parent.add_child(row)
	return s


func _toggle_settings() -> void:
	_settings_box.visible = not _settings_box.visible
	AudioManager.play_ui("ui_click")
