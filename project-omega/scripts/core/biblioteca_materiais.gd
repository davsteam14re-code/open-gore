class_name BibliotecaMateriais
extends RefCounted
## Central de materiais PBR procedurais (pele, tecido, couro, metal...).
## Tudo é gerado por código: texturas de ruído via FastNoiseLite, sem assets externos.
## Os materiais ficam em cache e devem ser duplicados antes de mudar a cor.

static var _cache := {}


static func obter(id: String) -> StandardMaterial3D:
	if _cache.has(id) and is_instance_valid(_cache[id]):
		return _cache[id]
	var m := _construir(id)
	_cache[id] = m
	return m


static func _construir(id: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	match id:
		# --- pele / rosto
		"pele":
			m.albedo_color = Color("c98d6b")
			m.albedo_texture = _ruido(22, 40.0, 3, Color("b87a58"), Color("d9a586"))
			m.roughness = 0.62
			m.metallic = 0.0
			m.uv1_scale = Vector3(2.0, 2.0, 2.0)
		"cabelo":
			m.albedo_color = Color("221913")
			m.albedo_texture = _ruido(41, 60.0, 3, Color("0e0a07"), Color("3a2c1e"))
			m.roughness = 0.62
		"olho_branco":
			m.albedo_color = Color("e8e6e0")
			m.roughness = 0.12
		"iris":
			m.albedo_color = Color("4a7c59")
			m.roughness = 0.08
		"pupila":
			m.albedo_color = Color("050505")
			m.roughness = 0.08
		"labios":
			m.albedo_color = Color("9c5a52")
			m.roughness = 0.45
		"dentes":
			m.albedo_color = Color("e6e0d2")
			m.roughness = 0.3
		# --- tecidos
		"tecido":
			m.albedo_color = Color("3d4b52")
			m.albedo_texture = _ruido(19, 30.0, 3, Color("2a3438"), Color("55666e"))
			m.roughness = 0.96
			m.metallic = 0.0
		"tecido_escuro":
			m.albedo_color = Color("24242a")
			m.albedo_texture = _ruido(20, 35.0, 3, Color("151519"), Color("36363e"))
			m.roughness = 0.98
		"jeans":
			m.albedo_color = Color("2a3a55")
			m.albedo_texture = _ruido(42, 48.0, 3, Color("1c2840"), Color("3e5478"))
			m.roughness = 0.92
		# --- couros
		"couro":
			m.albedo_color = Color("2b1d18")
			m.albedo_texture = _ruido(21, 12.0, 4, Color("1a100c"), Color("4a3228"))
			m.roughness = 0.38
			m.metallic = 0.08
		"couro_marrom":
			m.albedo_color = Color("4a3424")
			m.albedo_texture = _ruido(43, 14.0, 4, Color("2e1e12"), Color("6a4c34"))
			m.roughness = 0.42
		# --- metais
		"metal":
			m.albedo_color = Color("9aa0a8")
			m.metallic = 0.95
			m.roughness = 0.28
		"metal_escuro":
			m.albedo_color = Color("34373d")
			m.metallic = 0.9
			m.roughness = 0.4
		"latao":
			m.albedo_color = Color("c9a227")
			m.metallic = 1.0
			m.roughness = 0.25
		# --- diversos
		"borracha":
			m.albedo_color = Color("1a1a1c")
			m.roughness = 0.85
		"plastico":
			m.albedo_color = Color("2a2d33")
			m.roughness = 0.45
		"ceramica":
			m.albedo_color = Color("e8e4de")
			m.roughness = 0.15
			m.metallic = 0.05
		"vidro":
			m.albedo_color = Color(0.65, 0.78, 0.85, 0.18)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.03
			m.metallic = 0.25
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			push_warning("[BibliotecaMateriais] Material desconhecido: " + id)
			m.albedo_color = Color.MAGENTA
			m.roughness = 0.8
	return m


## Duplica um material-base trocando a cor (usado por roupas e pele).
static func colorido(id: String, cor: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = obter(id).duplicate()
	m.albedo_color = cor
	return m


static func _ruido(semente: int, frequencia: float, oitavas: int, c0: Color, c1: Color, tamanho := 256) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = semente
	n.frequency = frequencia
	n.fractal_octaves = oitavas
	var grad := Gradient.new()
	grad.set_color(0, c0)
	grad.set_color(1, c1)
	var tex := NoiseTexture2D.new()
	tex.width = tamanho
	tex.height = tamanho
	tex.seamless = true
	tex.noise = n
	tex.color_ramp = grad
	return tex


static func limpar_cache() -> void:
	_cache.clear()
