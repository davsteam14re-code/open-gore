class_name BloodVisualSystem
extends Node
## Sangue cinematográfico do ULTRA GORE SYSTEM: jatos 3D com gotas naturais e
## variação de tamanho/transparência, manchas no ambiente E aderentes ao
## personagem (presas ao osso atingido), com persistência controlada e limpeza
## automática (feita pelo DecalManager).

var particulas: ParticleManager
var decalques: DecalManager
var config: EffectsConfiguration

var total_acertos := 0


func configurar(particulas_ref: ParticleManager, decalques_ref: DecalManager) -> void:
	particulas = particulas_ref
	decalques = decalques_ref


func aplicar_configuracao(cfg: EffectsConfiguration) -> void:
	config = cfg


## Acerta um alvo: jato de gotas + mancha no ambiente + mancha no personagem.
func acertar(ponto: Vector3, normal: Vector3, corpo: Node = null, intensidade := 1.0) -> void:
	total_acertos += 1
	if particulas != null:
		particulas.emitir(ParticleManager.Tipo.SANGUE, ponto, normal, clampf(intensidade, 0.3, 2.0), Color(0.45, 0.01, 0.02, 0.95))
	if decalques != null:
		var escala := (config.sangue_escala if config != null else 1.0)
		decalques.manchar_ambiente(ponto, normal, (0.45 + intensidade * 0.4) * escala, Color(0.4, 0.01, 0.02, 0.9))
		if corpo is Node3D:
			var anexo := _anexo_mais_proximo(corpo, ponto)
			if anexo != null:
				var local := anexo.to_local(ponto) if anexo.is_inside_tree() else Vector3.ZERO
				decalques.manchar_personagem(anexo, local, 0.3 * escala, Color(0.4, 0.01, 0.02, 0.85))


## Respingo leve (sem mancha no personagem).
func respingar(ponto: Vector3, normal: Vector3, intensidade := 0.5) -> void:
	if particulas != null:
		particulas.emitir(ParticleManager.Tipo.SANGUE, ponto, normal, clampf(intensidade, 0.2, 1.0), Color(0.45, 0.01, 0.02, 0.9))


## Anexo de osso mais próximo do ponto (para a mancha acompanhar a animação).
static func _anexo_mais_proximo(corpo: Node, ponto: Vector3) -> Node3D:
	var melhor: Node3D = null
	var menor := INF
	var pilha: Array[Node] = [corpo]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is BoneAttachment3D:
			var d := (no as Node3D).global_position.distance_to(ponto)
			if d < menor:
				menor = d
				melhor = no as Node3D
		for filho in no.get_children():
			pilha.append(filho)
	return melhor
