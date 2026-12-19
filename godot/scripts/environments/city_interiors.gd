class_name CityInteriors
extends RefCounted
## Mobilia e divisoes dos interiores acessiveis da Medium City.
## Cada funcao recebe o centro do predio e a direcao da fachada, cria um Node3D
## local rotacionado e devolve as luzes internas para o ciclo dia/noite.


static func _root(parent: Node3D, center: Vector3, front: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Interior"
	n.position = center
	n.rotation.y = atan2(front.x, front.z)
	parent.add_child(n)
	return n


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.box(parent, size, pos, mat, rot)


static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: String, rot: Vector3 = Vector3.ZERO, nm: String = "Cyl", seg: int = 14) -> MeshInstance3D:
	return MeshKit.cylinder(parent, r, h, pos, mat, rot, nm, seg)


static func _lamp(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.85, 0.65), energy: float = 1.5, rng: float = 8.0) -> OmniLight3D:
	var l := MeshKit.omni(parent, pos, color, energy, rng, false)
	return l


static func _door(parent: Node3D, pos: Vector3, rot_y: float, width: float = 1.1, into: float = 1.0) -> Door:
	var d := Door.new()
	d.configure(width, 2.05, 1.0, into, "wood_dark")
	d.position = pos
	d.rotation_degrees.y = rot_y
	parent.add_child(d)
	return d


static func _partition_x(parent: Node3D, z: float, x0: float, x1: float, door_x: float, mat: String = "wallpaper") -> void:
	var gap := 0.6
	var lw := (door_x - gap) - x0
	if lw > 0.15:
		MeshKit.static_box(parent, Vector3(lw, 2.9, 0.12), Vector3(x0 + lw * 0.5, 1.45, z), mat)
	var rw := x1 - (door_x + gap)
	if rw > 0.15:
		MeshKit.static_box(parent, Vector3(rw, 2.9, 0.12), Vector3(door_x + gap + rw * 0.5, 1.45, z), mat)
	MeshKit.static_box(parent, Vector3(gap * 2.0, 0.85, 0.12), Vector3(door_x, 2.475, z), mat)
	_door(parent, Vector3(door_x, 0.14, z), 0.0)


static func _partition_z(parent: Node3D, x: float, z0: float, z1: float, door_z: float, mat: String = "wallpaper") -> void:
	var gap := 0.6
	var lw := (door_z - gap) - z0
	if lw > 0.15:
		MeshKit.static_box(parent, Vector3(0.12, 2.9, lw), Vector3(x, 1.45, z0 + lw * 0.5), mat)
	var rw := z1 - (door_z + gap)
	if rw > 0.15:
		MeshKit.static_box(parent, Vector3(0.12, 2.9, rw), Vector3(x, 1.45, door_z + gap + rw * 0.5), mat)
	MeshKit.static_box(parent, Vector3(0.12, 0.85, gap * 2.0), Vector3(x, 2.475, door_z), mat)
	_door(parent, Vector3(x, 0.14, door_z), 90.0)


# ================================================================== casa

