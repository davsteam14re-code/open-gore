class_name NPCOmega
extends CharacterBody3D
## NPC modular do PROJECT OMEGA (ETAPA 4):
## identidade + aparência sorteada (Humanoide + traje), personalidade simples,
## máquina de estados, navegação (NavigationAgent3D), percepção, rotinas
## configuráveis, animações, interações e ragdoll físico com recuperação.
## O nível de detalhe (IA/física/animação) cai com a distância do jogador.

signal estado_mudou(nome: String)
signal ragdoll_iniciado
signal recuperado

const NOMES := ["Ana", "Bruno", "Carla", "Diego", "Eva", "Felipe", "Gabi", "Hugo", "Iris", "João"]
const PROFISSOES := ["mecânica", "segurança", "engenharia", "medicina", "operação"]
const PALETA_PELE := [Color(0.96, 0.76, 0.6), Color(0.79, 0.56, 0.42), Color(0.56, 0.38, 0.26), Color(0.36, 0.24, 0.16)]
const PALETA_CABELO := [Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.1), Color(0.7, 0.55, 0.3), Color(0.5, 0.1, 0.08), Color(0.85, 0.85, 0.85)]
const CATEGORIAS_SEMPRE := ["calca", "calcado", "cabelo"]
const CATEGORIAS_EXTRA := ["oculos", "mascara", "acessorio", "luvas"]

## Todos os estados da máquina (durações finitas garantem que nada fica preso).
const ESTADOS := ["ocioso", "andando", "correndo", "observando", "esperando", "interagindo", "sentado", "desviando", "recuperando"]

static var _contador := 0
static var _assinaturas := {}
## Orçamento por quadro: no máximo 8 NPCs com IA/física completas ao mesmo tempo.
const LIMITE_IA_COMPLETA := 8
static var _quadro_orcamento := -1
static var _ia_completa_no_quadro := 0

var identidade := {}
var aparencia := {}
var vida := 100
var vida_max := 100

var humanoide: Humanoide
var traje: GerenciadorTraje
var maquina: NpcMaquinaEstados
var rotina: NpcRotina
var navegacao: NpcNavegacao
var percepcao: NpcPercepcao
var lod: NpcLod
var agente: NavigationAgent3D
var colisao: CollisionShape3D

var em_ragdoll := false

var _indice := 0
var _fisica: FisicaHumanoide
var _tempo_ragem := 0.0
var _tempo_ia := 0.0
var _tempo_passo := 0.0
var _tempo_sem_progresso := 0.0
var _pos_anterior := Vector3.ZERO
var _fase_passo := 0
var _porta_alvo: Node3D = null
var _tempo_maximo_estado := 0.0


func _ready() -> void:
	add_to_group("npcs")
	_pos_anterior = global_position
	_sortear_identidade()
	_construir_corpo()
	_construir_modelo()
	_construir_modulos()
	_registrar_estados()
	maquina.estado_mudou.connect(_ao_mudar_estado)
	maquina.tempo_esgotado.connect(_ao_esgotar_tempo)
	maquina.mudar_para("ocioso")


# ============================================================== 1. IDENTIDADE

