class_name DecalManager
extends Node3D
## Manchas eficientes do ULTRA GORE SYSTEM: um único MultiMesh no ambiente
## (1 draw call, funciona no gl_compatibility sem Decal 3D) + quadros aderentes
## ao personagem presos aos anexos de osso. Pool limitado por perfil,
## persistência controlada e limpeza automática.

var config: EffectsConfiguration

var total_criadas := 0
var total_removidas := 0

var _multimesh: MultiMeshInstance3D
var _mm: MultiMesh
var _manchas: Array = []
var _proximo := 0
var _textura: ImageTexture
var _aderentes: Array = []


func configurar(config_ref: EffectsConfiguration) -> void:
	config = config_ref
	if _mm == null:
		_construir()
	elif _mm.instance_count != int(config.max_decalques):
		_manchas.clear()
		_proximo = 0
		_mm.instance_count = int(config.max_decalques)


func _construir() -> void:
	_textura = gerar_textura_mancha()
	_multimesh = MultiMeshInstance3D.new()
	_multimesh.name = "ManchasAmbiente"
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.albedo_texture = _textura
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.25
	material.metallic = 0.1
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	plano.material = material
	_mm.mesh = plano
	_mm.instance_count = int(config.max_decalques) if config != null else 48
	for i in _mm.instance_count:
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	_multimesh.multimesh = _mm
	add_child(_multimesh)


## Mancha no ambiente (chão, parede, objeto) orientada pela normal.
func manchar_ambiente(posicao: Vector3, normal: Vector3, tamanho := 1.0, cor := Color(0.42, 0.01, 0.02, 0.9), duracao := 20.0) -> int:
	if _mm == null:
		return -1
	var indice := _proximo
	_proximo = (_proximo + 1) % _mm.instance_count
	_manchas = _manchas.filter(func(m: Dictionary) -> bool: return int(m["indice"]) != indice)
	var base := _basis_da_normal(normal)
	var escala := clampf(tamanho, 0.1, 3.0)
	_mm.set_instance_transform(indice, Transform3D(base.scaled(Vector3(escala, 1.0, escala)), posicao + normal.normalized() * 0.02))
	_mm.set_instance_color(indice, cor)
	_manchas.append({"indice": indice, "tempo": 0.0, "duracao": duracao, "cor": cor})
	total_criadas += 1
	return indice


## Mancha aderente ao personagem (presa a um anexo de osso, acompanha a animação).
func manchar_personagem(anexo: Node3D, posicao_local: Vector3, tamanho := 0.35, cor := Color(0.4, 0.01, 0.02, 0.85)) -> MeshInstance3D:
	if anexo == null or config == null:
		return null
	var limite := maxi(2, int(config.max_decalques / 10))
	while _aderentes.size() >= limite:
		var velho: Dictionary = _aderentes.pop_front()
		if is_instance_valid(velho["no"]):
			(velho["no"] as Node).queue_free()
		total_removidas += 1
	var quad := MeshInstance3D.new()
	quad.name = "ManchaPersonagem"
	var plano := PlaneMesh.new()
	plano.size = Vector2(tamanho, tamanho)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _textura
	material.albedo_color = cor
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.2
	plano.material = material
	quad.mesh = plano
	quad.position = posicao_local
	anexo.add_child(quad)
	_aderentes.append({"no": quad, "tempo": 0.0, "duracao": 30.0})
	total_criadas += 1
	return quad


func _process(delta: float) -> void:
	# Envelhece as manchas do ambiente (desaparecem com o tempo).
	var restantes: Array = []
	for mancha in _manchas:
		mancha["tempo"] = float(mancha["tempo"]) + delta
		var razao := clampf(float(mancha["tempo"]) / float(mancha["duracao"]), 0.0, 1.0)
		if razao >= 1.0:
			if _mm != null:
				_mm.set_instance_transform(int(mancha["indice"]), Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			total_removidas += 1
			continue
		var cor: Color = mancha["cor"]
		cor.a = cor.a * (1.0 - razao)
		if _mm != null:
			_mm.set_instance_color(int(mancha["indice"]), cor)
		restantes.append(mancha)
	_manchas = restantes
	# Aderentes no personagem.
	var aderentes_restantes: Array = []
	for aderente in _aderentes:
		if not is_instance_valid(aderente["no"]):
			continue
		aderente["tempo"] = float(aderente["tempo"]) + delta
		var razao2 := clampf(float(aderente["tempo"]) / float(aderente["duracao"]), 0.0, 1.0)
		var material := ((aderente["no"] as MeshInstance3D).mesh as PlaneMesh).material as StandardMaterial3D
		if material != null:
			material.albedo_color.a = 0.85 * (1.0 - razao2)
		if razao2 >= 1.0:
			(aderente["no"] as Node).queue_free()
			total_removidas += 1
			continue
		aderentes_restantes.append(aderente)
	_aderentes = aderentes_restantes


func ativas() -> int:
	return _manchas.size() + _aderentes.size()


func manchas_ambiente() -> Array:
	return _manchas


func aderentes() -> Array:
	return _aderentes


func limpar() -> void:
	for mancha in _manchas:
		if _mm != null:
			_mm.set_instance_transform(int(mancha["indice"]), Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	_manchas.clear()
	for aderente in _aderentes:
		if is_instance_valid(aderente["no"]):
			(aderente["no"] as Node).queue_free()
	_aderentes.clear()


func _basis_da_normal(normal: Vector3) -> Basis:
	var cima := normal.normalized()
	var referencia := Vector3.UP if absf(cima.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := referencia.cross(cima).normalized()
	var z := x.cross(cima).normalized()
	return Basis(x, cima, z)


## Textura de mancha natural gerada em código (irregular, com gotas) - sem
## quadrados nem bolinhas perfeitas.
static func gerar_textura_mancha(tamanho := 128) -> ImageTexture:
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var centro := float(tamanho) * 0.5
	# Corpo principal com bordas irregulares.
	for i in 22:
		var cx := centro + rng.randf_range(-18.0, 18.0)
		var cy := centro + rng.randf_range(-18.0, 18.0)
		var raio := rng.randf_range(4.0, 14.0)
		_circulo(img, cx, cy, raio, 0.9)
	# Gotas satélites (algumas alongadas).
	for i in 26:
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(18.0, 58.0)
		var cx2 := centro + cos(ang) * dist
		var cy2 := centro + sin(ang) * dist * 0.8
		var raio2 := rng.randf_range(1.0, 4.0) * (1.0 - dist / 70.0)
		_circulo(img, cx2, cy2, maxf(raio2, 0.6), rng.randf_range(0.4, 0.9))
	return ImageTexture.create_from_image(img)


static func _circulo(img: Image, cx: float, cy: float, raio: float, alfa_max: float) -> void:
	for x in range(int(cx - raio), int(cx + raio) + 1):
		for y in range(int(cy - raio), int(cy + raio) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var dist := Vector2(x - cx, y - cy).length()
			if dist > raio:
				continue
			var alfa := clampf(1.0 - dist / raio, 0.0, 1.0) * alfa_max
			var atual := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(1, 1, 1, maxf(atual.a, alfa)))
