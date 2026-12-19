class_name FisicaHumanoide
extends Node
## Orquestrador da física do Humanoide (ETAPA 3 - OMEGA PHYSICS):
## ragdoll físico, controle de postura (active ragdoll), equilíbrio, recuperação
## e transições graduais animação <-> física (influência 0..1).

signal ragdoll_iniciado
signal caiu
signal levantou
signal ragdoll_encerrado

enum Estado { ANIMACAO, RAGDOLL, LEVANTANDO }

## Tempo máximo da tentativa física de levantar antes de voltar à animação (s).
const TEMPO_MAXIMO_LEVANTAR := 3.0

var humanoide: Humanoide = null
var ragdoll: RagdollFisico = null
var postura: ControlePostura = null
var equilibrio: Equilibrio = null
var recuperacao: Recuperacao = null

var estado: Estado = Estado.ANIMACAO
## Influência atual e alvo (0 = animação, 1 = física pura).
var influencia := 0.0
var influencia_alvo := 0.0
## Velocidade da transição de influência (por segundo).
var velocidade_transicao := 4.0
var ganho_postura := 20.0
var ganho_postura_levantar := 50.0
## Levanta sozinho depois de cair?
var recuperacao_automatica := false
## Tempo em ragdoll nesta sessão (s).
var tempo_ragdoll := 0.0
## Reposiciona o Humanoide sob o ragdoll ao terminar a recuperação.
var reposicionar_ao_levantar := true
## Levantou fisicamente (pose ereta) ou voltou pela animação?
var levantou_fisicamente := false

var _retornando := false
var _animacao_final := "idle"


func configurar(humanoide_ref: Humanoide) -> void:
	humanoide = humanoide_ref
	ragdoll = RagdollFisico.new()
	ragdoll.configurar(humanoide)
	ragdoll.construir()
	postura = ControlePostura.new()
	equilibrio = Equilibrio.new()
	recuperacao = Recuperacao.new()


func _physics_process(delta: float) -> void:
	if estado == Estado.ANIMACAO:
		return
	tempo_ragdoll += delta
	ragdoll.corrigir_atravessamento()
	_atualizar_influencia(delta)
	match estado:
		Estado.RAGDOLL:
			recuperacao.avaliar(ragdoll, delta)
			if recuperacao.estado == Recuperacao.Estado.CAIDO:
				caiu.emit()
				if recuperacao_automatica and recuperacao.tempo_caido > 0.5:
					iniciar_levantamento()
		Estado.LEVANTANDO:
			if not _retornando:
				if recuperacao.tempo_levantando > TEMPO_MAXIMO_LEVANTAR:
					_voltar_para_animacao("levantar")
				else:
					postura.definir_alvo(recuperacao.alvo_atual(ragdoll, delta))
	if postura.ativo:
		var alvo := postura.alvo
		if equilibrio.ativo:
			# Ajuste de apoio aplicado a uma CÓPIA (não acumula entre frames).
			alvo = alvo.duplicate()
			equilibrio.ajustar_alvo(alvo, ragdoll)
		postura.atualizar(ragdoll, delta, alvo)
	if equilibrio.ativo:
		equilibrio.aplicar(ragdoll, delta)
	ragdoll.aplicar_limites(delta)
	ragdoll.limitar_velocidades()
	ragdoll.guardar_posicoes()
	if estado == Estado.LEVANTANDO and not _retornando and recuperacao.concluido(ragdoll):
		levantou_fisicamente = true
		_voltar_para_animacao("idle")


func _atualizar_influencia(delta: float) -> void:
	if is_equal_approx(influencia, influencia_alvo):
		influencia = influencia_alvo
		ragdoll.definir_influencia(influencia)
		return
	influencia = move_toward(influencia, influencia_alvo, velocidade_transicao * delta)
	ragdoll.definir_influencia(influencia)
	if influencia <= 0.02 and influencia_alvo <= 0.02 and _retornando:
		_concluir_retorno()


# ============================================================== API

## Derruba o personagem (ragdoll). com_postura=true mantém a pose-alvo ativa.
func iniciar_ragdoll(com_postura := false) -> bool:
	if estado != Estado.ANIMACAO or ragdoll == null:
		return false
	if not ragdoll.iniciar():
		return false
	estado = Estado.RAGDOLL
	tempo_ragdoll = 0.0
	_retornando = false
	levantou_fisicamente = false
	influencia = 0.0
	influencia_alvo = 1.0
	ragdoll.definir_influencia(0.0)
	recuperacao.reiniciar()
	postura.ativo = com_postura
	postura.mola_posicao = com_postura
	equilibrio.ativo = com_postura
	postura.definir_alvo(ragdoll.capturar_pose())
	ragdoll_iniciado.emit()
	return true


## Ativa/desativa o controle de postura (active ragdoll) e ajusta o ganho.
func ativar_postura(ativo: bool, ganho := -1.0) -> void:
	postura.ativo = ativo
	postura.mola_posicao = ativo
	equilibrio.ativo = ativo
	if ganho > 0.0:
		postura.ganho = ganho
	if ativo:
		postura.definir_alvo(ragdoll.capturar_pose())


## Tenta levantar o ragdoll (pose caída -> pose em pé) e voltar à animação.
func iniciar_levantamento() -> bool:
	if estado != Estado.RAGDOLL or recuperacao == null:
		return false
	if not recuperacao.iniciar_levantamento(ragdoll):
		return false
	estado = Estado.LEVANTANDO
	postura.ativo = true
	postura.mola_posicao = true
	equilibrio.ativo = true
	postura.ganho = ganho_postura_levantar
	return true


## Encerra o ragdoll (transição de influência de volta para a animação).
func encerrar_ragdoll() -> void:
	if estado == Estado.ANIMACAO:
		return
	_voltar_para_animacao("idle")


## Inicia o retorno gradual à animação (influência -> 0 e simulação parada).
func _voltar_para_animacao(animacao: String) -> void:
	_animacao_final = animacao
	recuperacao.estado = Recuperacao.Estado.EM_PE
	_retornando = true
	influencia_alvo = 0.0


func _concluir_retorno() -> void:
	_retornando = false
	var quadril := ragdoll.obter_corpo("hips")
	var destino := Vector3.ZERO
	var tem_destino := false
	if quadril != null and humanoide != null and reposicionar_ao_levantar:
		destino = Vector3(quadril.global_position.x, humanoide.global_position.y, quadril.global_position.z)
		tem_destino = true
	ragdoll.parar()
	postura.ativo = false
	postura.mola_posicao = false
	equilibrio.ativo = false
	if tem_destino:
		humanoide.global_position = destino
	if humanoide != null:
		if _animacao_final == "levantar":
			humanoide.tocar_levantar()
		else:
			humanoide.definir_estado(_animacao_final)
	estado = Estado.ANIMACAO
	influencia = 0.0
	ragdoll_encerrado.emit()
	levantou.emit()


## Empurrão externo (força, osso) - o equilíbrio reage.
func empurrar(forca: Vector3, osso := "chest") -> void:
	if ragdoll != null:
		ragdoll.empurrar(forca, osso)


## Define a influência alvo (0..1) manualmente.
func definir_influencia_alvo(valor: float) -> void:
	influencia_alvo = clampf(valor, 0.0, 1.0)


func estado_nome() -> String:
	match estado:
		Estado.ANIMACAO:
			return "animacao"
		Estado.RAGDOLL:
			return "ragdoll"
		Estado.LEVANTANDO:
			return "levantando"
	return "?"
