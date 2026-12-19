class_name CharacterScreen
extends RefCounted
## Tela 3D de personalizacao: categorias de roupa independentes, cores por peca,
## favoritos, pele, expressoes e animacoes. O preview 3D e o palco do MainMenu.

static var category := "top"

const PALETTE := ["ff5a3c", "d94040", "c9a227", "5fbf8a", "3a7ca5", "7a5aa8", "e8e4de", "9a929a", "2a2a30", "141418", "6a4a2a", "c98d6b"]


static func build(content: VBoxContainer, stage: Humanoid, config_preview: Dictionary, rebuild: Callable) -> void:
	if stage == null or stage.outfit == null:
		content.add_child(UIFactory.label("Preview indisponível.", 13, UIFactory.MUTED))
		return
	var om := stage.outfit
	var hint := UIFactory.label("Arraste na área 3D para girar • scroll para zoom • cada categoria equipa/remove de forma independente.", 12, UIFactory.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)

	# categorias
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	content.add_child(tabs)
	for cat in ClothingCatalog.CATEGORIES:
		var b := Button.new()
		b.text = ClothingCatalog.category_label(cat)
		b.toggle_mode = true
		b.button_pressed = cat == category
		b.custom_minimum_size = Vector2(0, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(func() -> void:
			category = cat
			rebuild.call()
		)
		tabs.add_child(b)

	# pecas da categoria
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	content.add_child(grid)
	grid.add_child(_piece_button(om, "", om.get_equipped(category) == "", rebuild))
	for id in ClothingCatalog.ids_in_category(category):
		grid.add_child(_piece_button(om, id, om.get_equipped(category) == id, rebuild))

	# cor da peca atual
	content.add_child(UIFactory.accent_label("COR DA PEÇA", 11))
	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 4)
	content.add_child(col_row)
	var cur_color := om.get_color(category)
	for hex in PALETTE:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(28, 28)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(hex)
		sb.set_corner_radius_all(14)
		sb.border_color = Color.WHITE if hex == cur_color else Color(1, 1, 1, 0.15)
		sb.set_border_width_all(2 if hex == cur_color else 1)
		sw.add_theme_stylebox_override("normal", sb)
		var hover := sb.duplicate()
		hover.border_color = UIFactory.ACCENT
		sw.add_theme_stylebox_override("hover", hover)
		sw.pressed.connect(func() -> void:
			om.set_color(category, hex)
			rebuild.call()
		)
		col_row.add_child(sw)

	var hex_row := HBoxContainer.new()
	hex_row.add_theme_constant_override("separation", 6)
	content.add_child(hex_row)
	var hex_edit := LineEdit.new()
	hex_edit.placeholder_text = "#RRGGBB"
	hex_edit.custom_minimum_size = Vector2(130, 32)
	hex_row.add_child(hex_edit)
	var apply := UIFactory.button("APLICAR", 90)
	apply.custom_minimum_size.y = 32
	apply.add_theme_font_size_override("font_size", 12)
	apply.pressed.connect(func() -> void:
		var txt: String = hex_edit.text.strip_edges().trim_prefix("#")
		if txt.length() == 6 and txt.is_valid_hex_number():
			om.set_color(category, txt)
			rebuild.call()
	)
	hex_row.add_child(apply)

	var act := HBoxContainer.new()
	act.add_theme_constant_override("separation", 6)
	content.add_child(act)
	_action(act, "REMOVER PEÇA", func() -> void:
		om.equip(category, "")
		rebuild.call()
	)
	_action(act, "PADRÃO", func() -> void:
		om.reset_default()
		rebuild.call()
	)

	var save := UIFactory.button(Loc.t("save_config"))
	save.pressed.connect(func() -> void:
		om.save_config()
		GameState.character_config = config_preview.duplicate()
		GameState.save_character_config()
		AudioManager.play_ui("pickup", -6.0)
	)
	content.add_child(save)

	# favoritos
	content.add_child(UIFactory.accent_label("COMBINAÇÕES FAVORITAS", 11))
	for slot in [1, 2, 3]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		content.add_child(row)
		var sl := UIFactory.label("SLOT %d" % slot, 12, UIFactory.MUTED)
		sl.custom_minimum_size = Vector2(80, 0)
		row.add_child(sl)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		var save_b := UIFactory.button("SALVAR", 84)
		save_b.custom_minimum_size.y = 30
		save_b.add_theme_font_size_override("font_size", 11)
		save_b.pressed.connect(func() -> void:
			om.save_favorite(slot)
			AudioManager.play_ui("pickup", -8.0)
		)
		row.add_child(save_b)
		var load_b := UIFactory.button("USAR", 84)
		load_b.custom_minimum_size.y = 30
		load_b.add_theme_font_size_override("font_size", 11)
		load_b.disabled = not om.has_favorite(slot)
		load_b.pressed.connect(func() -> void:
			if om.load_favorite(slot):
				rebuild.call()
		)
		row.add_child(load_b)

	# pele
	content.add_child(UIFactory.accent_label("PELE", 11))
	var skin_row := HBoxContainer.new()
	skin_row.add_theme_constant_override("separation", 4)
	content.add_child(skin_row)
	for hex in ["c98d6b", "8a5a44", "e0b090", "6a4030", "f0c8a8", "b5734f"]:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(28, 28)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(hex)
		sb.set_corner_radius_all(14)
		sb.border_color = Color.WHITE if str(config_preview.get("skin", "")) == hex else Color(1, 1, 1, 0.15)
		sb.set_border_width_all(2 if str(config_preview.get("skin", "")) == hex else 1)
		sw.add_theme_stylebox_override("normal", sb)
		sw.pressed.connect(func() -> void:
			config_preview["skin"] = hex
			GameState.character_config["skin"] = hex
			stage.set_config(config_preview)
			rebuild.call()
		)
		skin_row.add_child(sw)

	# expressao
	content.add_child(UIFactory.accent_label(Loc.t("expression"), 11))
	var expr_row := HBoxContainer.new()
	expr_row.add_theme_constant_override("separation", 4)
	content.add_child(expr_row)
	for e in [["neutral", "neutral"], ["fear", "fear"], ["pain", "pain"], ["anger", "anger"], ["surprise", "surprise"]]:
		var b := UIFactory.button(Loc.t(e[1]))
		b.custom_minimum_size = Vector2(0, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			stage.set_expression(e[0], 1.0, 4.0)
		)
		expr_row.add_child(b)

	# animacao
	content.add_child(UIFactory.accent_label(Loc.t("animation"), 11))
	var anim_row := HBoxContainer.new()
	anim_row.add_theme_constant_override("separation", 4)
	content.add_child(anim_row)
	for a in [["idle", 0.0], ["walk", 2.0], ["run", 5.5]]:
		var b := UIFactory.button(Loc.t(a[0]))
		b.custom_minimum_size = Vector2(0, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			if stage.ragdoll.active:
				stage.revive()
			stage.set_locomotion(a[1])
		)
		anim_row.add_child(b)
	var rag := UIFactory.button(Loc.t("ragdoll"))
	rag.custom_minimum_size = Vector2(0, 30)
	rag.add_theme_font_size_override("font_size", 10)
	rag.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		stage.toggle_ragdoll()
	)
	anim_row.add_child(rag)


static func _piece_button(om: OutfitManager, id: String, equipped: bool, rebuild: Callable) -> Button:
	var b := UIFactory.button(("● " if equipped else "") + ("NENHUM" if id == "" else ClothingCatalog.display_name(id)))
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 11)
	if equipped:
		b.add_theme_color_override("font_color", UIFactory.ACCENT)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		om.equip(category, id)
		rebuild.call()
	)
	return b


static func _action(parent: HBoxContainer, text: String, action: Callable) -> Button:
	var b := UIFactory.button(text, 0)
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		action.call()
	)
	parent.add_child(b)
	return b
