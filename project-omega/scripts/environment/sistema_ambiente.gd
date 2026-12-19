class_name SistemaAmbiente
extends Node3D
## Sistema ambiental (ETAPA 8): céu dinâmico (sol, lua, estrelas, nuvens),
## vento, chuva, neblina e integração com o ciclo dia/noite. O clima é
## configurável (limpo, nublado, chuva, neblina, vento) e afeta o visual com
## partículas otimizadas (pool fixo de chuva).

enum Clima { LIMPO, NUBLADO, CHUVA, NEBLINA, VENTO }

const NOMES_CLIMA := ["limpo", "nublado", "chuva", "neblina", "vento"]

var ciclo: CicloDiaNoite
var sol: DirectionalLight3D
var lua: DirectionalLight3D
var ambiente: Environment
var clima: Clima = Clima.LIMPO
## Força do vento (0..1).
var vento := 0.2
## Opacidade das nuvens (0..1).
var nuvens_opacidade := 0.12
## Qualidade das partículas (0 baixa, 1 média, 2 alta).
var qualidade := 1
## Alvo que a chuva acompanha (jogador).
var alvo: Node3D = null
## Fator de luz do sol aplicado pelo clima (multiplicado no ciclo).
var fator_clima := 1.0

var _chuva: CPUParticles3D
var _nuvens: Node3D
var _estrelas: MultiMeshInstance3D
var _lua_malha: MeshInstance3D
var _densidade_neblina := 0.0
var _chuva_base := 240


func _ready() -> void:
	_construir()


func _construir() -> void:
	# Ambiente com céu procedural dinâmico.
	var mundo := WorldEnvironment.new()
	mundo.name = "AmbienteMundo"
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	material_ceu.sky_top_color = Color(0.15, 0.3, 0.55)
	material_ceu.sky_horizon_color = Color(0.6, 0.68, 0.8)
	material_ceu.ground_bottom_color = Color(0.08, 0.08, 0.1)
	material_ceu.ground_horizon_color = Color(0.35, 0.35, 0.4)
	material_ceu.sun_angle_max = 20.0
	ceu.sky_material = material_ceu
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.55, 0.52, 0.5)
	ambiente.ambient_light_energy = 0.6
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.fog_enabled = false
	ambiente.fog_light_color = Color(0.6, 0.65, 0.7)
	mundo.environment = ambiente
	add_child(mundo)

	# Sol.
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-55, 35, 0)
	sol.shadow_enabled = true
	sol.light_energy = 1.1
	sol.light_color = Color(1.0, 0.96, 0.9)
	add_child(sol)
	# Lua (luz fraca e fria).
	lua = DirectionalLight3D.new()
	lua.name = "Lua"
	lua.rotation_degrees = Vector3(-40, 200, 0)
	lua.light_energy = 0.0
	lua.light_color = Color(0.65, 0.72, 0.95)
	lua.shadow_enabled = false
	add_child(lua)

	# Estrelas (instancing de pontos num domo).
	_estrelas = MultiMeshInstance3D.new()
	_estrelas.name = "Estrelas"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var estrela := SphereMesh.new()
	estrela.radius = 0.12
	estrela.height = 0.24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 0.95)
	estrela.material = mat
	mm.mesh = estrela
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	mm.instance_count = 90
	for i in 90:
		var ang := rng.randf_range(0.0, TAU)
		var altura := rng.randf_range(0.25, 1.0)
		var raio := 90.0
		var pos := Vector3(cos(ang) * raio * (1.0 - altura * 0.5), 30.0 + altura * 60.0, sin(ang) * raio * (1.0 - altura * 0.5))
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
	_estrelas.multimesh = mm
	_estrelas.visible = false
	add_child(_estrelas)

	# Lua visível (malha emissiva).
	_lua_malha = MeshInstance3D.new()
	_lua_malha.name = "LuaMalha"
	var lua_mesh := SphereMesh.new()
	lua_mesh.radius = 2.2
	lua_mesh.height = 4.4
	var lua_mat := StandardMaterial3D.new()
	lua_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lua_mat.albedo_color = Color(0.9, 0.9, 0.85)
	lua_mat.emission_enabled = true
	lua_mat.emission = Color(0.8, 0.82, 0.9)
	lua_mesh.material = lua_mat
	_lua_malha.mesh = lua_mesh
	_lua_malha.position = Vector3(-60, 55, -30)
	_lua_malha.visible = false
	add_child(_lua_malha)

	# Nuvens (quads altos que derivam com o vento).
	_nuvens = Node3D.new()
	_nuvens.name = "Nuvens"
	add_child(_nuvens)
	for i in 5:
		var nuvem := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(14 + i * 3, 0.6, 8 + i * 2)
		var nuvem_mat := StandardMaterial3D.new()
		nuvem_mat.albedo_color = Color(0.9, 0.92, 0.95, nuvens_opacidade)
		nuvem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nuvem_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = nuvem_mat
		nuvem.mesh = mesh
		nuvem.position = Vector3(-40 + i * 20, 26 + i * 2.0, -20 + i * 9)
		_nuvens.add_child(nuvem)

	# Chuva: pool FIXO de partículas (limitado e otimizado).
	_chuva = CPUParticles3D.new()
	_chuva.name = "Chuva"
	_chuva.emitting = false
	_chuva.amount = _chuva_base
	_chuva.lifetime = 0.9
	_chuva.one_shot = false
	var pingo := BoxMesh.new()
	pingo.size = Vector3(0.015, 0.35, 0.015)
	var pingo_mat := StandardMaterial3D.new()
	pingo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pingo_mat.albedo_color = Color(0.65, 0.75, 0.9, 0.6)
	pingo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pingo.material = pingo_mat
	_chuva.mesh = pingo
	_chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_chuva.emission_box_extents = Vector3(16, 1, 16)
	_chuva.direction = Vector3(0, -1, 0)
	_chuva.spread = 6.0
	_chuva.gravity = Vector3(0, -22, 0)
	_chuva.initial_velocity_min = 2.0
	_chuva.initial_velocity_max = 4.0
	_chuva.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 30, 40))
	add_child(_chuva)

	# Ciclo dia/noite universal.
	ciclo = CicloDiaNoite.new()
	ciclo.name = "Ciclo"
	add_child(ciclo)
	ciclo.configurar(sol, ambiente, [], lua)
	definir_clima("limpo")