static func house(parent: Node3D, center: Vector3, w: float, d: float, front: Vector3) -> Array:
	var root := _root(parent, center, front)
	var lights: Array = []
	var hw := w * 0.5 - 0.45
	var hd := d * 0.5 - 0.45
	_box(root, Vector3(w - 0.5, 0.04, d - 0.5), Vector3(0, 0.13, 0), "floor_wood")
	_box(root, Vector3(w - 0.5, 0.06, d - 0.5), Vector3(0, 3.0, 0), "concrete")

	_partition_x(root, 0.6, -hw, hw, 2.4)
	_partition_z(root, -2.0, -hd, 0.6, -1.2)
	_partition_x(root, -2.7, -2.0, hw, 3.0)

	# sala de estar
	_rug(root, Vector3(0.4, 0.16, 3.0), Vector2(3.8, 2.6))
	_sofa(root, Vector3(-hw + 1.0, 0.15, 2.6), 90.0)
	_coffee_table(root, Vector3(-hw + 3.1, 0.15, 2.6))
	_tv(root, Vector3(hw - 0.55, 1.35, 2.6), -90.0)
	_plant(root, Vector3(hw - 0.9, 0.15, hd - 0.8))

	# cozinha
	_kitchen_counter(root, Vector3(hw - 0.85, 0.15, -0.9), 90.0, 3.2)
	_fridge(root, Vector3(hw - 0.8, 0.15, -hd + 0.9))
	_dining_table(root, Vector3(1.0, 0.15, -1.4))

	# quarto
	_bed(root, Vector3(-hw + 2.1, 0.15, -hd + 2.1), 0.0)
	_wardrobe(root, Vector3(-hw + 0.65, 0.15, -1.2), 90.0)
	_nightstand(root, Vector3(-hw + 3.8, 0.15, -hd + 0.7))

	# banheiro
	_toilet(root, Vector3(hw - 1.1, 0.15, -hd + 1.0))
	_sink(root, Vector3(hw - 2.4, 0.15, -hd + 0.7))
	_mirror(root, Vector3(hw - 2.4, 1.6, -hd + 0.62))

	lights.append(_lamp(root, Vector3(0, 2.7, 2.8), Color(1.0, 0.86, 0.68), 1.6, 9.0))
	lights.append(_lamp(root, Vector3(-4, 2.7, -2.0), Color(1.0, 0.82, 0.62), 1.2, 7.0))
	lights.append(_lamp(root, Vector3(4, 2.7, -4.0), Color(0.9, 0.95, 1.0), 1.0, 6.0))
	return lights


# ================================================================== loja

static func shop(parent: Node3D, center: Vector3, w: float, d: float, front: Vector3) -> Array:
	var root := _root(parent, center, front)
	var lights: Array = []
	var hw := w * 0.5 - 0.45
	var hd := d * 0.5 - 0.45
	_box(root, Vector3(w - 0.5, 0.04, d - 0.5), Vector3(0, 0.13, 0), "floor_tile")
	_box(root, Vector3(w - 0.5, 0.06, d - 0.5), Vector3(0, 3.0, 0), "concrete")

	_partition_x(root, -hd + 2.4, -hw, hw, -hw + 2.0, "wall")
	_counter(root, Vector3(0.8, 0.15, -hd + 3.4), 3.6, 0.0)
	_register(root, Vector3(1.9, 1.2, -hd + 3.4))
	for side in [-1.0, 1.0]:
		_retail_shelf(root, Vector3(side * (hw - 0.7), 0.15, 0.6), 90.0)
	_retail_shelf(root, Vector3(-1.2, 0.15, 1.8), 0.0)
	_retail_shelf(root, Vector3(1.4, 0.15, 1.8), 0.0)
	_plant(root, Vector3(-hw + 0.8, 0.15, hd - 0.7))
	# estoque
	for i in 4:
		_crate(root, Vector3(-hw + 1.0 + (i % 2) * 0.9, 0.4 + (i / 2) * 0.7, -hd + 1.2), Vector3(0.7, 0.7, 0.7))
	lights.append(_lamp(root, Vector3(-2.0, 2.7, 2.0), Color(1.0, 0.9, 0.75), 1.6, 10.0))
	lights.append(_lamp(root, Vector3(2.0, 2.7, -2.0), Color(1.0, 0.85, 0.7), 1.3, 8.0))
	lights.append(_lamp(root, Vector3(0, 2.6, -hd + 1.0), Color(1.0, 0.7, 0.5), 0.7, 5.0))
	return lights


# ================================================================== escritorio