func _sortear_identidade() -> void:
	_indice = _contador
	_contador += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026 + _indice * 131
	identidade = {
		"nome": String(NOMES[_indice % NOMES.size()]),
		"indice": _indice,
		"idade": rng.randi_range(19, 64),
		"profissao": String(PROFISSOES[_indice % PROFISSOES.size()]),
		"personalidade": {
			"curiosidade": rng.randf_range(0.2, 1.0),
			"calma": rng.randf_range(0.2, 1.0),
			"sociabilidade": rng.randf_range(0.2, 1.0),
		},
	}
	# Aparência determinística e distinta entre NPCs.
	var matiz := fposmod(0.05 + _indice * 0.37, 1.0)
	# Nunca igual à cor do jogador salva.
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		var salvas: Dictionary = (sm.dados as Dictionary).get("cores", {})
		var cor_jogador := Color.from_string(String(salvas.get("superior", "")), Color.TRANSPARENT)
		if cor_jogador.a > 0.0 and absf(cor_jogador.h - matiz) < 0.08:
			matiz = fposmod(matiz + 0.23, 1.0)
	aparencia = {
		"pele": PALETA_PELE[_indice % PALETA_PELE.size()],
		"cabelo": PALETA_CABELO[(_indice * 3) % PALETA_CABELO.size()],
		"superior": Color.from_hsv(matiz, 0.5, 0.55),
		"inferior": Color.from_hsv(fposmod(matiz + 0.5, 1.0), 0.35, 0.3),
		"calcado": Color(0.12, 0.12, 0.14),
		"extra": Color.from_hsv(fposmod(matiz + 0.25, 1.0), 0.25, 0.2),
	}
	_assinaturas[(aparencia["superior"] as Color).to_html(false)] = true


func personalidade(chave: String) -> float:
	return float((identidade.get("personalidade", {}) as Dictionary).get(chave, 0.5))


# ============================================================== 2. CONSTRUÇÃO

func _construir_corpo() -> void:
	collision_layer = RoomBuilder.CAMADA_NPC
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_OBJETOS
	colisao = CollisionShape3D.new()
	colisao.name = "Colisao"
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.32
	capsula.height = 1.7
	colisao.shape = capsula
	colisao.position.y = 0.85
	add_child(colisao)
	set_meta("npc", self)


func _construir_modelo() -> void:
	humanoide = Humanoide.new()
	humanoide.name = "Humanoide"
	add_child(humanoide)
	traje = GerenciadorTraje.new()
	traje.name = "Traje"
	add_child(traje)
	traje.setup(humanoide)
	traje.definir_cor("pele", aparencia["pele"])
	traje.definir_cor("cabelo", aparencia["cabelo"])
	traje.definir_cor("superior", aparencia["superior"])
	traje.definir_cor("inferior", aparencia["inferior"])
	traje.definir_cor("calcado", aparencia["calcado"])
	traje.definir_cor("extra", aparencia["extra"])
	# Roupa superior: uma das três categorias que disputam o tronco.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + _indice * 13
	var opcoes_superior := [
		["camiseta", CatalogoRoupas.ids_da_categoria("camiseta")],
		["moletom", CatalogoRoupas.ids_da_categoria("moletom")],
		["jaqueta", CatalogoRoupas.ids_da_categoria("jaqueta")],
	]
	var escolha: Array = opcoes_superior[rng.randi() % opcoes_superior.size()]
	var ids: Array = escolha[1]
	traje.equipar(String(escolha[0]), String(ids[rng.randi() % ids.size()]))
	for cat in CATEGORIAS_SEMPRE:
		var lista := CatalogoRoupas.ids_da_categoria(cat)
		if not lista.is_empty():
			traje.equipar(cat, String(lista[rng.randi() % lista.size()]))
	# Acessórios extras: parte dos NPCs.
	for cat in CATEGORIAS_EXTRA:
		if rng.randf() < 0.35:
			var lista2 := CatalogoRoupas.ids_da_categoria(cat)
			if not lista2.is_empty():
				traje.equipar(cat, String(lista2[rng.randi() % lista2.size()]))


func _construir_modulos() -> void:
	agente = NavigationAgent3D.new()
	agente.name = "AgenteNav"
	add_child(agente)
	navegacao = NpcNavegacao.new()
	navegacao.configurar(agente, self)
	percepcao = NpcPercepcao.new()
	percepcao.configurar(self)
	rotina = NpcRotina.new()
	maquina = NpcMaquinaEstados.new()
	lod = NpcLod.new()


