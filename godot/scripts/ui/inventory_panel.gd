class_name InventoryPanel
extends Control
## Inventario visual: categorias, busca, cartoes com icones, detalhes e acoes.

signal closed
signal equip_requested(id: String)
signal use_requested(id: String)
signal remove_requested(id: String)

var inventory: Inventory
var weapons: WeaponManager
var humanoid: Humanoid

var _grid: GridContainer
var _scroll_content: VBoxContainer
var _search_edit: LineEdit
var _search := ""
var _category := "all"
var _selected := ""

var _detail_icon: TextureRect
var _detail_name: Label
var _detail_cat: Label
var _detail_desc: Label
var _detail_stats: VBoxContainer
var _equip_btn: Button
var _use_btn: Button
var _remove_btn: Button
var _tabs: Dictionary = {}


func setup(inv: Inventory, w: WeaponManager, h: Humanoid) -> void:
	inventory = inv
	weapons = w
	humanoid = h
	if is_inside_tree():
		refresh()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 20)
	inner.add_theme_constant_override("margin_right", 20)
	inner.add_theme_constant_override("margin_top", 16)
	inner.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(inner)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	inner.add_child(root)

	# header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)
	header.add_child(UIFactory.title(Loc.t("inventory"), 34))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = Loc.t("search")
	_search_edit.custom_minimum_size = Vector2(280, 40)
	_search_edit.text_changed.connect(func(t: String) -> void:
		_search = t.to_lower()
		_refresh()
	)
	header.add_child(_search_edit)
	var close := UIFactory.button("✕", 44)
	close.custom_minimum_size = Vector2(44, 40)
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)

	root.add_child(UIFactory.hline())

	# body
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	left.add_child(tabs)
	var group := ButtonGroup.new()
	for cat in ItemDatabase.CATEGORIES:
		var b := Button.new()
		b.text = ItemDatabase.category_name(cat)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = cat == _category
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func() -> void:
			_category = cat
			_refresh()
		)
		_tabs[cat] = b
		tabs.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_scroll_content = VBoxContainer.new()
	_scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_scroll_content)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll_content.add_child(_grid)

	# details
	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(330, 0)
	body.add_child(detail_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail_panel.add_child(dv)

	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(0, 150)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dv.add_child(_detail_icon)
	_detail_name = UIFactory.label("-", 24)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_detail_name)
	_detail_cat = UIFactory.accent_label("-", 12)
	dv.add_child(_detail_cat)
	dv.add_child(UIFactory.hline())
	_detail_desc = UIFactory.label("", 14, UIFactory.MUTED)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_detail_desc)
	_detail_stats = VBoxContainer.new()
	_detail_stats.add_theme_constant_override("separation", 4)
	dv.add_child(_detail_stats)
	dv.add_child(UIFactory.separator(4))

	_equip_btn = UIFactory.button(Loc.t("equip"))
	_equip_btn.pressed.connect(func() -> void:
		if _selected != "":
			equip_requested.emit(_selected)
	)
	dv.add_child(_equip_btn)
	_use_btn = UIFactory.button("USAR")
	_use_btn.pressed.connect(func() -> void:
		if _selected != "":
			use_requested.emit(_selected)
	)
	dv.add_child(_use_btn)
	_remove_btn = UIFactory.button(Loc.t("drop"))
	_remove_btn.pressed.connect(func() -> void:
		if _selected != "":
			remove_requested.emit(_selected)
	)
	dv.add_child(_remove_btn)


func open() -> void:
	visible = true
	_refresh()
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.14)
	AudioManager.play_ui("ui_click")


func close() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	if _grid:
		_refresh()


func _refresh() -> void:
	if _grid == null or inventory == null:
		return
	for c in _grid.get_children():
		c.queue_free()
	var ids := inventory.get_ids_by_category(_category)
	var shown: Array = []
	for id in ids:
		var nm := ItemDatabase.display_name(id)
		if _search != "" and not nm.to_lower().contains(_search):
			continue
		shown.append(id)
		_grid.add_child(_make_card(id))
	if shown.is_empty():
		var empty := UIFactory.label("Nenhum item", 16, UIFactory.MUTED)
		_grid.add_child(empty)
		_selected = ""
	elif _selected not in shown:
		_selected = shown[0]
	_update_details()


func _make_card(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(142, 112)
	b.tooltip_text = ItemDatabase.display_name(id)
	var selected := id == _selected
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.06, 0.045, 0.95) if selected else Color(0.08, 0.075, 0.09, 0.9)
	sb.border_color = UIFactory.ACCENT if selected else Color(1, 1, 1, 0.06)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate()
	hover.border_color = UIFactory.ACCENT
	b.add_theme_stylebox_override("hover", hover)
	b.pressed.connect(func() -> void:
		_selected = id
		_refresh()
		AudioManager.play_ui("ui_hover", -10.0)
	)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	margin.add_child(v)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(0, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path: String = ItemDatabase.get_item(id).get("icon", "")
	if path != "" and ResourceLoader.exists(path):
		icon.texture = load(path)
	v.add_child(icon)
	var nl := UIFactory.label(ItemDatabase.display_name(id), 11)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var count := inventory.count(id)
	if count > 1:
		var cl := UIFactory.label("x%d" % count, 11, UIFactory.ACCENT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(cl)
	return b


func _update_details() -> void:
	if _detail_name == null:
		return
	if _selected == "":
		_detail_name.text = "-"
		_detail_cat.text = ""
		_detail_desc.text = "Selecione um item."
		_detail_icon.texture = null
		_detail_stats.visible = false
		_equip_btn.visible = false
		_use_btn.visible = false
		_remove_btn.visible = false
		return
	var def := ItemDatabase.get_item(_selected)
	_detail_name.text = ItemDatabase.display_name(_selected)
	_detail_cat.text = ItemDatabase.category_name(str(def.get("category", ""))).to_upper()
	_detail_desc.text = ItemDatabase.display_desc(_selected)
	_detail_icon.texture = null
	var path: String = def.get("icon", "")
	if path != "" and ResourceLoader.exists(path):
		_detail_icon.texture = load(path)
	for c in _detail_stats.get_children():
		c.queue_free()
	_detail_stats.visible = false
	if def.has("damage"):
		_detail_stats.visible = true
		_stat_row("Dano", str(def.get("damage", 0)))
		_stat_row("Cadência", "%.1f/s" % float(def.get("fire_rate", 1.0)))
		if int(def.get("mag", 0)) > 0:
			_stat_row("Pente", str(def.get("mag", 0)))
			_stat_row("Reserva", str(def.get("reserve", 0)))
		_stat_row("Alcance", "%.1f m" % float(def.get("range", 1.0)))
	_equip_btn.visible = def.has("model")
	_use_btn.visible = def.has("heal") or _selected == "flashlight"
	_remove_btn.visible = true


func _stat_row(label_text: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_child(UIFactory.label(label_text, 13, UIFactory.MUTED))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UIFactory.label(value, 13, UIFactory.TEXT))
	_detail_stats.add_child(row)
