class_name EfeitosVisuais
extends Node3D
## Efeitos visuais estilizados e configuráveis (ETAPA 8): poeira, faíscas,
## fumaça, respingo de água, folhas e marcas de contato. Cada tipo tem um pool
## fixo (reutilizado), limites por distância e por qualidade.

enum Tipo { POEIRA, FAISCAS, FUMACA, RESPINGO, FOLHAS, MARCA }

const NOMES := ["poeira", "faiscas", "fumaca", "respingo", "folhas", "marca"]
## Máximo de nós por tipo (pool).
const LIMITE_POR_TIPO := 3

## 0 baixa, 1 média, 2 alta.
var qualidade := 1
## Distância máxima do alvo para emitir (m).
var distancia_maxima := 25.0
## Referência de distância (jogador/câmera).
var alvo: Node3D = null

var emitidos := 0
var ignorados := 0

var _pools := {}
var _proximo := {}
var _tempo_marca := {}


func configurar(alvo_ref: Node3D = null) -> void:
	alvo = alvo_ref


func _process(delta: float) -> void:
	# Marcas de contato somem com o tempo.
	for marca in _tempo_marca.keys():
		if not is_instance_valid(marca):
			_tempo_marca.erase(marca)
			continue
		_tempo_marca[marca] -= delta
		if _tempo_marca[marca] <= 0.0:
			(marca as Node3D).visible = false
			_tempo_marca.erase(marca)


## Emite um efeito na posição. Retorna o nó usado (ou null se ignorado).
func emitir(tipo: int, posicao: Vector3) -> Node3D:
	if alvo != null and is_instance_valid(alvo) and posicao.distance_to(alvo.global_position) > distancia_maxima:
		ignorados += 1
		return null
	var no := _obter(tipo)
	no.global_position = posicao
	if no is CPUParticles3D:
		var particulas := no as CPUParticles3D
		particulas.emitting = false
		particulas.restart()
		particulas.emitting = true
	elif no is Node3D:
		(no as Node3D).visible = true
		if tipo == Tipo.MARCA:
			_tempo_marca[no] = 4.0
	emitidos += 1
	return no


func poeira(posicao: Vector3) -> Node3D:
	return emitir(Tipo.POEIRA, posicao)


func faiscas(posicao: Vector3) -> Node3D:
	return emitir(Tipo.FAISCAS, posicao)


func fumaca(posicao: Vector3) -> Node3D:
	return emitir(Tipo.FUMACA, posicao)


func respingo(posicao: Vector3) -> Node3D:
	return emitir(Tipo.RESPINGO, posicao)


func folhas(posicao: Vector3) -> Node3D:
	return emitir(Tipo.FOLHAS, posicao)


func marca_contato(posicao: Vector3, normal := Vector3.UP) -> Node3D:
	var no := emitir(Tipo.MARCA, posicao + normal * 0.01)
	if no != null:
		no.look_at_from_position(no.global_position, no.global_position + normal, Vector3.RIGHT)
	return no


## Quantidade de partículas configurada para um tipo (escala com a qualidade).
func quantidade(tipo: int) -> int:
	var base: int = [12, 16, 10, 14, 10, 1][tipo]
	var fator: float = [0.5, 1.0, 1.5][qualidade]
	return maxi(int(base * fator), 1)


## Nós ativos (visíveis/emitindo) no pool.
func ativos() -> int:
	var total := 0
	for tipo in _pools:
		for no in _pools[tipo]:
			if not is_instance_valid(no):
				continue
			if no is CPUParticles3D:
				if (no as CPUParticles3D).emitting:
					total += 1
			elif no is Node3D and (no as Node3D).visible:
				total += 1
	return total


func pool(tipo: int) -> Array:
	return _pools.get(tipo, [])


func _obter(tipo: int) -> Node3D:
	if not _pools.has(tipo):
		_pools[tipo] = []
	if _pools[tipo].size() < LIMITE_POR_TIPO:
		var novo := _criar(tipo)
		if novo == null:
			return Node3D.new()
		_pools[tipo].append(novo)
		return novo
	var indice := int(_proximo.get(tipo, 0))
	_proximo[tipo] = (indice + 1) % _pools[tipo].size()
	return _pools[tipo][indice]


func _criar(tipo: int) -> Node3D:
	if tipo == Tipo.MARCA:
		var marca := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.35, 0.01, 0.25)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.1, 0.08, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.material = mat
		marca.mesh = mesh
		add_child(marca)
		return marca
	var particulas := CPUParticles3D.new()
	particulas.name = "Efeito" + String(NOMES[tipo])
	particulas.one_shot = true
	particulas.emitting = false
	particulas.amount = quantidade(tipo)
	particulas.lifetime = 1.0
	particulas.explosiveness = 0.9
	particulas.local_coords = false
	particulas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particulas.emission_sphere_radius = 0.15
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.04, 0.04, 0.04)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	match tipo:
		Tipo.POEIRA:
			particulas.direction = Vector3.UP
			particulas.spread = 60.0
			particulas.initial_velocity_min = 0.4
			particulas.initial_velocity_max = 1.2
			particulas.gravity = Vector3(0, 0.4, 0)
			particulas.color = Color(0.6, 0.55, 0.45, 0.55)
			particulas.lifetime = 1.2
		Tipo.FAISCAS:
			particulas.direction = Vector3.UP
			particulas.spread = 75.0
			particulas.initial_velocity_min = 2.0
			particulas.initial_velocity_max = 4.5
			particulas.gravity = Vector3(0, -12, 0)
			particulas.color = Color(1.0, 0.7, 0.2)
			particulas.lifetime = 0.6
		Tipo.FUMACA:
			particulas.direction = Vector3.UP
			particulas.spread = 25.0
			particulas.initial_velocity_min = 0.3
			particulas.initial_velocity_max = 0.7
			particulas.gravity = Vector3(0.3, 0.6, 0)
			particulas.color = Color(0.4, 0.4, 0.42, 0.35)
			particulas.lifetime = 2.0
			mesh.size = Vector3(0.12, 0.12, 0.12)
		Tipo.RESPINGO:
			particulas.direction = Vector3.UP
			particulas.spread = 50.0
			particulas.initial_velocity_min = 1.2
			particulas.initial_velocity_max = 2.6
			particulas.gravity = Vector3(0, -9.8, 0)
			particulas.color = Color(0.55, 0.72, 0.9, 0.8)
			particulas.lifetime = 0.8
		Tipo.FOLHAS:
			particulas.direction = Vector3(1, 0.4, 0)
			particulas.spread = 90.0
			particulas.initial_velocity_min = 0.5
			particulas.initial_velocity_max = 1.5
			particulas.gravity = Vector3(0.5, -0.8, 0.2)
			particulas.color = Color(0.3, 0.55, 0.2)
			particulas.lifetime = 2.2
			mesh.size = Vector3(0.08, 0.01, 0.05)
	mat.albedo_color = particulas.color
	mesh.material = mat
	particulas.mesh = mesh
	add_child(particulas)
	return particulas