## Define a rotina (lista de passos - ver NpcRotina).
func definir_rotina(passos: Array) -> void:
	rotina.definir(passos)
	if maquina.estado_atual != "" and maquina.estado_atual != "recuperando":
		_fase_passo = 0
		maquina.mudar_para("ocioso")


# ============================================================== 3. ESTADOS

func _registrar_estados() -> void:
	maquina.registrar("ocioso", 1.2, _entrar_ocioso, _atualizar_ocioso)
	maquina.registrar("andando", 20.0, _entrar_andando, _atualizar_andando)
	maquina.registrar("correndo", 20.0, _entrar_correndo, _atualizar_andando)
	maquina.registrar("observando", 2.5, _entrar_observando, _atualizar_observando)
	maquina.registrar("esperando", 12.0, _entrar_esperando, _atualizar_esperando)
	maquina.registrar("interagindo", 2.0, _entrar_interagindo, _atualizar_interagindo)
	maquina.registrar("sentado", 15.0, _entrar_sentado, _atualizar_sentado)
	maquina.registrar("desviando", 1.4, _entrar_desviando, _atualizar_desviando)
	maquina.registrar("recuperando", 12.0, _entrar_recuperando, _atualizar_recuperando)


func _ao_mudar_estado(_de: String, para: String) -> void:
	estado_mudou.emit(para)


func _ao_esgotar_tempo(estado: String) -> void:
	# Nenhum estado fica preso: o estouro sempre leva a um próximo estado.
	match estado:
		"ocioso", "observando", "desviando", "esperando":
			_iniciar_passo()
		"andando", "correndo":
			_passo_concluido()
		"interagindo":
			_fim_da_interacao()
		"sentado":
			_levantar_da_mobilia()
		"recuperando":
			_forcar_recuperacao()


# --- ocioso ----------------------------------------------------------------

func _entrar_ocioso() -> void:
	navegacao.parar()
	humanoide.definir_estado("idle")


func _atualizar_ocioso(delta: float) -> void:
	_aplicar_movimento(delta)


# --- andando / correndo ------------------------------------------------------

func _entrar_andando() -> void:
	_navegar_para_destino_do_passo()


func _entrar_correndo() -> void:
	_navegar_para_destino_do_passo()
	navegacao.velocidade = 4.2
	humanoide.definir_estado("correr")


func _navegar_para_destino_do_passo() -> void:
	var passo := rotina.passo_atual()
	var tipo := String(passo.get("tipo", ""))
	var destino: Vector3 = passo.get("destino", global_position)
	match tipo:
		"permanecer":
			destino = passo.get("area", global_position)
		"entrar_predio":
			var porta: Node3D = passo.get("porta")
			if porta != null:
				if _fase_passo == 0:
					destino = porta.global_position + _lado_de_aproximacao(porta) * 1.5
				else:
					destino = passo.get("destino", porta.global_position)
		"usar_mobilia":
			var movel: Node3D = passo.get("movel")
			if movel != null:
				destino = movel.global_position + Vector3(0, 0, 0.7)
	navegacao.velocidade = 2.0
	destino.y = global_position.y
	navegacao.ir_para(destino)


func _lado_de_aproximacao(porta: Node3D) -> Vector3:
	var d := global_position - porta.global_position
	d.y = 0.0
	if d.length() < 0.1:
		return Vector3(0, 0, 1)
	return d.normalized()


func _atualizar_andando(delta: float) -> void:
	navegacao.atualizar_direcao()
	navegacao.aplicar_velocidade(self)
	_aplicar_movimento(delta)
	# Detecção de obstáculo à frente.
	if percepcao.obstaculo != null and percepcao.distancia_obstaculo < 0.9:
		maquina.mudar_para("desviando")
		return
	# Sem progresso (preso em parede/canto)?
	if global_position.distance_to(_pos_anterior) < 0.01:
		_tempo_sem_progresso += delta
		if _tempo_sem_progresso > 1.5:
			_tempo_sem_progresso = 0.0
			_passo_concluido()
			return
	else:
		_tempo_sem_progresso = 0.0
		_pos_anterior = global_position
	if navegacao.chegou() or navegacao.distancia_restante() < 0.8:
		_ao_chegar_no_destino()


