class_name KitMalhas
extends RefCounted
## Helpers para montar geometria procedural (GDScript puro, sem assets externos).
## Todas as funções recebem o material já resolvido e devolvem o MeshInstance3D criado.

# --- Primitivas -----------------------------------------------------------

static func caixa(pai: Node3D, tamanho: Vector3, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Caixa") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := BoxMesh.new()
	malha.size = tamanho
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


static func esfera(pai: Node3D, raio: float, pos: Vector3, material: Material, escala := Vector3.ONE, nome := "Esfera") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = 16
	malha.rings = 8
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


static func capsula(pai: Node3D, raio: float, altura: float, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Capsula") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := CapsuleMesh.new()
	malha.radius = raio
	malha.height = maxf(altura, raio * 2.0 + 0.001)
	malha.radial_segments = 12
	malha.rings = 4
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


static func cilindro(pai: Node3D, raio: float, altura: float, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Cilindro", segmentos := 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = segmentos
	malha.rings = 1
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


static func cone(pai: Node3D, raio: float, altura: float, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Cone") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := CylinderMesh.new()
	malha.top_radius = 0.0
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 14
	malha.rings = 1
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


static func quad(pai: Node3D, tamanho: Vector2, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Quad") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := QuadMesh.new()
	malha.size = tamanho
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


static func toro(pai: Node3D, raio_interno: float, raio_externo: float, pos: Vector3, material: Material, giro := Vector3.ZERO, nome := "Toro") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := TorusMesh.new()
	malha.inner_radius = raio_interno
	malha.outer_radius = raio_externo
	malha.rings = 18
	malha.ring_segments = 8
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


# --- Utilidades ------------------------------------------------------------

## Capsula orientada entre dois pontos (membro: braços, pernas, dedos).
static func membro(pai: Node3D, de: Vector3, para: Vector3, raio: float, material: Material, nome := "Membro") -> MeshInstance3D:
	var direcao := para - de
	var comprimento := direcao.length()
	var meio := (de + para) * 0.5
	var mi := capsula(pai, raio, comprimento + raio, Vector3.ZERO, material, Vector3.ZERO, nome)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, direcao.normalized())), meio)
	return mi


## Remove sombra de um nó (detalhes faciais pequenos não precisam projetar sombra).
static func sem_sombra(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
