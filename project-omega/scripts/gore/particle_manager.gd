class_name ParticleManager
extends Node3D
## Pool de partículas 3D do ULTRA GORE SYSTEM: formas naturais (gotas, poeira,
## estilhaços), variação de tamanho/cor/transparência, LOD por distância e
## limites por perfil. Nada é criado por emissão depois do pool cheio.

enum Tipo { SANGUE, POEIRA, DETRITOS, FAISCAS, FUMACA }

const TIPOS := ["sangue", "poeira", "detritos", "faiscas", "fumaca"]

var config: EffectsConfiguration
var alvo: Node3D = null

var emitidas := 0
var ignoradas := 0
## Quantidade de partículas do último efeito emitido (consulta de teste).
var ultima_quantidade := 0

var _pools := {}
var _indices := {}
var _limite_por_tipo := 4
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func configurar(alvo_ref: Node3D, config_ref: EffectsConfiguration) -> void:
	alvo = alvo_ref
	aplicar_configuracao(config_ref)


func aplicar_configuracao(cfg: EffectsConfiguration) -> void:
	config = cfg
	_limite_por_tipo = clampi(int(cfg.max_particulas / 12), 2, 10)


## Emite um efeito. Retorna o emissor usado (ou null se longe/demais).
func emitir(tipo: int, posicao: Vector3, normal: Vector3, intensidade := 1.0, cor := Color.WHITE) -> CPUParticles3D:
	if config == null:
		return null
	if alvo != null and is_instance_valid(alvo) and posicao.distance_to(alvo.global_position) > config.distancia:
		ignoradas += 1
		return null
	var emissor := _obter(tipo)
	if emissor == null:
		return null
	emissor.global_position = posicao + normal.normalized() * 0.05
	emissor.direction = normal.normalized()
	var fator := config.sangue if tipo == Tipo.SANGUE else 1.0
	emissor.amount = clampi(int(emissor.get_meta("base", 10) * intensidade * fator), 1, int(emissor.get_meta("base", 10)) * 2)
	ultima_quantidade = emissor.amount
	emissor.color = cor
	emissor.emitting = false
	emissor.restart()
	emissor.emitting = true
	emitidas += 1
	return emissor


func _obter(tipo: int) -> CPUParticles3D:
	if not _pools.has(tipo):
		_pools[tipo] = []
	if (_pools[tipo] as Array).size() < _limite_por_tipo:
		var novo := _criar(tipo)
		_pools[tipo].append(novo)
		return novo
	var lista: Array = _pools[tipo]
	var indice := int(_indices.get(tipo, 0))
	_indices[tipo] = (indice + 1) % lista.size()
	return lista[indice]


func pool(tipo: int) -> Array:
	return _pools.get(tipo, [])


func ativas() -> int:
	var total := 0
	for tipo in _pools:
		for emissor in _pools[tipo]:
			if is_instance_valid(emissor) and (emissor as CPUParticles3D).emitting:
				total += 1
	return total


func limpar() -> void:
	for tipo in _pools:
		for emissor in _pools[tipo]:
			if is_instance_valid(emissor):
				(emissor as CPUParticles3D).queue_free()
	_pools.clear()
	_indices.clear()


func _criar(tipo: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Efeito" + String(TIPOS[tipo]).capitalize()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.92
	p.randomness = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := SphereMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	var base := 10
	match tipo:
		Tipo.SANGUE:
			# Gota alongada (forma natural, nada de quadrado).
			mesh.radius = 0.014
			mesh.height = 0.055
			mat.albedo_color = Color(0.45, 0.01, 0.02, 0.95)
			mat.roughness = 0.15
			mat.metallic = 0.05
			p.gravity = Vector3(0, -13.0, 0)
			p.initial_velocity_min = 1.5
			p.initial_velocity_max = 4.0
			p.spread = 32.0
			p.damping_min = 0.4
			p.damping_max = 1.2
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.6
			p.lifetime = 1.1
			base = 18
		Tipo.POEIRA:
			mesh.radius = 0.05
			mesh.height = 0.1
			mat.albedo_color = Color(0.62, 0.58, 0.5, 0.4)
			mat.roughness = 1.0
			p.gravity = Vector3(0, 0.6, 0)
			p.initial_velocity_min = 0.4
			p.initial_velocity_max = 1.4
			p.spread = 70.0
			p.damping_min = 1.0
			p.damping_max = 2.0
			p.scale_amount_min = 0.8
			p.scale_amount_max = 2.2
			p.lifetime = 1.3
			base = 10
		Tipo.DETRITOS:
			mesh.radius = 0.02
			mesh.height = 0.03
			mat.albedo_color = Color(0.5, 0.48, 0.45)
			mat.roughness = 0.9
			p.gravity = Vector3(0, -12.0, 0)
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 5.0
			p.spread = 55.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.8
			p.lifetime = 0.9
			base = 12
		Tipo.FAISCAS:
			mesh.radius = 0.006
			mesh.height = 0.08
			mat.albedo_color = Color(1.0, 0.75, 0.25, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.6, 0.15)
			mat.emission_energy_multiplier = 2.0
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			p.gravity = Vector3(0, -14.0, 0)
			p.initial_velocity_min = 2.5
			p.initial_velocity_max = 6.0
			p.spread = 60.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.4
			p.lifetime = 0.5
			base = 14
		Tipo.FUMACA:
			mesh.radius = 0.08
			mesh.height = 0.16
			mat.albedo_color = Color(0.35, 0.35, 0.37, 0.3)
			mat.roughness = 1.0
			p.gravity = Vector3(0.2, 0.8, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.9
			p.spread = 35.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.5
			p.lifetime = 2.0
			base = 8
	mesh.material = mat
	p.mesh = mesh
	p.set_meta("base", base)
	p.amount = base
	# Desvanecimento (transparência ao longo da vida).
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(1, 1, 1, 1))
	gradiente.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = gradiente
	add_child(p)
	return p