func _ao_chegar_no_destino() -> void:
	var passo := rotina.passo_atual()
	match String(passo.get("tipo", "")):
		"entrar_predio":
			var porta: Node3D = passo.get("porta")
			if _fase_passo == 0:
				if porta != null and not bool(porta.get("aberta")):
					_porta_alvo = porta
					maquina.mudar_para("interagindo")
				else:
					_fase_passo = 1
					_navegar_para_destino_do_passo()
			else:
				_passo_concluido()
		"usar_mobilia":
			maquina.mudar_para("sentado")
		_:
			_passo_concluido()


# --- observando --------------------------------------------------------------

func _entrar_observando() -> void:
	navegacao.parar()
	humanoide.definir_estado("idle")


func _atualizar_observando(delta: float) -> void:
	_aplicar_movimento(delta)
	if percepcao.jogador != null:
		var d := percepcao.jogador.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(delta * 6.0, 0.0, 1.0))


# --- esperando ----------------------------------------------------------------

func _entrar_esperando() -> void:
	navegacao.parar()
	humanoide.definir_estado("idle")
	_tempo_passo = float(rotina.passo_atual().get("tempo", 2.0))


func _atualizar_esperando(delta: float) -> void:
	_aplicar_movimento(delta)
	_tempo_passo -= delta
	if _tempo_passo <= 0.0:
		_passo_concluido()


# --- interagindo --------------------------------------------------------------

func _entrar_interagindo() -> void:
	navegacao.parar()
	humanoide.definir_estado("idle")
	_tempo_passo = 1.2
	if _porta_alvo != null and is_instance_valid(_porta_alvo) and _porta_alvo.has_method("interagir"):
		_porta_alvo.interagir(self)
		if percepcao.jogador != null:
			var d := _porta_alvo.global_position - global_position
			rotation.y = atan2(-d.x, -d.z)


func _atualizar_interagindo(delta: float) -> void:
	_aplicar_movimento(delta)
	_tempo_passo -= delta
	if _tempo_passo <= 0.0:
		_fim_da_interacao()


func _fim_da_interacao() -> void:
	if String(rotina.passo_atual().get("tipo", "")) == "entrar_predio" and _fase_passo == 0:
		_fase_passo = 1
		maquina.mudar_para("ocioso")
	else:
		_passo_concluido()


# --- sentado --------------------------------------------------------------------

func _entrar_sentado() -> void:
	navegacao.parar()
	_tempo_passo = float(rotina.passo_atual().get("tempo", 3.0))
	var movel: Node3D = rotina.passo_atual().get("movel")
	if movel != null:
		var d := movel.global_position - global_position
		rotation.y = atan2(-d.x, -d.z)
	humanoide.definir_estado("agachar")


func _atualizar_sentado(delta: float) -> void:
	_aplicar_movimento(delta)
	humanoide.definir_locomocao(0.0, true, 0.0, true)
	_tempo_passo -= delta
	if _tempo_passo <= 0.0:
		_levantar_da_mobilia()


func _levantar_da_mobilia() -> void:
	humanoide.definir_estado("idle")
	_passo_concluido()


# --- desviando -------------------------------------------------------------------

func _entrar_desviando() -> void:
	var lado := global_position + global_transform.basis.x * 1.6 + (-global_transform.basis.z) * 0.8
	navegacao.ir_para(lado)


func _atualizar_desviando(delta: float) -> void:
	navegacao.atualizar_direcao()
	navegacao.aplicar_velocidade(self)
	_aplicar_movimento(delta)


# --- recuperando (ragdoll) ---------------------------------------------------------

