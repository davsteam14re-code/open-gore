class_name OutfitManager
extends Node
## Gerencia as roupas modulares equipadas no Humanoid: uma peca por categoria,
## cores independentes, cobertura do corpo base, favoritos e persistencia.

signal changed

const PATH := "user://outfits.cfg"
const DEFAULT_OUTFIT := {
	"head": "head_hood",
	"top": "top_skull_hoodie",
	"bottom": "bottom_cargo",
	"hands": "hands_gloves",
	"feet": "feet_sneakers",
	"accessory": "",
}
const DUMMY_OUTFIT := {
	"head": "head_mask",
	"top": "top_hoodie_black",
	"bottom": "bottom_jeans",
	"hands": "",
	"feet": "feet_boots",
	"accessory": "",
}

var humanoid: Humanoid
var equipped: Dictionary = {}
var colors: Dictionary = {}
var favorites: Dictionary = {}
var preset := "default"

var _holders: Dictionary = {}


func setup(h: Humanoid, outfit_preset: String = "default") -> void:
	humanoid = h
	preset = outfit_preset
	if preset == "dummy":
		equipped = DUMMY_OUTFIT.duplicate()
	else:
		equipped = DEFAULT_OUTFIT.duplicate()
		load_config()
	_fill_default_colors()
	_rebuild_all()


func _fill_default_colors() -> void:
	for cat in ClothingCatalog.CATEGORIES:
		if not colors.has(cat):
			colors[cat] = "8a8a90"
		var id: String = equipped.get(cat, "")
		if id != "" and colors.get(cat, "") == "8a8a90":
			var p := ClothingCatalog.get_piece(id)
			if not p.is_empty():
				colors[cat] = p.get("color", "8a8a90")


func equip(category: String, id: String) -> void:
	equipped[category] = id
	if id != "":
		var p := ClothingCatalog.get_piece(id)
		if not p.is_empty():
			colors[category] = p.get("color", "8a8a90")
	_rebuild(category)
	_update_coverage()
	changed.emit()


func set_color(category: String, hex: String) -> void:
	colors[category] = hex
	_rebuild(category)
	changed.emit()


func get_equipped(category: String) -> String:
	return equipped.get(category, "")


func get_color(category: String) -> String:
	return colors.get(category, "8a8a90")


func _rebuild(category: String) -> void:
	for holder in _holders.get(category, []):
		if is_instance_valid(holder):
			holder.queue_free()
	_holders[category] = []
	var id: String = equipped.get(category, "")
	if id == "":
		return
	_holders[category] = ClothingCatalog.build(humanoid, id, colors.get(category, "8a8a90"))


func _rebuild_all() -> void:
	for cat in ClothingCatalog.CATEGORIES:
		_rebuild(cat)
	_update_coverage()


func _update_coverage() -> void:
	var covered := {}
	for cat in equipped.keys():
		var id: String = equipped[cat]
		if id == "":
			continue
		for region in ClothingCatalog.get_piece(id).get("covers", []):
			covered[region] = true
	for region in ["torso", "hips", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "feet", "hands", "hair"]:
		humanoid.set_region_visible(region, not covered.has(region))


# ---------------------------------------------------------------- persistencia

func save_config() -> void:
	var cfg := ConfigFile.new()
	for cat in ClothingCatalog.CATEGORIES:
		cfg.set_value("equipped", cat, equipped.get(cat, ""))
		cfg.set_value("colors", cat, colors.get(cat, "8a8a90"))
	for slot in [1, 2, 3]:
		if favorites.has(str(slot)):
			cfg.set_value("favorites", str(slot), favorites[str(slot)])
	cfg.save(PATH)


func load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for cat in ClothingCatalog.CATEGORIES:
		var id: String = cfg.get_value("equipped", cat, equipped.get(cat, ""))
		if id == "" or ClothingCatalog.get_piece(id).get("category", "") == cat:
			equipped[cat] = id
		colors[cat] = cfg.get_value("colors", cat, colors.get(cat, "8a8a90"))
	for slot in [1, 2, 3]:
		var fav = cfg.get_value("favorites", str(slot), null)
		if fav is Dictionary:
			favorites[str(slot)] = fav


func save_favorite(slot: int) -> void:
	favorites[str(slot)] = {"equipped": equipped.duplicate(), "colors": colors.duplicate()}
	save_config()


func load_favorite(slot: int) -> bool:
	if not favorites.has(str(slot)):
		return false
	var fav: Dictionary = favorites[str(slot)]
	equipped = fav.get("equipped", {}).duplicate()
	colors = fav.get("colors", {}).duplicate()
	_fill_default_colors()
	_rebuild_all()
	changed.emit()
	return true


func has_favorite(slot: int) -> bool:
	return favorites.has(str(slot))


func reset_default() -> void:
	equipped = DEFAULT_OUTFIT.duplicate()
	colors = {}
	_fill_default_colors()
	_rebuild_all()
	changed.emit()
