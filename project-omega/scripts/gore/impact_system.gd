class_name ImpactSystem
extends Node3D
## Impactos avançados do ULTRA GORE SYSTEM: efeitos por superfície (asfalto,
## metal, madeira, concreto, vidro, terra), intensidade proporcional ao impacto,
## partículas com física (detritos em pool de corpos rígidos), poeira, som e
## reação de animação nos personagens.

var config: EffectsConfiguration
var alvo: Node3D = null
var particulas: ParticleManager
var decalques: DecalManager
var audio: AudioImpactManager

var impactos := 0
var detritos_ativos := 0
var ultima_superficie := SurfaceDetection.Superficie.DESCONHECIDA

var _rng := RandomNumberGenerator.new()
var _detritos: Array[RigidBody3D] = []
var _livres: Array[RigidBody3D] = []
var _tempos_detritos: Array = []


func _ready() -> void:
	_rng.randomize()


func configurar(alvo_ref: Node3D, particulas_ref: ParticleManager, decalques_ref: DecalManager, audio_ref: AudioImpactManager, config_ref: EffectsConfiguration) -> void:
	alvo = alvo_ref
	particulas = particulas_ref
	decalques = decalques_ref
	audio = audio_ref
	config = config_ref


func aplicar_configuracao(cfg: EffectsConfiguration) -> void:
	config = cfg


## Processa um impacto. Retorna {superficie, nome, intensidade, reacao}.
func impacto(ponto: Vector3, normal: Vector3, corpo: Object = null, intensidade := 1.0) -> Dictionary:
	var superficie := SurfaceDetection.classificar(corpo)
	ultima_superficie = superficie
	if config != null and alvo != null and is_instance_valid(alvo) and ponto.distance_to(alvo.global_position) > config.distancia:
		return {}
	var forca := clampf(intensidade, 0.2, 2.0)
	var cor := SurfaceDetection.cor(superficie)
	impactos += 1
	if particulas != null:
		particulas.emitir(ParticleManager.Tipo.POEIRA, ponto, normal, forca, cor)
		if SurfaceDetection.tem_faisca(superficie):
			particulas.emitir(ParticleManager.Tipo.FAISCAS, ponto, normal, forca, Color(1.0, 0.75, 0.3))
		if superficie != SurfaceDetection.Superficie.CARNE:
			particulas.emitir(ParticleManager.Tipo.DETRITOS, ponto, normal, forca, cor)
	if decalques != null and superficie != SurfaceDetection.Superficie.CARNE:
		decalques.manchar_ambiente(ponto, normal, 0.35 + forca * 0.3, Color(cor.r, cor.g, cor.b, 0.55), 14.0)
	if audio != null:
		audio.tocar(superficie, ponto, forca * 0.7)
	_criar_detrito_fisico(ponto, normal, cor)
	# Reação de animação: personagens atingidos reagem antes do ragdoll.
	var reacao := ""
	if corpo is Node and (corpo as Node).has_meta("npc"):
		var npc_obj: Variant = (corpo as Node).get_meta("npc")
		if npc_obj != null and npc_obj.has_method("reagir_impacto"):
			npc_obj.reagir_impacto(ponto, -normal)
			reacao = "npc"
	return {"superficie": superficie, "nome": SurfaceDetection.nome(superficie), "intensidade": forca, "reacao": reacao}


## Detrito físico (corpo rígido real) com impulso na direção da normal.
func _criar_detrito_fisico(ponto: Vector3, normal: Vector3, cor: Color) -> void:
	var limite := int(config.max_destritos) if config != null else 6
	if detritos_ativos >= limite:
		return
	var corpo: RigidBody3D = null
	if not _livres.is_empty():
		corpo = _livres.pop_back()
	else:
		corpo = _criar_detrito()
		_detritos.append(corpo)
	corpo.freeze = false
	corpo.visible = true
	corpo.global_position = ponto + normal.normalized() * 0.12
	var material := ((corpo.get_node("Malha") as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	if material != null:
		material.albedo_color = cor
	corpo.linear_velocity = Vector3.ZERO
	corpo.angular_velocity = Vector3.ZERO
	var impulso := (normal.normalized() + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.3, 0.9), _rng.randf_range(-0.6, 0.6)))
	corpo.apply_central_impulse(impulso.normalized() * _rng.randf_range(0.05, 0.2))
	corpo.angular_velocity = Vector3(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
	corpo.set_meta("tempo_vida", 0.0)
	detritos_ativos += 1


func _criar_detrito() -> RigidBody3D:
	var corpo := RigidBody3D.new()
	corpo.name = "Detrito"
	corpo.mass = 0.05
	corpo.collision_layer = RoomBuilder.CAMADA_OBJETOS
	corpo.collision_mask = RoomBuilder.CAMADA_MUNDO
	corpo.linear_damp = 0.2
	corpo.angular_damp = 1.5
	var malha := MeshInstance3D.new()
	malha.name = "Malha"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.035, 0.07)
	var material := StandardMaterial3D.new()
	material.roughness = 0.8
	mesh.material = material
	malha.mesh = mesh
	corpo.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = mesh.size
	col.shape = forma
	corpo.add_child(col)
	corpo.freeze = true
	corpo.visible = false
	add_child(corpo)
	return corpo


func _process(delta: float) -> void:
	for corpo in _detritos:
		if corpo.freeze or not corpo.visible:
			continue
		corpo.set_meta("tempo_vida", float(corpo.get_meta("tempo_vida", 0.0)) + delta)
		if float(corpo.get_meta("tempo_vida")) > 3.0:
			corpo.freeze = true
			corpo.visible = false
			_livres.append(corpo)
			detritos_ativos = maxi(detritos_ativos - 1, 0)


func limpar_detritos() -> void:
	for corpo in _detritos:
		if is_instance_valid(corpo):
			if not corpo.freeze:
				detritos_ativos = maxi(detritos_ativos - 1, 0)
			corpo.freeze = true
			corpo.visible = false
			if not _livres.has(corpo):
				_livres.append(corpo)