func _entrar_recuperando() -> void:
	navegacao.parar()
	_tempo_ragem = 0.0


func _atualizar_recuperando(delta: float) -> void:
	_tempo_ragem += delta
	velocity = Vector3.ZERO
	if _fisica == null:
		_finalizar_recuperacao()
		return
	if _tempo_ragem > 1.2 and not _fisica._retornando and _fisica.estado == FisicaHumanoide.Estado.RAGDOLL:
		_fisica.iniciar_levantamento()
	if _fisica.estado == FisicaHumanoide.Estado.ANIMACAO:
		_finalizar_recuperacao()


func _forcar_recuperacao() -> void:
	if _fisica != null and _fisica.estado != FisicaHumanoide.Estado.ANIMACAO:
		_fisica.encerrar_ragdoll()
		_finalizar_recuperacao()
	else:
		_finalizar_recuperacao()


func _finalizar_recuperacao() -> void:
	if em_ragdoll:
		RagdollManager.liberar()
	em_ragdoll = false
	if humanoide != null and humanoide.fisica != null:
		global_position = Vector3(humanoide.global_position.x, global_position.y, humanoide.global_position.z)
	_fisica = null
	colisao.set_deferred("disabled", false)
	_tempo_sem_progresso = 0.0
	maquina.mudar_para("ocioso")
	recuperado.emit()


# ============================================================== 4. ROTINA

func _iniciar_passo() -> void:
	if rotina.vazia():
		maquina.mudar_para("ocioso")
		return
	if String(rotina.passo_atual().get("tipo", "")) != "entrar_predio":
		_fase_passo = 0
	if bool(rotina.passo_atual().get("correr", false)):
		maquina.mudar_para("correndo")
	else:
		maquina.mudar_para("andando")


func _passo_concluido() -> void:
	navegacao.parar()
	rotina.avancar()
	_fase_passo = 0
	maquina.mudar_para("ocioso")


# ============================================================== 5. MOVIMENTO

func _aplicar_movimento(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= 14.0 * delta
	# Desacelera quando não há direção de navegação.
	if navegacao.direcao.length() < 0.01:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	move_and_slide()
	if navegacao.direcao.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-navegacao.direcao.x, -navegacao.direcao.z), clampf(delta * 8.0, 0.0, 1.0))
	_atualizar_animacao()


func _atualizar_animacao() -> void:
	if humanoide == null:
		return
	var velocidade := Vector2(velocity.x, velocity.z).length()
	humanoide.definir_locomocao(velocidade, is_on_floor(), velocity.y, false)


# ============================================================== 6. LOOP

func _physics_process(delta: float) -> void:
	if humanoide == null:
		return
	_atualizar_lod(delta)
	if not lod.ia_ativa():
		return
	_tempo_ia += delta
	var intervalo := float(lod.intervalo_ia()) / 60.0
	if _tempo_ia >= intervalo:
		_tempo_ia = 0.0
		percepcao.atualizar()
	maquina.atualizar(delta)
	_tempo_maximo_estado = maxf(_tempo_maximo_estado, maquina.tempo_no_estado)


func _atualizar_lod(_delta: float) -> void:
	var distancia := INF
	var alvo := get_tree().get_first_node_in_group("player") as Node3D
	if alvo != null:
		distancia = global_position.distance_to(alvo.global_position)
	var anterior := lod.nivel
	lod.atualizar(distancia)
	# Orçamento: limita as simulações de IA completas por quadro.
	if lod.nivel == 0:
		var quadro := Engine.get_physics_frames()
		if _quadro_orcamento != quadro:
			_quadro_orcamento = quadro
			_ia_completa_no_quadro = 0
		if _ia_completa_no_quadro >= LIMITE_IA_COMPLETA:
			lod.nivel = 1
		else:
			_ia_completa_no_quadro += 1
	if lod.nivel != anterior and humanoide.arvore != null:
		humanoide.arvore.active = lod.animacao_ativa()
	if em_ragdoll:
		lod.nivel = 0  # ragdoll em andamento sempre roda


