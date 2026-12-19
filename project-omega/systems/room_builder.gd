class_name RoomBuilder
extends RefCounted
## Utilitários estáticos para montar cenários 3D por código (GDScript puro).
## Mantém as camadas de física e os materiais padronizados do projeto.

const CAMADA_MUNDO := 1
const CAMADA_JOGADOR := 2
const CAMADA_NPC := 4
const CAMADA_OBJETOS := 8

static var _materiais := {}


# --- Materiais ------------------------------------------------------------

static func material(cor: Color, metalico := 0.0, rugosidade := 0.9) -> StandardMaterial3D:
	var chave := "%s|%.2f|%.2f" % [cor.to_html(), metalico, rugosidade]
	if _materiais.has(chave) and is_instance_valid(_materiais[chave]):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metalico
	m.roughness = rugosidade
	_materiais[chave] = m
	return m


static func material_emissivo(cor: Color, energia := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	return m


# --- Geometria estática ---------------------------------------------------

## Caixa com malha + colisão estática (piso, paredes, plataformas...).
static func caixa_estatica(pai: Node, nome: String, tamanho: Vector3, pos: Vector3, cor: Color, giro := Vector3.ZERO) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = CAMADA_MUNDO
	corpo.collision_mask = 0
	corpo.position = pos
	corpo.rotation = giro

	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = material(cor)
	malha.mesh = mesh
	corpo.add_child(malha)

	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	col.shape = forma
	corpo.add_child(col)

	pai.add_child(corpo)
	return corpo


## Caixa apenas visual (sem colisão), para detalhes.
static func malha_caixa(pai: Node, nome: String, tamanho: Vector3, pos: Vector3, cor: Color, giro := Vector3.ZERO, emissiva := false) -> MeshInstance3D:
	var malha := MeshInstance3D.new()
	malha.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = material_emissivo(cor) if emissiva else material(cor)
	malha.mesh = mesh
	malha.position = pos
	malha.rotation = giro
	pai.add_child(malha)
	return malha


# --- Corpos físicos -------------------------------------------------------

static func _preparar_rigido(corpo: RigidBody3D, nome: String, pos: Vector3, massa: float) -> void:
	corpo.name = nome
	corpo.mass = massa
	corpo.collision_layer = CAMADA_OBJETOS
	corpo.collision_mask = CAMADA_MUNDO | CAMADA_JOGADOR | CAMADA_NPC | CAMADA_OBJETOS
	corpo.position = pos


static func _add_malha(pai: Node3D, tamanho: Vector3, pos: Vector3, cor: Color) -> void:
	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = material(cor)
	malha.mesh = mesh
	malha.position = pos
	pai.add_child(malha)


static func _add_colisao_caixa(pai: Node3D, tamanho: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	col.shape = forma
	col.position = pos
	pai.add_child(col)


## Caixa física (empurrável/atirável).
static func caixa_fisica(pai: Node, nome: String, tamanho: Vector3, pos: Vector3, cor: Color, massa := 8.0) -> RigidBody3D:
	var corpo := RigidBody3D.new()
	_preparar_rigido(corpo, nome, pos, massa)
	_add_malha(corpo, tamanho, Vector3.ZERO, cor)
	_add_colisao_caixa(corpo, tamanho, Vector3.ZERO)
	pai.add_child(corpo)
	return corpo


## Barril de metal (cilindro).
static func barril_fisico(pai: Node, pos: Vector3, cor: Color) -> RigidBody3D:
	var corpo := RigidBody3D.new()
	_preparar_rigido(corpo, "Barril", pos, 12.0)
	var malha := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.32
	mesh.bottom_radius = 0.32
	mesh.height = 0.9
	mesh.material = material(cor, 0.5, 0.5)
	malha.mesh = mesh
	corpo.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.32
	forma.height = 0.9
	col.shape = forma
	corpo.add_child(col)
	pai.add_child(corpo)
	return corpo


## Cadeira simples composta (assento + encosto + pernas).
static func cadeira_fisica(pai: Node, pos: Vector3, cor: Color) -> RigidBody3D:
	var corpo := RigidBody3D.new()
	_preparar_rigido(corpo, "Cadeira", pos, 6.0)
	_add_malha(corpo, Vector3(0.55, 0.08, 0.55), Vector3(0, 0.45, 0), cor)
	_add_malha(corpo, Vector3(0.55, 0.55, 0.07), Vector3(0, 0.73, -0.24), cor)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_malha(corpo, Vector3(0.06, 0.45, 0.06), Vector3(sx * 0.22, 0.22, sz * 0.22), Color(0.2, 0.16, 0.12))
	# Colisão: assento + encosto (as pernas são visuais).
	_add_colisao_caixa(corpo, Vector3(0.55, 0.1, 0.55), Vector3(0, 0.45, 0))
	_add_colisao_caixa(corpo, Vector3(0.55, 0.55, 0.08), Vector3(0, 0.73, -0.24))
	pai.add_child(corpo)
	return corpo


## Luminária industrial: suporte + lâmpada emissiva + luz local opcional.
static func luminaria(pai: Node, pos: Vector3, com_luz := true, energia := 1.0) -> void:
	malha_caixa(pai, "LuminariaSuporte", Vector3(1.2, 0.12, 0.4), pos + Vector3(0, 0.25, 0), Color(0.15, 0.15, 0.17))
	malha_caixa(pai, "LuminariaLampada", Vector3(1.0, 0.08, 0.28), pos, Color(1.0, 0.92, 0.7), Vector3.ZERO, true)
	if not com_luz:
		return
	var luz := OmniLight3D.new()
	luz.position = pos + Vector3(0, -0.3, 0)
	luz.light_color = Color(1.0, 0.9, 0.72)
	luz.light_energy = energia
	luz.omni_range = 9.0
	luz.shadow_enabled = false  # sombra só na luz principal (performance)
	pai.add_child(luz)
