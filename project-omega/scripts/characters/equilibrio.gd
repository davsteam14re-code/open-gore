class_name Equilibrio
extends RefCounted
## Equilíbrio aproximado do ragdoll: calcula o centro de massa e o apoio (pés),
## empurra o corpo de volta sobre o apoio e ajusta a posição dos pés (passo)
## quando o centro de massa sai da base de suporte.

var ativo := false
## Rigidez horizontal do empurrão corretivo (1/s²).
var rigidez := 25.0
## Amortecimento da velocidade do centro de massa (1/s).
var amortecimento := 8.0
## Erro tolerado antes de ajustar o apoio (m).
var tolerancia := 0.04
## Deslocamento máximo do pé ao ajustar o apoio (m).
var passo_maximo := 0.12


func centro_apoio(ragdoll: RagdollFisico) -> Vector3:
	var soma := Vector3.ZERO
	var conta := 0
	for osso in ["foot_l", "foot_r"]:
		var pb := ragdoll.obter_corpo(osso)
		if pb != null:
			soma += pb.global_position
			conta += 1
	if conta == 0:
		var quadril := ragdoll.obter_corpo("hips")
		return quadril.global_position if quadril != null else Vector3.ZERO
	return soma / float(conta)


## Erro horizontal entre o centro de massa e o centro de apoio.
func erro(ragdoll: RagdollFisico) -> Vector3:
	var com := ragdoll.centro_massa()
	var apoio := centro_apoio(ragdoll)
	return Vector3(com.x - apoio.x, 0.0, com.z - apoio.z)


## Base de suporte aproximada no plano do chão (extremos dos dois pés).
func poligono_apoio(ragdoll: RagdollFisico) -> Rect2:
	var minimo := Vector2(INF, INF)
	var maximo := Vector2(-INF, -INF)
	for osso in ["foot_l", "foot_r"]:
		var pb := ragdoll.obter_corpo(osso)
		if pb == null:
			continue
		var xf := pb.global_transform
		for ponto in [xf * Vector3(-0.05, 0, -0.2), xf * Vector3(0.05, 0, -0.2),
				xf * Vector3(-0.05, 0, 0.04), xf * Vector3(0.05, 0, 0.04)]:
			minimo.x = minf(minimo.x, ponto.x)
			minimo.y = minf(minimo.y, ponto.z)
			maximo.x = maxf(maximo.x, ponto.x)
			maximo.y = maxf(maximo.y, ponto.z)
	if minimo.x > maximo.x:
		return Rect2()
	return Rect2(minimo, maximo - minimo)


## O centro de massa projetado está dentro da base de suporte?
func dentro_do_apoio(ragdoll: RagdollFisico, margem := 0.0) -> bool:
	var area := poligono_apoio(ragdoll)
	if area.size == Vector2.ZERO:
		return false
	var com := ragdoll.centro_massa()
	var ponto := Vector2(com.x, com.z)
	return ponto.x >= area.position.x - margem and ponto.x <= area.position.x + area.size.x + margem \
		and ponto.y >= area.position.y - margem and ponto.y <= area.position.y + area.size.y + margem


## Aplica o impulso corretivo no quadril (mantém o corpo sobre os pés).
func aplicar(ragdoll: RagdollFisico, delta: float) -> void:
	if not ativo or ragdoll == null:
		return
	var quadril := ragdoll.obter_corpo("hips")
	if quadril == null:
		return
	var erro_h := erro(ragdoll)
	var velocidade := ragdoll.velocidade_centro_massa()
	var aceleracao := -erro_h * rigidez - Vector3(velocidade.x, 0, velocidade.z) * amortecimento
	var impulso := aceleracao * ragdoll.massa_total() * delta
	quadril.apply_central_impulse(impulso * 0.6)
	var peito := ragdoll.obter_corpo("chest")
	if peito != null:
		peito.apply_central_impulse(impulso * 0.4)


## Ajuste de apoio: desloca os alvos dos pés na direção do centro de massa.
func ajustar_alvo(pose: Dictionary, ragdoll: RagdollFisico) -> void:
	if not ativo or ragdoll == null:
		return
	var erro_h := erro(ragdoll)
	if erro_h.length() < tolerancia:
		return
	var ajuste := erro_h.limit_length(passo_maximo)
	for osso in ["foot_l", "foot_r"]:
		if pose.has(osso):
			var t: Transform3D = pose[osso]
			t.origin += ajuste
			pose[osso] = t