static func office(parent: Node3D, center: Vector3, w: float, d: float, front: Vector3) -> Array:
	var root := _root(parent, center, front)
	var lights: Array = []
	var hw := w * 0.5 - 0.45
	var hd := d * 0.5 - 0.45
	_box(root, Vector3(w - 0.5, 0.04, d - 0.5), Vector3(0, 0.13, 0), "floor_tile")
	_box(root, Vector3(w - 0.5, 0.06, d - 0.5), Vector3(0, 3.0, 0), "concrete")

	_partition_x(root, -hd + 3.0, -hw, hw, 2.2, "wall")
	_office_desk(root, Vector3(-hw + 2.4, 0.15, 0.6), 90.0)
	_office_desk(root, Vector3(1.8, 0.15, 1.6), 180.0)
	_office_desk(root, Vector3(hw - 2.0, 0.15, -1.0), 270.0)
	_chair(root, Vector3(-hw + 3.8, 0.15, 0.6), 270.0)
	_chair(root, Vector3(1.8, 0.15, 0.6), 0.0)
	_cabinet(root, Vector3(-hw + 0.6, 0.15, -2.0))
	_water_cooler(root, Vector3(hw - 0.8, 0.15, 2.2))
	_plant(root, Vector3(-hw + 0.8, 0.15, 2.4))
	# sala de reuniao
	_dining_table(root, Vector3(0.0, 0.15, -hd + 1.3), 2.2)
	for i in 4:
		var a := TAU * i / 4.0
		_chair(root, Vector3(cos(a) * 1.6, 0.15, -hd + 1.3 + sin(a) * 1.2), rad_to_deg(a) + 180.0)
	lights.append(_lamp(root, Vector3(0, 2.7, 1.0), Color(1.0, 0.92, 0.8), 1.5, 9.0))
	lights.append(_lamp(root, Vector3(0, 2.7, -hd + 1.4), Color(0.85, 0.92, 1.0), 1.2, 7.0))
	return lights


# ================================================================== galpao

static func warehouse(parent: Node3D, center: Vector3, w: float, d: float, front: Vector3) -> Array:
	var root := _root(parent, center, front)
	var lights: Array = []
	var hw := w * 0.5 - 0.45
	var hd := d * 0.5 - 0.45
	_box(root, Vector3(w - 0.5, 0.04, d - 0.5), Vector3(0, 0.13, 0), "concrete")
	for side in [-1.0, 1.0]:
		for i in 3:
			_shelf(root, Vector3(side * (hw - 0.8), 0.15, -2.0 + i * 2.2), 90.0)
	_workbench(root, Vector3(-1.0, 0.15, -hd + 1.0))
	for i in 6:
		_crate(root, Vector3(-2.5 + (i % 3) * 1.1, 0.4 + (i / 3) * 0.7, 0.5), Vector3(0.8, 0.8, 0.8))
	_barrel(root, Vector3(3.2, 0.15, 1.0))
	_barrel(root, Vector3(3.9, 0.15, 1.4))
	_barrel(root, Vector3(3.5, 0.15, -0.2))
	_tool_wall(root, Vector3(hw - 1.0, 1.6, 2.0))
	_office_desk(root, Vector3(-hw + 2.2, 0.15, hd - 1.2), 0.0)
	_chair(root, Vector3(-hw + 2.2, 0.15, hd - 2.2), 180.0)
	lights.append(_lamp(root, Vector3(-3, 2.8, -2.0), Color(0.95, 0.95, 1.0), 1.6, 11.0))
	lights.append(_lamp(root, Vector3(3, 2.8, 1.0), Color(0.9, 0.95, 1.0), 1.3, 9.0))
	lights.append(_lamp(root, Vector3(0, 2.8, 3.4), Color(1.0, 0.85, 0.6), 1.0, 7.0))
	return lights


# ================================================================== mobilia

static func _sofa(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(2.0, 0.4, 0.85), Vector3(0, 0.25, 0), "fabric_sofa")
	_box(n, Vector3(2.0, 0.65, 0.2), Vector3(0, 0.62, -0.32), "fabric_sofa")
	_box(n, Vector3(0.2, 0.55, 0.85), Vector3(-0.9, 0.4, 0), "fabric_sofa")
	_box(n, Vector3(0.2, 0.55, 0.85), Vector3(0.9, 0.4, 0), "fabric_sofa")
	_box(n, Vector3(0.8, 0.14, 0.7), Vector3(-0.45, 0.5, 0.02), "fabric_dark")
	_box(n, Vector3(0.8, 0.14, 0.7), Vector3(0.45, 0.5, 0.02), "fabric_dark")