# ============================================================== 7. INTERAÇÃO

## Chamado pelo jogador (tecla E).
func interagir() -> void:
	maquina.mudar_para("observando")


## Texto do HUD para a interação disponível.
func descricao_interacao() -> String:
	return "[E] Falar · " + nome_npc()


# ============================================================== 8. FÍSICA/RAGDOLL

## Chamado por tiros/armas.
func receber_tiro(ponto: Vector3, normal: Vector3, dano: int) -> void:
	var gore := SistemaGore.da_arvore(self)
	if gore != null:
		gore.impacto(ponto, normal, self, clampf(float(dano) / 20.0, 0.5, 2.0))
	elif get_tree().current_scene != null:
		BloodSystem.spawn_sangue(get_tree().current_scene, ponto, normal)
	vida -= dano
	if em_ragdoll:
		_empurrar_ponto(ponto, -normal * dano * 0.2)
	else:
		_entrar_ragdoll(ponto, -normal, dano * 0.6)


## Reação de impacto (animação de recuo; usada pelo sistema de gore).
func reagir_impacto(_ponto: Vector3, _direcao: Vector3) -> void:
	if em_ragdoll or humanoide == null:
		return
	humanoide.tocar_atingido()


func receber_dano(qtd: int, ponto := Vector3.ZERO, direcao := Vector3.ZERO) -> void:
	vida -= qtd
	if not em_ragdoll:
		_entrar_ragdoll(ponto if ponto != Vector3.ZERO else global_position + Vector3(0, 1, 0), direcao, qtd * 0.6)
	else:
		_empurrar_ponto(ponto, direcao * qtd * 0.2)


func _entrar_ragdoll(ponto: Vector3, direcao: Vector3, forca: float) -> void:
	if humanoide == null:
		return
	_fisica = humanoide.obter_fisica()
	if not RagdollManager.derrubar(_fisica, ponto, direcao, forca):
		return
	em_ragdoll = true
	ragdoll_iniciado.emit()
	colisao.set_deferred("disabled", true)
	velocity = Vector3.ZERO
	navegacao.parar()
	# Os ossos do ragdoll também respondem por este NPC (tiros durante a queda).
	for osso in _fisica.ragdoll.ossos():
		(_fisica.ragdoll.obter_corpo(osso) as PhysicalBone3D).set_meta("npc", self)
	_empurrar_ponto(ponto, direcao * forca)
	maquina.mudar_para("recuperando")


func _empurrar_ponto(ponto: Vector3, impulso: Vector3) -> void:
	if _fisica == null or _fisica.ragdoll == null:
		return
	var melhor: PhysicalBone3D = null
	var menor := INF
	for osso in _fisica.ragdoll.ossos():
		var pb: PhysicalBone3D = _fisica.ragdoll.obter_corpo(osso)
		var d := pb.global_position.distance_to(ponto)
		if d < menor:
			menor = d
			melhor = pb
	if melhor != null:
		melhor.apply_central_impulse(impulso)


## Liga/desliga o ragdoll (compatível com o sistema antigo e com a tecla G).
func alternar_ragdoll() -> void:
	if em_ragdoll:
		levantar()
	else:
		_entrar_ragdoll(global_position + Vector3(0, 1.0, -0.2), Vector3(0, 0.3, -1), 60.0)


## Termina o ragdoll e volta à animação (a conclusão acontece na transição).
func levantar() -> void:
	if not em_ragdoll or _fisica == null:
		return
	_fisica.encerrar_ragdoll()


func esta_caido() -> bool:
	return em_ragdoll


# ============================================================== 9. CONSULTAS

func nome_npc() -> String:
	return String(identidade.get("nome", "NPC"))


func estados_disponiveis() -> Array:
	return maquina.nomes() if maquina != null else []