func _process(delta: float) -> void:
	# Nuvens derivam com o vento.
	if _nuvens != null:
		for nuvem in _nuvens.get_children():
			if nuvem is Node3D:
				var n := nuvem as Node3D
				n.position.x += vento * delta * 6.0
				if n.position.x > 80.0:
					n.position.x = -80.0
	# Estrelas e lua só à noite.
	if ciclo != null:
		_estrelas.visible = ciclo.noite
		_lua_malha.visible = ciclo.noite
	# Chuva acompanha o alvo.
	if _chuva != null and alvo != null and is_instance_valid(alvo):
		_chuva.global_position = alvo.global_position + Vector3(0, 12, 0)


## Define o clima pelo nome ("limpo", "nublado", "chuva", "neblina", "vento").
func definir_clima(nome: String) -> bool:
	var indice := NOMES_CLIMA.find(nome)
	if indice < 0:
		return false
	definir_clima_tipo(indice)
	return true


func definir_clima_tipo(tipo: int) -> void:
	clima = tipo
	match clima:
		Clima.LIMPO:
			vento = 0.2
			nuvens_opacidade = 0.12
			_densidade_neblina = 0.0
			fator_clima = 1.0
		Clima.NUBLADO:
			vento = 0.35
			nuvens_opacidade = 0.6
			_densidade_neblina = 0.12
			fator_clima = 0.65
		Clima.CHUVA:
			vento = 0.5
			nuvens_opacidade = 0.9
			_densidade_neblina = 0.3
			fator_clima = 0.4
		Clima.NEBLINA:
			vento = 0.1
			nuvens_opacidade = 0.3
			_densidade_neblina = 0.85
			fator_clima = 0.5
		Clima.VENTO:
			vento = 1.0
			nuvens_opacidade = 0.4
			_densidade_neblina = 0.05
			fator_clima = 0.9
	_aplicar_clima()


func _aplicar_clima() -> void:
	if ambiente != null:
		ambiente.fog_enabled = _densidade_neblina > 0.0
		ambiente.fog_density = _densidade_neblina
	if _nuvens != null:
		for nuvem in _nuvens.get_children():
			if nuvem is MeshInstance3D:
				var material := (nuvem as MeshInstance3D).mesh.material as StandardMaterial3D
				if material != null:
					material.albedo_color.a = nuvens_opacidade
	if _chuva != null:
		_chuva.emitting = clima == Clima.CHUVA
		var fator: float = [0.5, 1.0, 1.0][qualidade]
		_chuva.amount = maxi(int(_chuva_base * fator), 20)
	if ciclo != null:
		ciclo.fator_clima = fator_clima
		ciclo._aplicar()


func nome_clima() -> String:
	return NOMES_CLIMA[clima]


func chuva_ativa() -> bool:
	return _chuva != null and _chuva.emitting


func chuva_quantidade() -> int:
	return _chuva.amount if _chuva != null else 0


func estrelas_visiveis() -> bool:
	return _estrelas != null and _estrelas.visible


func nuvens() -> Node3D:
	return _nuvens


## Define a qualidade das partículas (0 baixa, 1 média, 2 alta).
func definir_qualidade(nova: int) -> void:
	qualidade = clampi(nova, 0, 2)
	_aplicar_clima()


## Alvo que a chuva acompanha (normalmente o jogador).
func configurar_alvo(no: Node3D) -> void:
	alvo = no
