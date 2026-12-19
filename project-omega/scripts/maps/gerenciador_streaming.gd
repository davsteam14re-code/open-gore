class_name GerenciadorStreaming
extends Node
## Gerencia as regiões de streaming: consulta a posição do alvo (jogador) e
## manda cada região carregar/descarregar por proximidade, com estatísticas.

var regioes: Array[RegiaoStreaming] = []
var alvo: Node3D = null
## Intervalo entre atualizações (s) - não precisa ser todo frame.
var intervalo := 0.5

var atualizacoes := 0
var total_carregamentos := 0
var total_descargas := 0

var _tempo := 0.0


func configurar(alvo_ref: Node3D) -> void:
	alvo = alvo_ref


func registrar(regiao: RegiaoStreaming) -> void:
	regioes.append(regiao)


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo < intervalo:
		return
	_tempo = 0.0
	if alvo != null:
		atualizar(alvo.global_position)


## Atualiza todas as regiões para uma posição (determinístico para testes).
func atualizar(posicao: Vector3) -> void:
	atualizacoes += 1
	for regiao in regioes:
		if is_instance_valid(regiao):
			regiao.atualizar(posicao)
	total_carregamentos = 0
	total_descargas = 0
	for regiao in regioes:
		if is_instance_valid(regiao):
			total_carregamentos += regiao.cargas
			total_descargas += regiao.descargas


func carregadas() -> int:
	var total := 0
	for regiao in regioes:
		if is_instance_valid(regiao) and regiao.carregada:
			total += 1
	return total


func descarregadas() -> int:
	return regioes.size() - carregadas()


func regiao_por_nome(nome: String) -> RegiaoStreaming:
	for regiao in regioes:
		if is_instance_valid(regiao) and regiao.nome == nome:
			return regiao
	return null


## Descarrega tudo (limpeza de memória).
func limpar_tudo() -> void:
	for regiao in regioes:
		if is_instance_valid(regiao):
			regiao.descarregar()
