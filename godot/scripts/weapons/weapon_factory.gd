class_name WeaponFactory
extends RefCounted
## Modelos 3D das armas montados com primitivas + materiais PBR. Cada modelo tem um
## Marker3D "Muzzle" usado para flash, trilha e ejetor. Nada de assets externos.


static func build(model_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "WeaponModel"
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	root.add_child(muzzle)
	match model_id:
		"pistol": _pistol(root, muzzle)
		"shotgun": _shotgun(root, muzzle)
		"smg": _smg(root, muzzle)
		"machete": _machete(root, muzzle)
		"crowbar": _crowbar(root, muzzle)
		"bat": _bat(root, muzzle)
		_: _pistol(root, muzzle)
	return root


static func _b(parent: Node3D, size: Vector3, pos: Vector3, mat: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshKit.box(parent, size, pos, mat, rot)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _c(parent: Node3D, radius: float, height: float, pos: Vector3, mat: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshKit.cylinder(parent, radius, height, pos, mat, rot)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _pistol(root: Node3D, muzzle: Marker3D) -> void:
	_b(root, Vector3(0.036, 0.034, 0.17), Vector3(0, 0.018, -0.05), "gunmetal")
	_b(root, Vector3(0.03, 0.008, 0.15), Vector3(0, 0.037, -0.045), "metal_dark")
	_c(root, 0.011, 0.05, Vector3(0, 0.018, -0.152), "metal_dark", Vector3(90, 0, 0))
	_b(root, Vector3(0.034, 0.1, 0.052), Vector3(0, -0.045, 0.028), "plastic", Vector3(-12, 0, 0))
	_b(root, Vector3(0.038, 0.012, 0.04), Vector3(0, -0.095, 0.038), "metal_dark", Vector3(-12, 0, 0))
	_b(root, Vector3(0.03, 0.01, 0.036), Vector3(0, -0.012, -0.012), "metal_dark")
	_b(root, Vector3(0.007, 0.02, 0.008), Vector3(0, -0.02, -0.028), "brass")
	_b(root, Vector3(0.006, 0.008, 0.02), Vector3(0, 0.038, 0.028), "metal_dark")
	_b(root, Vector3(0.004, 0.012, 0.008), Vector3(0, 0.038, -0.125), "accent")
	_b(root, Vector3(0.037, 0.004, 0.075), Vector3(0, 0.033, -0.062), "accent")
	muzzle.position = Vector3(0, 0.018, -0.178)


static func _shotgun(root: Node3D, muzzle: Marker3D) -> void:
	_b(root, Vector3(0.045, 0.05, 0.19), Vector3(0, 0.012, -0.015), "gunmetal")
	_c(root, 0.016, 0.5, Vector3(0, 0.036, -0.29), "metal_dark", Vector3(90, 0, 0))
	_c(root, 0.012, 0.4, Vector3(0, 0.004, -0.25), "gunmetal", Vector3(90, 0, 0))
	_b(root, Vector3(0.04, 0.035, 0.095), Vector3(0, -0.004, -0.225), "wood_dark")
	_b(root, Vector3(0.042, 0.07, 0.17), Vector3(0, -0.018, 0.16), "wood", Vector3(7, 0, 0))
	_b(root, Vector3(0.036, 0.085, 0.05), Vector3(0, -0.05, 0.065), "wood_dark", Vector3(-18, 0, 0))
	_b(root, Vector3(0.032, 0.012, 0.05), Vector3(0, -0.02, 0.02), "metal_dark")
	_b(root, Vector3(0.008, 0.02, 0.008), Vector3(0, -0.03, 0.01), "brass")
	_b(root, Vector3(0.006, 0.008, 0.014), Vector3(0, 0.045, 0.075), "metal_dark")
	_c(root, 0.02, 0.024, Vector3(0, 0.04, -0.15), "accent", Vector3(90, 0, 0))
	muzzle.position = Vector3(0, 0.036, -0.545)


static func _smg(root: Node3D, muzzle: Marker3D) -> void:
	_b(root, Vector3(0.04, 0.06, 0.22), Vector3(0, 0.02, -0.03), "gunmetal")
	_b(root, Vector3(0.034, 0.03, 0.1), Vector3(0, 0.035, -0.16), "metal_dark")
	_c(root, 0.01, 0.09, Vector3(0, 0.028, -0.225), "metal_dark", Vector3(90, 0, 0))
	_b(root, Vector3(0.028, 0.11, 0.042), Vector3(0, -0.06, -0.015), "metal_dark", Vector3(-8, 0, 0))
	_b(root, Vector3(0.03, 0.09, 0.045), Vector3(0, -0.05, 0.07), "plastic", Vector3(-15, 0, 0))
	_b(root, Vector3(0.02, 0.03, 0.11), Vector3(0, 0.01, 0.12), "metal_dark")
	_b(root, Vector3(0.03, 0.012, 0.04), Vector3(0, -0.015, 0.015), "metal_dark")
	_b(root, Vector3(0.008, 0.02, 0.008), Vector3(0, -0.025, 0.005), "brass")
	_b(root, Vector3(0.041, 0.004, 0.1), Vector3(0, 0.048, -0.05), "accent")
	_b(root, Vector3(0.006, 0.008, 0.02), Vector3(0, 0.052, 0.06), "metal_dark")
	muzzle.position = Vector3(0, 0.028, -0.275)


static func _machete(root: Node3D, muzzle: Marker3D) -> void:
	_c(root, 0.017, 0.12, Vector3(0, 0, 0.03), "leather", Vector3(90, 0, 0))
	_b(root, Vector3(0.052, 0.014, 0.014), Vector3(0, 0, -0.035), "metal_dark")
	_b(root, Vector3(0.01, 0.05, 0.3), Vector3(0, 0.008, -0.19), "metal")
	_b(root, Vector3(0.006, 0.028, 0.12), Vector3(0.008, 0.006, -0.31), "metal", Vector3(0, 0, -8))
	_b(root, Vector3(0.012, 0.012, 0.03), Vector3(0, -0.02, -0.02), "brass")
	_b(root, Vector3(0.02, 0.004, 0.06), Vector3(0, 0.02, -0.15), "blood")
	muzzle.position = Vector3(0, 0.006, -0.4)


static func _crowbar(root: Node3D, muzzle: Marker3D) -> void:
	_c(root, 0.013, 0.55, Vector3(0, 0, -0.15), "can", Vector3(90, 0, 0))
	_c(root, 0.016, 0.12, Vector3(0, 0, 0.14), "leather", Vector3(90, 0, 0))
	_c(root, 0.013, 0.12, Vector3(0.02, 0.0, -0.44), "can", Vector3(60, 0, 40))
	_b(root, Vector3(0.03, 0.012, 0.05), Vector3(0.05, -0.005, -0.49), "can", Vector3(0, 25, 0))
	_b(root, Vector3(0.012, 0.03, 0.02), Vector3(-0.04, 0.0, -0.45), "can", Vector3(0, 0, 30))
	muzzle.position = Vector3(0.01, 0, -0.5)


static func _bat(root: Node3D, muzzle: Marker3D) -> void:
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.032
	barrel.bottom_radius = 0.016
	barrel.height = 0.56
	barrel.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = barrel
	mi.material_override = MaterialLibrary.get_mat("wood")
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.position = Vector3(0, 0, -0.2)
	root.add_child(mi)
	_c(root, 0.016, 0.14, Vector3(0, 0, 0.12), "leather", Vector3(90, 0, 0))
	_c(root, 0.02, 0.012, Vector3(0, 0, 0.19), "metal_dark", Vector3(90, 0, 0))
	_b(root, Vector3(0.02, 0.004, 0.09), Vector3(0, 0.03, -0.12), "blood")
	muzzle.position = Vector3(0, 0, -0.49)
