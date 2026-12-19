class_name NpcNavegacao
extends RefCounted
## Navegação do NPC sobre NavigationAgent3D: destino, caminho e chegada.
## O agente desenha o caminho no NavigationRegion3D; o corpo anda por ele.

var agente: NavigationAgent3D
var corpo: CharacterBody3D
var velocidade := 2.0
var ativo := false
var destino := Vector3.ZERO
var direcao := Vector3.ZERO


func configurar(agente_ref: NavigationAgent3D, corpo_ref: CharacterBody3D) -> void:
	agente = agente_ref
	corpo = corpo_ref
	agente.path_desired_distance = 0.6
	agente.target_desired_distance = 0.7
	agente.radius = 0.35
	agente.height = 1.7
	agente.avoidance_enabled = false


## Garante que o mapa de navegação fique sincronizado imediatamente após o
## navmesh ser atribuído (iterações assíncronas podem atrasar o primeiro caminho
## em execução headless).
static func preparar_mapa(regiao: NavigationRegion3D) -> void:
	if regiao == null:
		return
	var mapa := regiao.get_navigation_map()
	NavigationServer3D.map_set_use_async_iterations(mapa, false)
	for r in NavigationServer3D.map_get_regions(mapa):
		NavigationServer3D.region_set_use_async_iterations(r, false)
	NavigationServer3D.map_force_update(mapa)


func ir_para(ponto: Vector3) -> void:
	if agente == null:
		return
	destino = ponto
	agente.target_position = ponto
	ativo = true


func parar() -> void:
	ativo = false
	direcao = Vector3.ZERO


func chegou() -> bool:
	if agente == null:
		return true
	return ativo and agente.is_navigation_finished()


func distancia_restante() -> float:
	if agente == null or corpo == null:
		return INF
	return corpo.global_position.distance_to(agente.target_position)


## Caminho atual (pontos) - usado em testes para checar se cruza paredes.
func caminho() -> PackedVector3Array:
	if agente == null:
		return PackedVector3Array()
	return agente.get_current_navigation_path()


## Direção horizontal para o próximo ponto do caminho.
func atualizar_direcao() -> Vector3:
	if agente == null or corpo == null or not ativo:
		direcao = Vector3.ZERO
		return direcao
	if agente.is_navigation_finished():
		direcao = Vector3.ZERO
		return direcao
	var proximo := agente.get_next_path_position()
	direcao = proximo - corpo.global_position
	direcao.y = 0.0
	if direcao.length() < 0.001:
		direcao = Vector3.ZERO
	else:
		direcao = direcao.normalized()
	return direcao


## Aplica a velocidade no corpo (o chamador roda move_and_slide).
func aplicar_velocidade(corpo_ref: CharacterBody3D) -> void:
	corpo_ref.velocity.x = direcao.x * velocidade
	corpo_ref.velocity.z = direcao.z * velocidade