static func _coffee_table(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(1.2, 0.06, 0.6), pos + Vector3(0, 0.45, 0), "wood_dark")
	for x in [-0.5, 0.5]:
		for z in [-0.22, 0.22]:
			_box(parent, Vector3(0.05, 0.42, 0.05), pos + Vector3(x, 0.21, z), "metal_dark")
	_box(parent, Vector3(0.3, 0.03, 0.2), pos + Vector3(-0.2, 0.5, 0), "paper")


static func _tv(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(1.2, 0.7, 0.06), Vector3(0, 0, 0), "metal_dark")
	_box(n, Vector3(1.1, 0.6, 0.02), Vector3(0, 0, -0.04), "tv_screen")


static func _rug(parent: Node3D, pos: Vector3, size: Vector2) -> void:
	_box(parent, Vector3(size.x, 0.02, size.y), pos, "rug")


static func _bed(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(1.6, 0.35, 2.0), Vector3(0, 0.28, 0), "wood_dark")
	_box(n, Vector3(1.5, 0.22, 1.9), Vector3(0, 0.55, 0), "bed")
	_box(n, Vector3(1.5, 0.1, 0.5), Vector3(0, 0.68, -0.6), "fabric_sofa")
	_box(n, Vector3(1.0, 0.12, 0.3), Vector3(0, 0.72, -0.7), "paper")
	_box(n, Vector3(1.6, 0.7, 0.12), Vector3(0, 0.55, -1.02), "wood_dark")


static func _wardrobe(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(1.4, 2.1, 0.55), Vector3(0, 1.05, 0), "wood_dark")
	_box(n, Vector3(0.66, 1.9, 0.03), Vector3(-0.35, 1.05, 0.29), "wood")
	_box(n, Vector3(0.66, 1.9, 0.03), Vector3(0.35, 1.05, 0.29), "wood")
	_box(n, Vector3(0.04, 0.2, 0.03), Vector3(-0.05, 1.05, 0.32), "brass")
	_box(n, Vector3(0.04, 0.2, 0.03), Vector3(0.05, 1.05, 0.32), "brass")


static func _nightstand(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.45, 0.5, 0.4), pos + Vector3(0, 0.25, 0), "wood_dark")
	_box(parent, Vector3(0.3, 0.04, 0.26), pos + Vector3(0, 0.54, 0), "metal_dark")
	_cyl(parent, 0.1, 0.2, pos + Vector3(0, 0.62, 0), "ceramic", Vector3.ZERO, "LampBase", 10)


static func _kitchen_counter(parent: Node3D, pos: Vector3, rot_y: float, length: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(0.65, 0.9, length), Vector3(0, 0.45, 0), "wood_dark")
	_box(n, Vector3(0.7, 0.06, length), Vector3(0, 0.93, 0), "marble")
	for i in int(length / 0.9):
		_box(n, Vector3(0.03, 0.7, 0.78), Vector3(0.33, 0.45, -length * 0.5 + 0.5 + i * 0.9), "metal_dark")
	_box(n, Vector3(0.45, 0.03, 0.45), Vector3(0, 0.96, 0.4), "metal")
	_cyl(n, 0.03, 0.25, Vector3(0, 1.08, 0.4), "metal", Vector3.ZERO, "Faucet", 8)
	_box(n, Vector3(0.3, 0.25, 0.3), Vector3(0, 1.06, -0.6), "metal_dark")


static func _fridge(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.75, 1.85, 0.7), pos + Vector3(0, 0.93, 0), "ceramic")
	_box(parent, Vector3(0.7, 0.02, 0.66), pos + Vector3(0, 1.2, 0), "metal_dark")
	_box(parent, Vector3(0.05, 0.4, 0.04), pos + Vector3(0.25, 1.4, 0.37), "metal")


