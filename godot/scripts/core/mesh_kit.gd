class_name MeshKit
extends RefCounted
## Helpers para montar geometria e colisao proceduralmente.
## Tudo que o jogo mostra e construido com esses primitivos + materiais PBR.

# ---------------------------------------------------------------- meshes

static func box(parent: Node3D, size: Vector3, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Box") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Cylinder", segments: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func cone(parent: Node3D, radius: float, height: float, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Cone") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, radius: float, pos: Vector3, mat_id: String, nm: String = "Sphere", scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi


static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Capsule") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0 + 0.001)
	mesh.radial_segments = 12
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func quad(parent: Node3D, size: Vector2, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Quad") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var mesh := QuadMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- corpos estaticos

static func static_box(parent: Node3D, size: Vector3, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "StaticBox", visible: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	if visible:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		mi.material_override = MaterialLibrary.get_mat(mat_id)
		body.add_child(mi)
	parent.add_child(body)
	return body


static func static_collision(parent: Node3D, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Collision") -> StaticBody3D:
	return static_box(parent, size, pos, "concrete", rot_deg, nm, false)


static func static_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat_id: String, rot_deg: Vector3 = Vector3.ZERO, nm: String = "StaticCylinder") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	body.add_child(mi)
	parent.add_child(body)
	return body


# ---------------------------------------------------------------- corpos fisicos

static func rigid_box(parent: Node3D, size: Vector3, pos: Vector3, mat_id: String, mass: float = 8.0, rot_deg: Vector3 = Vector3.ZERO, nm: String = "Prop") -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = nm
	body.mass = mass
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | 8
	body.position = pos
	body.rotation_degrees = rot_deg
	body.continuous_cd = true
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	body.add_child(mi)
	parent.add_child(body)
	return body


static func rigid_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat_id: String, mass: float = 3.0, rot_deg: Vector3 = Vector3.ZERO, nm: String = "PropCyl") -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = nm
	body.mass = mass
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | 8
	body.position = pos
	body.rotation_degrees = rot_deg
	body.continuous_cd = true
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	body.add_child(mi)
	parent.add_child(body)
	return body


static func rigid_sphere(parent: Node3D, radius: float, pos: Vector3, mat_id: String, mass: float = 1.0, nm: String = "PropSphere") -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = nm
	body.mass = mass
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | 8
	body.position = pos
	body.continuous_cd = true
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat(mat_id)
	body.add_child(mi)
	parent.add_child(body)
	return body


# ---------------------------------------------------------------- luzes

static func omni(parent: Node3D, pos: Vector3, color: Color, energy: float, light_range: float, shadow: bool = true, attenuation: float = 1.2) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = attenuation
	l.shadow_enabled = shadow
	l.light_specular = 0.6
	parent.add_child(l)
	return l


static func spot(parent: Node3D, pos: Vector3, rot_deg: Vector3, color: Color, energy: float, light_range: float, angle: float, shadow: bool = true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.rotation_degrees = rot_deg
	l.light_color = color
	l.light_energy = energy
	l.spot_range = light_range
	l.spot_angle = angle
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l
