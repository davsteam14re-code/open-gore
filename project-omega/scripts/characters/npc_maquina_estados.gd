class_name NpcMaquinaEstados
extends RefCounted
## Máquina de estados do NPC. Cada estado pode ter uma duração máxima - quando
## ela estoura, o sinal `tempo_esgotado` é emitido e o dono decide o próximo
## estado. Assim nenhum estado pode ficar preso para sempre.

signal estado_mudou(de: String, para: String)
signal tempo_esgotado(estado: String)

var estado_atual := ""
var tempo_no_estado := 0.0

var _estados := {}


## Registra um estado. duracao_maxima 0 = sem limite próprio.
func registrar(nome: String, duracao_maxima := 0.0, ao_entrar := Callable(), ao_atualizar := Callable(), ao_sair := Callable()) -> void:
	_estados[nome] = {
		"duracao": duracao_maxima,
		"entrar": ao_entrar,
		"atualizar": ao_atualizar,
		"sair": ao_sair,
	}


func nomes() -> Array:
	return _estados.keys()


func tem(nome: String) -> bool:
	return _estados.has(nome)


func mudar_para(nome: String) -> bool:
	if not _estados.has(nome):
		return false
	if estado_atual == nome:
		return true
	var anterior := estado_atual
	if anterior != "":
		var sair: Callable = _estados[anterior]["sair"]
		if sair.is_valid():
			sair.call()
	estado_atual = nome
	tempo_no_estado = 0.0
	var entrar: Callable = _estados[nome]["entrar"]
	if entrar.is_valid():
		entrar.call()
	estado_mudou.emit(anterior, nome)
	return true


func atualizar(delta: float) -> void:
	if estado_atual == "":
		return
	tempo_no_estado += delta
	var def: Dictionary = _estados[estado_atual]
	var ao_atualizar: Callable = def["atualizar"]
	if ao_atualizar.is_valid():
		ao_atualizar.call(delta)
	var limite := float(def["duracao"])
	if limite > 0.0 and tempo_no_estado >= limite:
		# Evita reemissão a cada frame até o dono mudar de estado.
		tempo_no_estado = -1000.0
		tempo_esgotado.emit(estado_atual)


func reiniciar() -> void:
	estado_atual = ""
	tempo_no_estado = 0.0