static func _dining_table(parent: Node3D, pos: Vector3, w: float = 1.6) -> void:
	_box(parent, Vector3(w, 0.06, 0.9), pos + Vector3(0, 0.72, 0), "wood")
	for x in [-w * 0.4, w * 0.4]:
		for z in [-0.32, 0.32]:
			_box(parent, Vector3(0.06, 0.7, 0.06), pos + Vector3(x, 0.35, z), "wood_dark")
	_chair(parent, pos + Vector3(0, 0, 0.8), 180.0)
	_chair(parent, pos + Vector3(0, 0, -0.8), 0.0)


static func _toilet(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.4, 0.35, 0.5), pos + Vector3(0, 0.2, 0), "ceramic")
	_box(parent, Vector3(0.42, 0.55, 0.2), pos + Vector3(0, 0.42, 0.2), "ceramic")
	_box(parent, Vector3(0.38, 0.05, 0.44), pos + Vector3(0, 0.4, -0.03), "ceramic")


static func _sink(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.7, 0.8, 0.45), pos + Vector3(0, 0.4, 0), "wood_dark")
	_box(parent, Vector3(0.75, 0.06, 0.5), pos + Vector3(0, 0.83, 0), "ceramic")
	_cyl(parent, 0.025, 0.18, pos + Vector3(0, 0.95, 0.12), "metal", Vector3.ZERO, "Tap", 8)


static func _mirror(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.8, 0.9, 0.04), pos, "metal_dark")
	_box(parent, Vector3(0.72, 0.82, 0.02), pos + Vector3(0, 0, -0.03), "mirror")


static func _counter(parent: Node3D, pos: Vector3, length: float, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(length, 1.0, 0.6), Vector3(0, 0.5, 0), "wood_dark")
	_box(n, Vector3(length + 0.1, 0.06, 0.7), Vector3(0, 1.03, 0), "marble")
	_box(n, Vector3(length * 0.4, 0.06, 0.3), Vector3(0, 1.1, 0), "metal_dark")


static func _register(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.4, 0.25, 0.35), pos + Vector3(0, 0.1, 0), "metal_dark")
	_box(parent, Vector3(0.3, 0.15, 0.02), pos + Vector3(0, 0.2, -0.18), "tv_screen")


static func _retail_shelf(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(0.45, 1.9, 2.4), Vector3(0, 0.95, 0), "metal_dark")
	for i in 4:
		_box(n, Vector3(0.4, 0.04, 2.3), Vector3(0, 0.25 + i * 0.45, 0), "metal")
		for j in 4:
			_box(n, Vector3(0.25, 0.22, 0.3), Vector3(0, 0.38 + i * 0.45, -0.85 + j * 0.5), "cardboard" if (i + j) % 2 == 0 else "can")


