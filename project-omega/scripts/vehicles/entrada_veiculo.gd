class_name EntradaVeiculo
extends Node
## Sistema universal de entrar/sair de veículos (ETAPA 6): assento do motorista,
## câmera interna/externa alternável e saída em posição segura.
## Usado pelo carro, avião e helicóptero.

signal entrou(ocupante: Node)
signal saiu(ocupante: Node)

var veiculo: Node3D = null
var assento: Node3D = null
var camera_interna: Camera3D = null
var camera_externa: Camera3D = null
var ocupante: Node3D = null
## 0 = interna, 1 = externa.
var camera_atual := 0


func configurar(veiculo_ref: Node3D, assento_ref: Node3D, interna: Camera3D, externa: Camera3D) -> void:
	veiculo = veiculo_ref
	assento = assento_ref
	camera_interna = interna
	camera_externa = externa
	if camera_interna != null:
		camera_interna.current = false
	if camera_externa != null:
		camera_externa.current = false


func ocupado() -> bool:
	return ocupante != null


## Entra (se livre) ou sai (se o jogador for o ocupante). Retorna true se mudou.
func alternar(jogador: Node3D) -> bool:
	if ocupante == null:
		return entrar(jogador)
	if jogador == null or ocupante == jogador:
		sair()
		return true
	return false


func entrar(jogador: Node3D) -> bool:
	if ocupante != null or jogador == null:
		return false
	if not jogador.has_method("entrar_no_veiculo"):
		return false
	ocupante = jogador
	jogador.entrar_no_veiculo(veiculo)
	_definir_camera(0)
	entrou.emit(jogador)
	return true


func sair() -> Vector3:
	if ocupante == null:
		return Vector3.ZERO
	var quem := ocupante
	ocupante = null
	if camera_interna != null:
		camera_interna.current = false
	if camera_externa != null:
		camera_externa.current = false
	var destino := posicao_saida_segura()
	if quem.has_method("sair_do_veiculo"):
		quem.sair_do_veiculo(destino)
	saiu.emit(quem)
	return destino


func alternar_camera() -> int:
	_definir_camera(1 - camera_atual)
	return camera_atual


func _definir_camera(indice: int) -> void:
	camera_atual = clampi(indice, 0, 1)
	if camera_interna != null:
		camera_interna.current = camera_atual == 0
	if camera_externa != null:
		camera_externa.current = camera_atual == 1
	if ocupante != null and ocupante.has_method("definir_corpo_visivel"):
		ocupante.definir_corpo_visivel(camera_atual == 1)


## Posição livre ao lado do veículo (testa os quatro lados).
func posicao_saida_segura() -> Vector3:
	if veiculo == null:
		return Vector3.ZERO
	for desloc in [Vector3(-2.0, 0, 0), Vector3(2.0, 0, 0), Vector3(0, 0, 2.5), Vector3(0, 0, -2.5)]:
		var ponto: Vector3 = veiculo.global_position + veiculo.global_transform.basis * (desloc as Vector3)
		ponto.y = veiculo.global_position.y + 0.1
		if _posicao_livre(ponto):
			return ponto
	return veiculo.global_position + Vector3(0, 1.5, 0)


func _posicao_livre(ponto: Vector3) -> bool:
	if veiculo == null or not veiculo.is_inside_tree():
		return false
	var espaco := veiculo.get_world_3d().direct_space_state
	var forma := CapsuleShape3D.new()
	forma.radius = 0.3
	forma.height = 1.6
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.transform = Transform3D(Basis.IDENTITY, ponto + Vector3(0, 0.85, 0))
	consulta.collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_OBJETOS
	return espaco.intersect_shape(consulta, 1).is_empty()
