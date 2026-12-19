class_name Agua
extends Node3D
## Superfície de água animada (ETAPA 8): shader com ondas/normais baseadas em
## TIME, parâmetros ajustáveis e área de colisão que detecta corpos na água.

const CAMINHO_SHADER := "res://assets/shaders/agua.gdshader"

var largura := 15.0
var comprimento := 160.0
var material: ShaderMaterial
var area: Area3D


## Configura a superfície e a área (centro em y = altura).
func configurar(tamanho: Vector2, altura := 0.0) -> void:
	largura = tamanho.x
	comprimento = tamanho.y
	position.y = altura
	_construir()


func _construir() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura, comprimento)
	material = ShaderMaterial.new()
	material.shader = load(CAMINHO_SHADER) as Shader
	material.set_shader_parameter("velocidade", 1.0)
	material.set_shader_parameter("altura_onda", 0.06)
	var malha := MeshInstance3D.new()
	malha.name = "Superficie"
	malha.mesh = plano
	malha.material_override = material
	add_child(malha)
	# Área de colisão (volume da água).
	area = Area3D.new()
	area.name = "AreaAgua"
	area.collision_layer = 0
	area.collision_mask = RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(largura, 2.0, comprimento)
	col.shape = forma
	col.position.y = -1.0
	area.add_child(col)
	add_child(area)


## Corpos dentro da água (jogador, NPCs, objetos).
func corpos_na_agua() -> int:
	return area.get_overlapping_bodies().size() if area != null else 0


func definir_velocidade(valor: float) -> void:
	if material != null:
		material.set_shader_parameter("velocidade", valor)


func velocidade() -> float:
	if material == null:
		return 0.0
	return float(material.get_shader_parameter("velocidade"))


## A superfície é animada? (shader usa TIME)
func anima() -> bool:
	if material == null or material.shader == null:
		return false
	return material.shader.code.contains("TIME")