static func _crate(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	_box(parent, size, pos, "cardboard")
	_box(parent, Vector3(size.x + 0.02, 0.05, size.z + 0.02), pos + Vector3(0, size.y * 0.5, 0), "wood")


static func _shelf(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	for x in [-0.9, 0.9]:
		_box(n, Vector3(0.05, 2.2, 0.05), Vector3(x, 1.1, 0), "metal_dark")
	for i in 4:
		_box(n, Vector3(1.9, 0.05, 0.5), Vector3(0, 0.3 + i * 0.55, 0), "metal")
	for i in 6:
		_box(n, Vector3(0.35, 0.3, 0.35), Vector3(-0.6 + (i % 3) * 0.55, 0.45 + (i / 3) * 0.55, 0), "cardboard")


static func _workbench(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(2.4, 0.08, 0.8), pos + Vector3(0, 0.85, 0), "wood_dark")
	for x in [-1.1, 1.1]:
		for z in [-0.32, 0.32]:
			_box(parent, Vector3(0.07, 0.82, 0.07), pos + Vector3(x, 0.41, z), "metal_dark")
	_box(parent, Vector3(0.4, 0.1, 0.2), pos + Vector3(-0.6, 0.94, 0), "metal")
	_box(parent, Vector3(0.25, 0.08, 0.12), pos + Vector3(0.4, 0.93, 0), "can")


static func _barrel(parent: Node3D, pos: Vector3) -> void:
	_cyl(parent, 0.3, 0.85, pos + Vector3(0, 0.43, 0), "can", Vector3.ZERO, "Barrel", 16)
	_cyl(parent, 0.31, 0.06, pos + Vector3(0, 0.3, 0), "metal_dark", Vector3.ZERO, "Ring", 16)
	_cyl(parent, 0.31, 0.06, pos + Vector3(0, 0.6, 0), "metal_dark", Vector3.ZERO, "Ring", 16)


static func _tool_wall(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.05, 1.2, 2.2), pos, "metal_dark")
	for i in 5:
		_box(parent, Vector3(0.12, 0.35, 0.06), pos + Vector3(-0.1, -0.3 + (i % 3) * 0.35, -0.8 + i * 0.4), "rust")


static func _plant(parent: Node3D, pos: Vector3) -> void:
	_cyl(parent, 0.25, 0.4, pos + Vector3(0, 0.2, 0), "ceramic", Vector3.ZERO, "Pot", 10)
	MeshKit.sphere(parent, 0.42, pos + Vector3(0, 0.65, 0), "plant", "Bush", Vector3(1.0, 1.3, 1.0))


static func _office_desk(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(1.7, 0.06, 0.8), Vector3(0, 0.74, 0), "wood_dark")
	for x in [-0.75, 0.75]:
		for z in [-0.32, 0.32]:
			_box(n, Vector3(0.06, 0.72, 0.06), Vector3(x, 0.36, z), "metal_dark")
	_monitor(n, Vector3(0.0, 0.77, -0.12), 0.0)
	_box(n, Vector3(0.45, 0.02, 0.16), Vector3(0, 0.78, 0.22), "plastic")
	_box(n, Vector3(0.25, 0.03, 0.35), Vector3(0.5, 0.78, 0.1), "paper")


static func _monitor(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(0.55, 0.34, 0.04), Vector3(0, 0.2, 0), "metal_dark")
	_box(n, Vector3(0.5, 0.29, 0.02), Vector3(0, 0.2, -0.03), "tv_screen")
	_box(n, Vector3(0.06, 0.12, 0.06), Vector3(0, 0.06, 0), "metal_dark")
	_box(n, Vector3(0.28, 0.02, 0.18), Vector3(0, 0.01, 0), "metal_dark")


static func _chair(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(0.46, 0.06, 0.46), Vector3(0, 0.46, 0), "fabric_dark")
	_box(n, Vector3(0.46, 0.5, 0.06), Vector3(0, 0.72, 0.2), "fabric_dark")
	_cyl(n, 0.035, 0.36, Vector3(0, 0.23, 0), "metal_dark", Vector3.ZERO, "Post", 8)
	for i in 5:
		var a := TAU * i / 5.0
		_box(n, Vector3(0.28, 0.04, 0.05), Vector3(cos(a) * 0.14, 0.05, sin(a) * 0.14), "metal_dark", Vector3(0, rad_to_deg(a), 0))


static func _cabinet(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(1.0, 1.2, 0.45), pos + Vector3(0, 0.6, 0), "metal_dark")
	for i in 3:
		_box(parent, Vector3(0.85, 0.3, 0.03), pos + Vector3(0, 0.3 + i * 0.38, 0.24), "metal")
		_box(parent, Vector3(0.2, 0.03, 0.03), pos + Vector3(0, 0.3 + i * 0.38, 0.27), "brass")


static func _water_cooler(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.4, 1.0, 0.4), pos + Vector3(0, 0.5, 0), "ceramic")
	_cyl(parent, 0.18, 0.45, pos + Vector3(0, 1.2, 0), "water", Vector3.ZERO, "Jug", 12)
	_box(parent, Vector3(0.1, 0.1, 0.1), pos + Vector3(0, 0.8, -0.2), "metal")
