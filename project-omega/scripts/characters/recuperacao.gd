class_name Recuperacao
extends RefCounted
## Recuperação do ragdoll: detecta a queda, comanda a tentativa de levantar
## (interpolando a pose caída para a pose em pé) e informa quando o corpo já
## está ereto e estável para voltar à animação.

enum Estado { EM_PE, CAIDO, LEVANTANDO }

var estado: Estado = Estado.EM_PE
var tempo_caido := 0.0
var tempo_levantando := 0.0
var tentativas := 0

var _pose_caida := {}
var _pose_em_pe := {}


func reiniciar() -> void:
	estado = Estado.EM_PE
	tempo_caido = 0.0
	tempo_levantando = 0.0
	_pose_caida.clear()
	_pose_em_pe.clear()


## Atualiza a detecção de queda enquanto o ragdoll está ativo.
func avaliar(ragdoll: RagdollFisico, delta: float) -> void:
	if estado == Estado.LEVANTANDO or ragdoll == null:
		return
	if ragdoll.simulando() and ragdoll.tombado():
		if estado == Estado.EM_PE:
			estado = Estado.CAIDO
			tempo_caido = 0.0
		tempo_caido += delta
	elif estado == Estado.CAIDO:
		tempo_caido = maxf(0.0, tempo_caido - delta * 2.0)
		if tempo_caido <= 0.0:
			estado = Estado.EM_PE


## Inicia a tentativa de levantar a partir da pose atual.
func iniciar_levantamento(ragdoll: RagdollFisico) -> bool:
	if estado == Estado.LEVANTANDO or ragdoll == null:
		return false
	_pose_caida = ragdoll.capturar_pose()
	var quadril := ragdoll.obter_corpo("hips")
	var deslocamento := Vector3.ZERO
	if quadril != null:
		var alvo_quadril: Vector3 = ragdoll.pose_em_pe()["hips"].origin
		deslocamento = Vector3(quadril.global_position.x - alvo_quadril.x, 0.0, quadril.global_position.z - alvo_quadril.z)
	_pose_em_pe = ragdoll.pose_em_pe(deslocamento)
	tempo_levantando = 0.0
	tentativas += 1
	estado = Estado.LEVANTANDO
	return true


## Pose-alvo da tentativa de levantar no instante atual (interpolação gradual).
func alvo_atual(_ragdoll: RagdollFisico, delta: float) -> Dictionary:
	tempo_levantando += delta
	var k := smoothstep(0.35, 1.6, tempo_levantando)
	var pose := {}
	for osso in _pose_em_pe:
		var caida: Transform3D = _pose_caida.get(osso, _pose_em_pe[osso])
		pose[osso] = _interpolar(caida, _pose_em_pe[osso], k)
	return pose


## Interpola origem por lerp e rotação por slerp (evita bases degeneradas).
static func _interpolar(de: Transform3D, para: Transform3D, k: float) -> Transform3D:
	var q := de.basis.get_rotation_quaternion().slerp(para.basis.get_rotation_quaternion(), k)
	return Transform3D(Basis(q), de.origin.lerp(para.origin, k))


## Já está ereto e estável o bastante para devolver o controle à animação?
func concluido(ragdoll: RagdollFisico) -> bool:
	if estado != Estado.LEVANTANDO or tempo_levantando < 0.9:
		return false
	var quadril := ragdoll.obter_corpo("hips")
	var peito := ragdoll.obter_corpo("chest")
	if quadril == null or peito == null:
		return false
	var ereto := peito.global_transform.basis.y.normalized().dot(Vector3.UP)
	return ereto > 0.8 and quadril.global_position.y > 0.82 and quadril.linear_velocity.length() < 2.5
