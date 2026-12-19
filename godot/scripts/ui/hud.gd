class_name HUD
extends CanvasLayer
## HUD em jogo: vida, arma/municao, prompt de interacao, notificacoes, pausa e inventario.

var player: Player

var _root: Control
var _crosshair: Crosshair
var _health_bar: ProgressBar
var _health_value: Label
var _weapon_name: Label
var _weapon_icon: TextureRect
var _ammo_label: Label
var _prompt: Label
var _prompt_panel: PanelContainer
var _mode_label: Label
var _map_label: Label
var _status: Label
var _notif: VBoxContainer
var _pause: PauseMenu
var _inventory: InventoryPanel
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _bound := false
var _spread := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	GameState.mode_changed.connect(_on_mode_changed)
	GameState.notification.connect(notify)
	GameState.player_spawned.connect(_bind_player)
	if GameState.player:
		_bind_player(GameState.player)
	get_viewport().size_changed.connect(_resize_ui)
	_resize_ui()
	if GameState.mode == GameState.Mode.PLAYING:
		_capture_mouse()


func _process(delta: float) -> void:
	_spread = move_toward(_spread, 0.0, delta * 1.8)
	if _crosshair:
		_crosshair.set_spread(_spread)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UIFactory.build_theme()
	add_child(_root)

	_crosshair = Crosshair.new()
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_crosshair)

	# topo esquerdo: mapa + modo
	var tl := VBoxContainer.new()
	tl.add_theme_constant_override("separation", 0)
	tl.anchor_right = 0.0
	tl.offset_left = 24
	tl.offset_top = 20
	tl.offset_right = 400
	tl.offset_bottom = 90
	_root.add_child(tl)
	_map_label = UIFactory.label("TEST ROOM", 18, UIFactory.TEXT)
	tl.add_child(_map_label)
	_mode_label = UIFactory.accent_label("TERCEIRA PESSOA", 11)
	tl.add_child(_mode_label)

	# topo direito: notificacoes
	_notif = VBoxContainer.new()
	_notif.anchor_left = 1.0
	_notif.anchor_right = 1.0
	_notif.offset_left = -364
	_notif.offset_right = -24
	_notif.offset_top = 20
	_notif.offset_bottom = 320
	_notif.alignment = BoxContainer.ALIGNMENT_BEGIN
	_notif.add_theme_constant_override("separation", 6)
	_root.add_child(_notif)

	# inferior esquerdo: vida
	_left_panel = PanelContainer.new()
	_left_panel.anchor_top = 1.0
	_left_panel.anchor_bottom = 1.0
	_left_panel.offset_left = 20
	_left_panel.offset_right = 380
	_left_panel.offset_top = -148
	_left_panel.offset_bottom = -20
	_root.add_child(_left_panel)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	_left_panel.add_child(lv)
	lv.add_child(UIFactory.accent_label("SUJEITO 07", 13))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	lv.add_child(hrow)
	hrow.add_child(UIFactory.label(Loc.t("health"), 13, UIFactory.MUTED))
	_health_value = UIFactory.label("100", 13)
	hrow.add_child(_health_value)
	_health_bar = ProgressBar.new()
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(0, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UIFactory.ACCENT
	fill.set_corner_radius_all(4)
	_health_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.09, 0.1, 0.9)
	bg.set_corner_radius_all(4)
	_health_bar.add_theme_stylebox_override("background", bg)
	lv.add_child(_health_bar)
	_status = UIFactory.label("", 12, UIFactory.ACCENT)
	lv.add_child(_status)

	# inferior direito: arma
	_right_panel = PanelContainer.new()
	_right_panel.anchor_left = 1.0
	_right_panel.anchor_right = 1.0
	_right_panel.anchor_top = 1.0
	_right_panel.anchor_bottom = 1.0
	_right_panel.offset_left = -380
	_right_panel.offset_right = -20
	_right_panel.offset_top = -148
	_right_panel.offset_bottom = -20
	_root.add_child(_right_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 2)
	_right_panel.add_child(rv)
	var wh := HBoxContainer.new()
	wh.add_theme_constant_override("separation", 8)
	rv.add_child(wh)
	_weapon_icon = TextureRect.new()
	_weapon_icon.custom_minimum_size = Vector2(56, 34)
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wh.add_child(_weapon_icon)
	_weapon_name = UIFactory.label("-", 17)
	_weapon_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wh.add_child(_weapon_name)
	_ammo_label = UIFactory.label("0 / 0", 32, UIFactory.TEXT)
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rv.add_child(_ammo_label)
	var hint := UIFactory.label("R recarrega  •  Scroll troca  •  1-8 slots", 11, UIFactory.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rv.add_child(hint)

	# prompt central
	_prompt_panel = PanelContainer.new()
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -240
	_prompt_panel.offset_right = 240
	_prompt_panel.offset_top = -212
	_prompt_panel.offset_bottom = -170
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt = UIFactory.label("", 16)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt)

	# atalhos
	var keys := UIFactory.label("[WASD] Mover   [Shift] Correr   [G] Ragdoll   [V] Câmera   [C] Livre   [Tab] Inventário   [Esc] Pausa", 12, UIFactory.MUTED)
	keys.anchor_left = 0.0
	keys.anchor_right = 1.0
	keys.anchor_top = 1.0
	keys.anchor_bottom = 1.0
	keys.offset_left = 20
	keys.offset_right = -20
	keys.offset_top = -46
	keys.offset_bottom = -16
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(keys)

	_pause = PauseMenu.new()
	_pause.resumed.connect(func() -> void: GameState.set_paused(false))
	_pause.main_menu_requested.connect(func() -> void: GameState.return_to_menu())
	_pause.quit_requested.connect(func() -> void: get_tree().quit())
	_root.add_child(_pause)

	_inventory = InventoryPanel.new()
	_inventory.closed.connect(_on_inventory_closed)
	_inventory.equip_requested.connect(func(id: String) -> void:
		if player:
			player.weapons.equip(id)
		_inventory.close()
	)
	_inventory.use_requested.connect(_use_item)
	_inventory.remove_requested.connect(func(id: String) -> void:
		GameState.inventory.remove(id)
		_inventory.refresh()
	)
	_root.add_child(_inventory)


