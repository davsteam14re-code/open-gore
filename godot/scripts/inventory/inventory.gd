class_name Inventory
extends RefCounted
## Inventario simples e persistente durante a sessao (dono: GameState).

signal changed

var items: Dictionary = {}   # id -> quantidade
var order: Array[String] = []


func add(id: String, count: int = 1) -> bool:
	if not ItemDatabase.has_item(id) or count <= 0:
		return false
	if not items.has(id):
		order.append(id)
		items[id] = 0
	items[id] += count
	changed.emit()
	return true


func remove(id: String, count: int = 1) -> bool:
	if not items.has(id):
		return false
	items[id] -= count
	if items[id] <= 0:
		items.erase(id)
		order.erase(id)
	changed.emit()
	return true


func has(id: String) -> bool:
	return items.has(id) and items[id] > 0


func count(id: String) -> int:
	return items.get(id, 0)


func get_ids() -> Array:
	var out: Array = []
	for id in order:
		if items.has(id) and items[id] > 0:
			out.append(id)
	return out


func get_ids_by_category(cat: String) -> Array:
	var out: Array = []
	for id in get_ids():
		if cat == "all" or ItemDatabase.get_item(id).get("category", "") == cat:
			out.append(id)
	return out


func add_starting_items() -> void:
	for id in ["pistol_9mm", "shotgun_12g", "smg_vector", "machete", "crowbar", "bat", "flashlight", "medkit", "medkit"]:
		add(id)
