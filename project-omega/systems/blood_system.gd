class_name BloodSystem
extends RefCounted
## Efeitos de sangue e impacto: partículas GPUParticles3D + decals
## persistentes no chão com pool limitado. Totalmente estático (sem autoload).

const MAX_DECAIS := 24
const TEMPO_PARTICULAS := 1.5

static var _decais: Array = []
static var _textura_sangue: ImageTexture = null


## Sangue ao acertar um personagem.
static func spawn_sangue(pai: Node3D, ponto: Vector3, normal: Vector3) -> void:
	if pai == null or not is_instance_valid(pai):
		return
	var gore := SistemaGore.da_arvore(pai)
	if gore != null:
		gore.sangue_em(ponto, normal, null, 1.0)
		return
	_particulas(pai, ponto, normal, Color(0.55, 0.02, 0.02), 18, 0.09)
	_decal(pai, ponto)


## Poeira/faísca ao acertar o cenário.
static func impacto(pai: Node3D, ponto: Vector3, normal: Vector3) -> void:
	if pai == null or not is_instance_valid(pai):
		return
	var gore := SistemaGore.da_arvore(pai)
	if gore != null:
		gore.impacto(ponto, normal, null, 1.0)
		return
	_particulas(pai, ponto, normal, Color(0.6, 0.55, 0.45), 8, 0.045)


# --- Interno --------------------------------------------------------------

static func _particulas(pai: Node3D, ponto: Vector3, normal: Vector3, cor: Color, qtd: int, tamanho: float) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = qtd
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.local_coords = false

	var mat := ParticleProcessMaterial.new()
	mat.direction = normal
	mat.spread = 40.0
	mat.initial_velocity_min = 1.2
	mat.initial_velocity_max = 3.5
	mat.gravity = Vector3(0, -9.8, 0)
	mat.scale_min = 0.5
	mat.scale_max = 1.2
	mat.damping_min = 0.5
	mat.damping_max = 1.5
	p.process_material = mat

	var quad := QuadMesh.new()
	quad.size = Vector2(tamanho, tamanho)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = m
	p.draw_pass_1 = quad

	p.position = ponto + normal * 0.05
	pai.add_child(p)
	p.emitting = true

	# Limpeza garantida (não dependemos do sinal "finished" em headless).
	var arvore := pai.get_tree()
	if arvore != null:
		arvore.create_timer(TEMPO_PARTICULAS).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free())


static func _decal(pai: Node3D, ponto: Vector3) -> void:
	var mundo := pai.get_world_3d()
	if mundo == null:
		return
	var q := PhysicsRayQueryParameters3D.create(ponto + Vector3(0, 0.3, 0), ponto + Vector3(0, -3.0, 0), 1)
	var acerto := mundo.direct_space_state.intersect_ray(q)
	if acerto.is_empty():
		return
	var d := Decal.new()
	d.texture_albedo = _gerar_textura()
	d.modulate = Color(0.5, 0.02, 0.02, 0.85)
	d.albedo_mix = 0.9
	var tam := randf_range(0.6, 1.1)
	d.size = Vector3(tam, 0.6, tam)
	d.position = acerto["position"] + Vector3(0, 0.3, 0)
	d.rotation.y = randf_range(0, TAU)
	d.cull_mask = 0xFFFFF
	pai.add_child(d)

	_decais.append(d)
	while _decais.size() > MAX_DECAIS:
		var velho: Variant = _decais.pop_front()
		if is_instance_valid(velho):
			velho.queue_free()
	_decais = _decais.filter(func(x: Variant) -> bool: return is_instance_valid(x))


## Textura de mancha gerada proceduralmente (uma vez só).
static func _gerar_textura() -> ImageTexture:
	if _textura_sangue != null and is_instance_valid(_textura_sangue):
		return _textura_sangue
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	for i in 16:
		var cx := 64.0 + rng.randf_range(-26.0, 26.0)
		var cy := 64.0 + rng.randf_range(-26.0, 26.0)
		var raio := rng.randf_range(3.0, 11.0)
		for x in range(int(cx - raio), int(cx + raio) + 1):
			for y in range(int(cy - raio), int(cy + raio) + 1):
				if x < 0 or y < 0 or x >= 128 or y >= 128:
					continue
				var dist := Vector2(x - cx, y - cy).length()
				if dist <= raio:
					var alfa := clampf(1.0 - dist / raio, 0.0, 1.0)
					var atual := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(0.45, 0.02, 0.02, maxf(atual.a, alfa)))
	_textura_sangue = ImageTexture.create_from_image(img)
	return _textura_sangue