func _resize_ui() -> void:
	var vp := get_viewport().get_visible_rect().size
	var panel_w := minf(360.0, vp.x * 0.44)
	_left_panel.offset_right = 20 + panel_w
	_right_panel.offset_left = -20 - panel_w
	var prompt_w := minf(480.0, vp.x * 0.8)
	_prompt_panel.offset_left = -prompt_w * 0.5
	_prompt_panel.offset_right = prompt_w * 0.5
	_notif.offset_left = -minf(364.0, vp.x * 0.45) - 24


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _inventory.visible:
			_inventory.close()
		elif GameState.mode == GameState.Mode.PLAYING or GameState.mode == GameState.Mode.PAUSED:
			GameState.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and GameState.mode == GameState.Mode.PLAYING:
		if _inventory.visible:
			_inventory.close()
		else:
			_inventory.open()
			_release_mouse()
		get_viewport().set_input_as_handled()


func _bind_player(p: Node) -> void:
	if _bound or p == null or not (p is Player):
		return
	_bound = true
	player = p as Player
	if player.humanoid:
		player.humanoid.health_changed.connect(_on_health)
		_on_health(player.humanoid.health, player.humanoid.max_health)
		player.humanoid.ragdoll_changed.connect(func(active: bool) -> void:
			_status.text = "RAGDOLL ATIVO  •  [G] levantar" if active else ""
		)
	if player.weapons:
		player.weapons.weapon_changed.connect(_on_weapon)
		player.weapons.ammo_changed.connect(_on_ammo)
		player.weapons.recoil_fired.connect(func(a: float) -> void:
			_spread = minf(1.0, _spread + a * 0.12)
		)
		if player.weapons.current_id != "":
			_on_weapon(player.weapons.current_id, int(player.weapons.mags.get(player.weapons.current_id, 0)), int(player.weapons.reserves.get(player.weapons.current_id, 0)))
	if player.interactor:
		player.interactor.prompt_changed.connect(_on_prompt)
	if player.camera_rig:
		player.camera_rig.mode_changed.connect(func(_m: int) -> void:
			_mode_label.text = player.camera_rig.mode_name()
		)
		_mode_label.text = player.camera_rig.mode_name()
	if GameState.inventory:
		_inventory.setup(GameState.inventory, player.weapons, player.humanoid)
	_map_label.text = Loc.t(GameState.MAPS[GameState.current_map]["name_key"])


func _on_health(hp: float, max_hp: float) -> void:
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_health_value.text = "%d" % int(hp)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UIFactory.DANGER if hp < max_hp * 0.3 else UIFactory.ACCENT
	fill.set_corner_radius_all(4)
	_health_bar.add_theme_stylebox_override("fill", fill)


func _on_weapon(id: String, mag: int, reserve: int) -> void:
	_weapon_name.text = ItemDatabase.display_name(id)
	_on_ammo(mag, reserve)
	_weapon_icon.texture = null
	var path: String = ItemDatabase.get_item(id).get("icon", "")
	if path != "" and ResourceLoader.exists(path):
		_weapon_icon.texture = load(path)


func _on_ammo(mag: int, reserve: int) -> void:
	var def := ItemDatabase.get_item(player.weapons.current_id) if player else {}
	if def.is_empty() or bool(def.get("melee", false)):
		_ammo_label.text = "∞"
	else:
		_ammo_label.text = "%d / %d" % [mag, reserve]


func _on_prompt(text: String) -> void:
	_prompt_panel.visible = text != ""
	_crosshair.set_interactive(text != "")
	if text == "":
		return
	if text.begins_with("["):
		_prompt.text = text
	else:
		_prompt.text = "[E] " + text


func _on_mode_changed(mode: int) -> void:
	_pause.visible = mode == GameState.Mode.PAUSED
	if mode == GameState.Mode.PAUSED:
		if _inventory.visible:
			_inventory.close()
		_release_mouse()
	elif not _inventory.visible:
		_capture_mouse()


func _on_inventory_closed() -> void:
	if GameState.mode == GameState.Mode.PLAYING:
		_capture_mouse()


func _use_item(id: String) -> void:
	if id == "medkit" and player:
		if GameState.inventory.count(id) > 0:
			player.humanoid.heal(40)
			GameState.inventory.remove(id)
			_notify("Vida restaurada +40")
			_inventory.refresh()
	elif id == "flashlight" and player:
		player.toggle_flashlight()
		_notify("Lanterna alternada")


func notify(text: String) -> void:
	_notify(text)


func _notify(text: String) -> void:
	if _notif == null:
		return
	if _notif.get_child_count() > 5:
		_notif.get_child(0).queue_free()
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.07, 0.92)
	sb.border_color = Color(UIFactory.ACCENT, 0.5)
	sb.border_width_left = 3
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var l := UIFactory.label(text, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	_notif.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _capture_mouse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _release_mouse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
