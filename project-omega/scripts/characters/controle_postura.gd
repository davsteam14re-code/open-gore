class_name ControlePostura
extends RefCounted
## Controle de postura do ragdoll (active ragdoll): forças de controle que
## mantêm a pose-alvo enquanto ativo, com ganho ajustável.
##
## Cada articulação é servida independentemente: o erro é medido na pose local
## (filho relativo ao pai) e a velocidade angular relativa é conduzida ao alvo -
## assim os ossos da cadeia não brigam entre si. O quadril recebe também uma
## mola de posição que sustenta o corpo na altura-alvo.

var ativo := false
## Ganho de mistura por quadro (1/s): quanto maior, mais rápido o osso segue o alvo.
var ganho := 20.0
## Rigidez angular (1/s): converte o erro de ângulo em velocidade desejada.
var rigidez_angular := 12.0
## Velocidade angular relativa máxima imposta pelo controle (rad/s).
var velocidade_maxima := 6.0
## Mola de posição do quadril: rigidez (1/s), amortecimento (adimensional).
var ganho_posicao := 25.0
var amortecimento_posicao := 2.0
## Liga a mola de posição do quadril (útil para levantar; desligada por padrão).
var mola_posicao := false
## Pose-alvo: osso -> Transform3D em espaço de mundo.
var alvo := {}


func definir_alvo(pose: Dictionary) -> void:
	alvo = pose


func atualizar(ragdoll: RagdollFisico, delta: float, pose := {}) -> void:
	if not ativo or ragdoll == null:
		return
	var alvo_usado: Dictionary = pose if not pose.is_empty() else alvo
	var fator := clampf(ganho * delta, 0.0, 1.0)
	for osso in alvo_usado:
		var pb := ragdoll.obter_corpo(osso)
		if pb == null:
			continue
		var alvo_t: Transform3D = alvo_usado[osso]
		var q_alvo := alvo_t.basis.get_rotation_quaternion()
		var q_atual := pb.global_transform.basis.get_rotation_quaternion()
		var pai := ragdoll.corpo_pai(osso)
		var q_pai := Quaternion.IDENTITY
		var w_pai := Vector3.ZERO
		if pai != null:
			q_pai = pai.global_transform.basis.get_rotation_quaternion()
			w_pai = pai.angular_velocity
			var q_alvo_pai := (alvo_usado[pai.bone_name] as Transform3D).basis.get_rotation_quaternion() if alvo_usado.has(pai.bone_name) else q_pai
			# Erro na pose local (filho relativo ao pai).
			q_alvo = q_alvo_pai.inverse() * q_alvo
			q_atual = q_pai.inverse() * q_atual
		var q_erro := q_alvo * q_atual.inverse()
		var eixo := q_erro.get_axis()
		var angulo := q_erro.get_angle()
		if angulo > PI:
			angulo = TAU - angulo
			eixo = -eixo
		var eixo_mundo := (q_pai * eixo).normalized()
		var w_rel := pb.angular_velocity - w_pai
		var w_alvo := eixo_mundo * minf(angulo * rigidez_angular, velocidade_maxima)
		var w_novo := w_pai + w_rel.lerp(w_alvo, fator)
		pb.angular_velocity = w_novo
		if osso == "hips" and mola_posicao:
			var erro_pos := alvo_t.origin - pb.global_position
			var velocidade_pos := erro_pos * ganho_posicao - pb.linear_velocity * amortecimento_posicao
			velocidade_pos = velocidade_pos.limit_length(5.0)
			pb.linear_velocity = pb.linear_velocity.lerp(velocidade_pos, clampf(ganho_posicao * delta, 0.0, 0.6))


## Desvio médio (graus) entre a pose atual e a alvo - métrica de teste/telemetria.
func desvio_medio(ragdoll: RagdollFisico) -> float:
	var soma := 0.0
	var conta := 0
	for osso in alvo:
		var pb := ragdoll.obter_corpo(osso)
		if pb == null:
			continue
		var q_alvo := (alvo[osso] as Transform3D).basis.get_rotation_quaternion()
		var q_atual := pb.global_transform.basis.get_rotation_quaternion()
		var q_erro := q_alvo * q_atual.inverse()
		var angulo := q_erro.get_angle()
		if angulo > PI:
			angulo = TAU - angulo
		soma += rad_to_deg(angulo)
		conta += 1
	return soma / maxf(conta, 1)
