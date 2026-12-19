class_name NpcPercepcao
extends RefCounted
## Percepção do NPC: detecta o jogador (distância + cone de visão + linha de
## visão), outros NPCs, objetos físicos, portas e obstáculos à frente.

var npc: Node3D
## Alcance da visão (m) e metade do ângulo do cone (graus).
var alcance_visao := 18.0
var angulo_visao := 65.0
## Camada dos obstáculos que bloqueiam a visão (paredes).
var mascara_visao := RoomBuilder.CAMADA_MUNDO

var jogador: Node3D = null
var ve_jogador := false
var distancia_jogador := INF
var npcs_proximos: Array = []
var objetos_proximos: Array = []
var portas_proximas: Array = []
var obstaculo: Object = null
var distancia_obstaculo := INF


func configurar(npc_ref: Node3D) -> void:
	npc = npc_ref


func frente() -> Vector3:
	return -npc.global_transform.basis.z


func olho() -> Vector3:
	return npc.global_position + Vector3(0, 1.5, 0)


func atualizar() -> void:
	if npc == null or not npc.is_inside_tree():
		return
	_atualizar_jogador()
	_atualizar_npcs()
	_atualizar_objetos()
	_atualizar_portas()
	_atualizar_obstaculo()


func _espaco() -> PhysicsDirectSpaceState3D:
	return npc.get_world_3d().direct_space_state


func _tem_linha_visao(alvo: Vector3) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(olho(), alvo, mascara_visao)
	return _espaco().intersect_ray(consulta).is_empty()


func _atualizar_jogador() -> void:
	ve_jogador = false
	distancia_jogador = INF
	jogador = npc.get_tree().get_first_node_in_group("player") as Node3D
	if jogador == null:
		return
	distancia_jogador = npc.global_position.distance_to(jogador.global_position)
	if distancia_jogador > alcance_visao:
		return
	var alvo := jogador.global_position + Vector3(0, 1.2, 0)
	var direcao := alvo - olho()
	if direcao.length_squared() < 0.0001:
		ve_jogador = true
		return
	if frente().dot(direcao.normalized()) < cos(deg_to_rad(angulo_visao)):
		return
	ve_jogador = _tem_linha_visao(alvo)


func _atualizar_npcs() -> void:
	npcs_proximos = []
	for outro in npc.get_tree().get_nodes_in_group("npcs"):
		if outro == npc or not (outro is Node3D):
			continue
		var d := npc.global_position.distance_to((outro as Node3D).global_position)
		if d < 10.0:
			npcs_proximos.append(outro)


func _atualizar_objetos() -> void:
	objetos_proximos = []
	var forma := SphereShape3D.new()
	forma.radius = 3.0
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.transform = Transform3D(Basis.IDENTITY, npc.global_position + Vector3(0, 0.8, 0))
	consulta.collision_mask = RoomBuilder.CAMADA_OBJETOS
	for resultado in _espaco().intersect_shape(consulta, 8):
		objetos_proximos.append(resultado.get("collider"))


func _atualizar_portas() -> void:
	portas_proximas = []
	for porta in npc.get_tree().get_nodes_in_group("portas"):
		if porta is Node3D and npc.global_position.distance_to((porta as Node3D).global_position) < 7.0:
			portas_proximas.append(porta)


## Porta mais próxima (ou null).
func porta_mais_proxima() -> Node3D:
	var melhor: Node3D = null
	var menor := INF
	for porta in portas_proximas:
		var d := npc.global_position.distance_to((porta as Node3D).global_position)
		if d < menor:
			menor = d
			melhor = porta
	return melhor


func _atualizar_obstaculo() -> void:
	obstaculo = null
	distancia_obstaculo = INF
	var origem := npc.global_position + Vector3(0, 1.1, 0)
	var destino := origem + frente() * 1.6
	var consulta := PhysicsRayQueryParameters3D.create(origem, destino,
		RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_OBJETOS)
	var acerto := _espaco().intersect_ray(consulta)
	if not acerto.is_empty():
		obstaculo = acerto.get("collider")
		distancia_obstaculo = origem.distance_to(acerto.get("position"))
