class_name NpcRotina
extends RefCounted
## Rotina configurável do NPC: sequência de passos que se repete. Tipos:
##   {"tipo": "caminhar", "destino": Vector3}
##   {"tipo": "permanecer", "area": Vector3, "tempo": 3.0}
##   {"tipo": "entrar_predio", "porta": Porta, "destino": Vector3}
##   {"tipo": "usar_mobilia", "movel": Node3D, "tempo": 4.0}

var passos: Array = []
var indice := 0
var voltas := 0


func definir(novos_passos: Array) -> void:
	passos = novos_passos.duplicate()
	indice = 0
	voltas = 0


func vazia() -> bool:
	return passos.is_empty()


func passo_atual() -> Dictionary:
	if passos.is_empty():
		return {}
	return passos[indice % passos.size()]


func avancar() -> void:
	if passos.is_empty():
		return
	indice += 1
	if indice >= passos.size():
		indice = 0
		voltas += 1


func reiniciar() -> void:
	indice = 0
	voltas = 0


## Rotina padrão de demonstração: caminhar entre pontos e descansar.
static func padrao(pontos: Array) -> NpcRotina:
	var rotina := NpcRotina.new()
	var passos: Array = []
	for i in pontos.size():
		passos.append({"tipo": "caminhar", "destino": pontos[i]})
		passos.append({"tipo": "permanecer", "area": pontos[i], "tempo": 1.5})
	rotina.definir(passos)
	return rotina
