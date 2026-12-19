class_name RagdollManager
extends RefCounted
## Limita e centraliza as simulações de ragdoll: no máximo MAX_SIMULTANEOS ao
# mesmo tempo, com impulso no osso mais próximo do impacto e liberação na
## recuperação (transições suaves ficam a cargo da FisicaHumanoide).

const MAX_SIMULTANEOS := 3

static var _ativos := 0


static func pode_derrubar() -> bool:
	return _ativos < MAX_SIMULTANEOS


## Inicia o ragdoll e aplica o impulso. Retorna true se ativou.
static func derrubar(fisica: FisicaHumanoide, ponto: Vector3, direcao: Vector3, forca: float) -> bool:
	if fisica == null or not pode_derrubar():
		return false
	if not fisica.iniciar_ragdoll(false):
		return false
	_ativos += 1
	var melhor: PhysicalBone3D = null
	var menor := INF
	for osso in fisica.ragdoll.ossos():
		var pb: PhysicalBone3D = fisica.ragdoll.obter_corpo(osso)
		var d := pb.global_position.distance_to(ponto)
		if d < menor:
			menor = d
			melhor = pb
	if melhor != null:
		melhor.apply_central_impulse(direcao.normalized() * forca)
	return true


static func liberar() -> void:
	_ativos = maxi(_ativos - 1, 0)


static func reiniciar() -> void:
	_ativos = 0


static func ativos() -> int:
	return _ativos
