class_name InteracaoUniversal
extends Node
## Componente reutilizável de interação (ETAPA 5): qualquer objeto com este
## filho ganha ações universais com verificação de distância, visibilidade,
## estado, bloqueios, som e feedback visual.
##
## Ações: abrir, fechar, pegar, soltar, empurrar, arrastar, ativar, desativar,
## sentar, levantar, examinar, usar. O dono conecta `interagiu` para executar o
## comportamento (animar a porta, prender o objeto na mão...).

signal interagiu(acao: int, dono: Node, interator: Node)

enum Acao { ABRIR, FECHAR, PEGAR, SOLTAR, EMPURRAR, ARRASTAR, ATIVAR, DESATIVAR, SENTAR, LEVANTAR, EXAMINAR, USAR }

const NOMES_ACAO := {
	Acao.ABRIR: "abrir", Acao.FECHAR: "fechar", Acao.PEGAR: "pegar", Acao.SOLTAR: "soltar",
	Acao.EMPURRAR: "empurrar", Acao.ARRASTAR: "arrastar", Acao.ATIVAR: "ativar",
	Acao.DESATIVAR: "desativar", Acao.SENTAR: "sentar", Acao.LEVANTAR: "levantar",
	Acao.EXAMINAR: "examinar", Acao.USAR: "usar",
}

var dono: Node3D = null
var identificador := ""
var nome := "Objeto"
## Alcance máximo de interação (m).
var alcance := 3.0
## Ações disponíveis (valores de Acao).
var acoes: Array = []
## Motivos que bloqueiam a interação (ex.: "trancada", "ocupada").
var bloqueios: Array = []
## Estado lógico do objeto ("fechado", "aberto", "carregado", "solto"...).
var estado := ""
## Liga/desliga (para ativar/desativar).
var ligado := true
## Sons por ação (Acao -> id do AudioManager); vazio usa o som padrão.
var sons := {}
var som_padrao := "impacto"

var _rotulo: Label3D = null
var _tempo_rotulo := 0.0


func configurar(dono_ref: Node3D, id: String, nome_obj: String, acoes_disponiveis: Array, estado_inicial := "") -> void:
	dono = dono_ref
	identificador = id
	nome = nome_obj
	acoes = acoes_disponiveis.duplicate()
	estado = estado_inicial


func _ready() -> void:
	# Feedback flutuante acima do objeto.
	_rotulo = Label3D.new()
	_rotulo.name = "Feedback"
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.font_size = 40
	_rotulo.pixel_size = 0.005
	_rotulo.modulate = Color(1, 0.95, 0.75)
	_rotulo.visible = false
	_rotulo.position = Vector3(0, 2.1, 0)
	add_child(_rotulo)


func _process(delta: float) -> void:
	if _tempo_rotulo > 0.0:
		_tempo_rotulo -= delta
		if _tempo_rotulo <= 0.0 and _rotulo != null:
			_rotulo.visible = false


func adicionar_bloqueio(motivo: String) -> void:
	if not bloqueios.has(motivo):
		bloqueios.append(motivo)


func remover_bloqueio(motivo: String) -> void:
	bloqueios.erase(motivo)


func bloqueado() -> bool:
	return not bloqueios.is_empty()


## Próxima ação possível segundo o estado atual (-1 se nenhuma).
func proxima_acao() -> int:
	for regra in [
		[Acao.ABRIR, Acao.FECHAR, estado == "aberto"],
		[Acao.PEGAR, Acao.SOLTAR, estado == "carregado"],
		[Acao.ATIVAR, Acao.DESATIVAR, not ligado],
		[Acao.ATIVAR, Acao.DESATIVAR, ligado],
		[Acao.SENTAR, Acao.LEVANTAR, estado == "sentado"],
	]:
		var aberta: int = regra[0]
		var fechada: int = regra[1]
		var invertido: bool = regra[2]
		if acoes.has(aberta) and acoes.has(fechada):
			return fechada if invertido else aberta
	if acoes.has(Acao.USAR):
		return Acao.USAR
	if acoes.has(Acao.EMPURRAR):
		return Acao.EMPURRAR
	if acoes.has(Acao.EXAMINAR):
		return Acao.EXAMINAR
	if not acoes.is_empty():
		return int(acoes[0])
	return -1


## Pode interagir agora? Retorna {ok, acao, motivo, distancia}.
func disponivel(interator: Node3D) -> Dictionary:
	var resultado := {"ok": false, "acao": -1, "motivo": "", "distancia": INF}
	if dono == null or not is_instance_valid(dono):
		resultado["motivo"] = "inexistente"
		return resultado
	if not dono.is_visible_in_tree():
		resultado["motivo"] = "invisivel"
		return resultado
	if interator != null:
		var distancia := dono.global_position.distance_to(interator.global_position)
		resultado["distancia"] = distancia
		if distancia > alcance:
			resultado["motivo"] = "distancia"
			return resultado
	if not bloqueios.is_empty():
		resultado["motivo"] = String(bloqueios[0])
		return resultado
	var acao := proxima_acao()
	if acao < 0:
		resultado["motivo"] = "sem_acao"
		return resultado
	resultado["ok"] = true
	resultado["acao"] = acao
	return resultado


## Executa a interação (a ação padrão se acao < 0). Retorna true se ocorreu.
func executar(interator: Node3D, acao := -1) -> bool:
	var disp := disponivel(interator)
	if acao < 0:
		acao = int(disp["acao"])
	if not disp["ok"] or acao < 0:
		_mostrar_feedback("bloqueado: " + String(disp["motivo"]))
		return false
	if not acoes.has(acao):
		return false
	match acao:
		Acao.ABRIR:
			estado = "aberto"
		Acao.FECHAR:
			estado = "fechado"
		Acao.PEGAR:
			estado = "carregado"
		Acao.SOLTAR:
			estado = "solto"
		Acao.ATIVAR:
			ligado = true
			estado = "ativo"
		Acao.DESATIVAR:
			ligado = false
			estado = "inativo"
		Acao.SENTAR:
			estado = "sentado"
		Acao.LEVANTAR:
			estado = "em_pe"
		Acao.EMPURRAR:
			estado = "empurrado"
		Acao.ARRASTAR:
			estado = "arrastado"
		Acao.EXAMINAR:
			examinar()
		Acao.USAR:
			estado = "usado"
	_tocar_som(acao)
	_mostrar_feedback(NOMES_ACAO.get(acao, "?"))
	interagiu.emit(acao, dono, interator)
	return true


## Texto de exame (nome + estado).
func examinar() -> String:
	var texto := "%s (%s)" % [nome, estado if estado != "" else "sem estado"]
	_mostrar_feedback(texto)
	return texto


func _tocar_som(acao: int) -> void:
	var som := String(sons.get(acao, som_padrao))
	if som != "":
		AudioManager.tocar(som, -8.0)


func _mostrar_feedback(texto: String) -> void:
	if _rotulo != null:
		_rotulo.text = texto
		_rotulo.visible = true
		_tempo_rotulo = 1.0


## Texto do feedback atual (usado em testes).
func feedback() -> String:
	return _rotulo.text if _rotulo != null else ""
