class_name ItemDatabase
extends RefCounted
## Catalogo unico de itens/armas. UI, inventario e fabrica de armas leem daqui.

const CATEGORIES := ["all", "weapons", "melee", "gear", "consumables"]

const ITEMS := {
	"pistol_9mm": {
		"name": "V-9 PISTOL", "name_en": "V-9 PISTOL",
		"category": "weapons",
		"desc": "Pistola semiautomatica 9mm. Precisa e equilibrada, boa para comecar.",
		"desc_en": "9mm semi-automatic pistol. Accurate and balanced.",
		"icon": "res://assets/icons/pistol.svg",
		"model": "pistol", "damage": 24.0, "fire_rate": 5.5, "auto": false,
		"mag": 12, "reserve": 96, "spread": 0.012, "recoil": 1.2, "pellets": 1,
		"range": 120.0, "sound": "gun_pistol", "force": 3.0, "melee": false,
	},
	"shotgun_12g": {
		"name": "BREACHER 12", "name_en": "BREACHER 12",
		"category": "weapons",
		"desc": "Escopeta de bombeamento calibre 12. Devastadora a curta distancia.",
		"desc_en": "12 gauge pump shotgun. Devastating up close.",
		"icon": "res://assets/icons/shotgun.svg",
		"model": "shotgun", "damage": 11.0, "fire_rate": 0.9, "auto": false,
		"mag": 6, "reserve": 36, "spread": 0.055, "recoil": 4.2, "pellets": 8,
		"range": 45.0, "sound": "gun_shotgun", "force": 8.0, "melee": false,
	},
	"smg_vector": {
		"name": "VECTOR SMG", "name_en": "VECTOR SMG",
		"category": "weapons",
		"desc": "Submetralhadora automatica de alta cadencia. Controle o recuo.",
		"desc_en": "High rate full-auto submachine gun. Control the recoil.",
		"icon": "res://assets/icons/smg.svg",
		"model": "smg", "damage": 14.0, "fire_rate": 13.0, "auto": true,
		"mag": 30, "reserve": 150, "spread": 0.03, "recoil": 0.8, "pellets": 1,
		"range": 80.0, "sound": "gun_smg", "force": 2.2, "melee": false,
	},
	"machete": {
		"name": "FACACA M-7", "name_en": "M-7 MACHETE",
		"category": "melee",
		"desc": "Lamina militar pesada. Corta rapido e deixa marcas.",
		"desc_en": "Heavy military blade. Fast cuts and deep marks.",
		"icon": "res://assets/icons/machete.svg",
		"model": "machete", "damage": 55.0, "fire_rate": 1.3, "auto": false,
		"mag": 0, "reserve": 0, "spread": 0.0, "recoil": 1.0, "pellets": 1,
		"range": 2.3, "sound": "melee_swing", "force": 5.0, "melee": true,
	},
	"crowbar": {
		"name": "PE DE CABRA", "name_en": "CROWBAR",
		"category": "melee",
		"desc": "Ferramenta industrial. Quebra vidro, abre portas e amassa tudo.",
		"desc_en": "Industrial tool. Breaks glass, pries doors, crushes everything.",
		"icon": "res://assets/icons/crowbar.svg",
		"model": "crowbar", "damage": 40.0, "fire_rate": 1.1, "auto": false,
		"mag": 0, "reserve": 0, "spread": 0.0, "recoil": 1.0, "pellets": 1,
		"range": 2.4, "sound": "melee_swing", "force": 6.0, "melee": true,
	},
	"bat": {
		"name": "BASTAO DE BEISEBOL", "name_en": "BASEBALL BAT",
		"category": "melee",
		"desc": "Madeira macica. Nocauteia objetos e personagens com um golpe.",
		"desc_en": "Solid wood. Knocks out objects and characters in one swing.",
		"icon": "res://assets/icons/bat.svg",
		"model": "bat", "damage": 32.0, "fire_rate": 1.6, "auto": false,
		"mag": 0, "reserve": 0, "spread": 0.0, "recoil": 1.0, "pellets": 1,
		"range": 2.5, "sound": "melee_swing", "force": 9.0, "melee": true,
	},
	"flashlight": {
		"name": "LANTERNA TATICA", "name_en": "TACTICAL FLASHLIGHT",
		"category": "gear",
		"desc": "Iluminacao portatil com facho estreito. Tecla F.",
		"desc_en": "Portable light with a narrow beam. F key.",
		"icon": "res://assets/icons/flashlight.svg",
		"mag": 0, "reserve": 0, "melee": false,
	},
	"medkit": {
		"name": "KIT MEDICO", "name_en": "MEDKIT",
		"category": "consumables",
		"desc": "Recupera 40 de vida. Use pelo inventario.",
		"desc_en": "Restores 40 health. Use from the inventory.",
		"icon": "res://assets/icons/medkit.svg",
		"heal": 40.0, "mag": 0, "reserve": 0, "melee": false,
	},
}


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func has_item(id: String) -> bool:
	return ITEMS.has(id)


static func display_name(id: String) -> String:
	var it := get_item(id)
	if it.is_empty():
		return id
	return it.get("name_en" if Loc.language == "en" else "name", id)


static func display_desc(id: String) -> String:
	var it := get_item(id)
	if it.is_empty():
		return ""
	return it.get("desc_en" if Loc.language == "en" else "desc", "")


static func ids_in_category(cat: String) -> Array:
	var out: Array = []
	for id in ITEMS.keys():
		if cat == "all" or ITEMS[id].get("category", "") == cat:
			out.append(id)
	return out


static func category_name(cat: String) -> String:
	match cat:
		"weapons": return Loc.t("weapons")
		"melee": return Loc.t("melee")
		"gear": return Loc.t("gear")
		"consumables": return Loc.t("consumables")
		_: return Loc.t("all")
