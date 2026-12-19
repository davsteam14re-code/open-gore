class_name RegiaoStreaming
extends Node3D
## Região de streaming do GRAND VALLEY: um pedaço do mundo com conteúdo
## construído sob demanda. Carrega quando o jogador se aproxima, recebe LOD
## (detalhes escondidos quando longe) e é descarregada (nós liberados) quando
## ele se afasta - com histerese para não carregar/descarregar sem parar.

signal regiao_carregada(nome: String)
signal regiao_descarregada(nome: String)

## Raio em que a região começa a carregar (m).
var raio_carregar := 45.0
## Raio em que a região é descarregada (m) - maior que o de carga (histerese).
var raio_descartar := 60.0
## Distância abaixo da qual os detalhes ficam visíveis (m).
var raio_lod := 25.0

var nome := ""
var carregada := false
## 0 = detalhada, 1 = simplificada, 2 = descarregada.
var nivel_lod := 2
var construtor: Callable

var cargas := 0
var descargas := 0


func configurar(nome_ref: String, construtor_ref: Callable) -> void:
	nome = nome_ref
	name = "Regiao_" + nome_ref
	construtor = construtor_ref


func distancia_de(posicao: Vector3) -> float:
	return global_position.distance_to(posicao)


## Atualiza carga/descarga/LOD para a posição do jogador. Retorna true se mudou.
func atualizar(posicao: Vector3) -> bool:
	var distancia := distancia_de(posicao)
	var antes := nivel_lod
	if carregada:
		if distancia > raio_descartar:
			descarregar()
		else:
			nivel_lod = 0 if distancia < raio_lod else 1
			_aplicar_lod()
	elif distancia < raio_carregar:
		carregar()
		nivel_lod = 0 if distancia < raio_lod else 1
		_aplicar_lod()
	return antes != nivel_lod


func carregar() -> void:
	if carregada or not construtor.is_valid():
		return
	carregada = true
	cargas += 1
	construtor.call(self)
	regiao_carregada.emit(nome)


## Libera todo o conteúdo da região (limpeza de memória).
func descarregar() -> void:
	if not carregada:
		return
	carregada = false
	descargas += 1
	nivel_lod = 2
	for filho in get_children():
		filho.queue_free()
	regiao_descarregada.emit(nome)


func _aplicar_lod() -> void:
	for filho in get_children():
		if filho is Node3D and filho.has_meta("detalhe"):
			(filho as Node3D).visible = nivel_lod == 0


## Nós vivos nesta região (consulta de memória em testes).
func contar_nos() -> int:
	var total := 0
	for filho in get_children():
		if is_instance_valid(filho):
			total += 1
			if filho is Node:
				total += (filho as Node).get_child_count()
	return total
