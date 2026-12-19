extends CharacterBody3D
class_name Player
## Jogador em 1ª/3ª pessoa: andar, correr, pular, agachar, atirar e interagir.

signal vida_alterada(vida: int, vida_max: int)
signal municao_alterada(pente: int, reserva: int)
signal arma_alterada(nome: String)
signal acertou
signal morreu
signal mensagem(texto: String)
signal prompt_interacao(texto: String)

@export var velocidade_andar := 5.0
@export var velocidade_correr := 8.5
@export var velocidade_agachar := 2.6
@export var aceleracao := 16.0
@export var forca_pulo := 5.6
@export var gravidade := 15.0
@export var velocidade_dano_queda := 12.0
@export var vida_max := 100

const PENTE_MAX := 12
const RESERVA_MAX := 120
const DANO := 28
const CADENCIA := 0.26
const ALCANCE := 140.0
const DISPERSAO := 0.012
const TEMPO_RECARGA := 1.1
const ALTURA_EM_PE := 1.7
const ALTURA_AGACHADO := 1.0
const MASCARA_TIRO := 13  # mundo(1) + npc(4) + objetos(8)

var vida: int
var pente := PENTE_MAX
var reserva := RESERVA_MAX
var _cooldown := 0.0
var _recarregando := false
var _timer_recarga := 0.0
var _tempo_bob := 0.0
var _velocidade_queda := 0.0
var _agachado := false
var _terceira_pessoa := false
var _spawn := Vector3.ZERO
var _tempo_prompt := 0.0
## Veículo em que o jogador está (null = a pé).
var veiculo: Node3D = null

@onready var _colisao: CollisionShape3D = $Colisao
@onready var _cabeca: Node3D = $Cabeca
@onready var _camera: Camera3D = $Cabeca/Camera3D
@onready var _arma: Node3D = $Cabeca/Camera3D/Arma
@onready var _corpo: Node3D = $CorpoVisivel
@onready var _humanoide: Humanoide = $CorpoVisivel/Humanoide

var _capsula: CapsuleShape3D
var _traje: GerenciadorTraje


func _ready() -> void:
	add_to_group("player")
	_spawn = global_position
	vida = vida_max
	# Duplica a cápsula para não alterar o recurso compartilhado da cena.
	_capsula = (_colisao.shape as CapsuleShape3D).duplicate()
	_colisao.shape = _capsula
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_corpo.visible = false
	_traje = GerenciadorTraje.new()
	_traje.name = "Traje"
	add_child(_traje)
	_traje.setup(_humanoide)
	_traje.carregar_do_save()
	_aplicar_fov()
	SettingsManager.configuracoes_mudaram.connect(_aplicar_fov)
	GameManager.registrar_jogador(self)
	vida_alterada.emit(vida, vida_max)
	municao_alterada.emit(pente, reserva)
	arma_alterada.emit("Pistola")


func _unhandled_input(evento: InputEvent) -> void:
	if veiculo != null:
		# Dentro do veículo: E sai, V alterna câmera interna/externa.
		if evento.is_action_pressed("interact"):
			if veiculo.has_method("interagir"):
				veiculo.interagir(self)
		elif evento.is_action_pressed("camera_toggle"):
			if veiculo.has_method("alternar_camera"):
				veiculo.alternar_camera()
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movimento := evento as InputEventMouseMotion
		var sens := SettingsManager.sensibilidade * 0.002
		rotate_y(-movimento.relative.x * sens)
		var dy := movimento.relative.y * sens
		if SettingsManager.inverter_y:
			dy = -dy
		_cabeca.rotation.x = clampf(_cabeca.rotation.x - dy, deg_to_rad(-89), deg_to_rad(89))
	elif evento.is_action_pressed("camera_toggle"):
		_alternar_camera()
	elif evento.is_action_pressed("ragdoll"):
		_acionar_ragdoll()
	elif evento.is_action_pressed("interact"):
		_interagir()
	elif evento.is_action_pressed("inventory"):
		mensagem.emit("Inventário ainda não implementado nesta etapa.")


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _recarregando:
		_timer_recarga -= delta
		if _timer_recarga <= 0.0:
			_recarga_concluida()
	if Input.is_action_pressed("shoot"):
		_atirar()
	_atualizar_bob(delta)
	# Indicação de interação para o HUD (a cada 0,25 s).
	_tempo_prompt -= delta
	if _tempo_prompt <= 0.0:
		_tempo_prompt = 0.25
		atualizar_prompt()


## Texto da indicação de interação (mostrado pelo HUD).
func atualizar_prompt() -> void:
	var texto := ""
	if veiculo != null:
		texto = "[E] Sair do veículo · [V] Câmera"
	else:
		var alvo := _alvo_do_raycast(3.2)
		if alvo != null:
			if alvo.has_method("descricao_interacao"):
				texto = String(alvo.descricao_interacao())
			elif alvo.has_meta("npc"):
				texto = "[E] Interagir · NPC"
			elif alvo.has_method("interagir"):
				texto = "[E] Interagir"
	prompt_interacao.emit(texto)


## Estado atual do personagem (HUD).
func estado_nome() -> String:
	if veiculo != null:
		return "NO VEÍCULO"
	if _agachado:
		return "AGACHADO"
	if _terceira_pessoa:
		return "3ª PESSOA"
	return "EM PÉ"


func _physics_process(delta: float) -> void:
	if veiculo != null:
		# Sentado: acompanha o assento do veículo.
		if veiculo.has_method("obter_assento"):
			var assento: Node3D = veiculo.obter_assento()
			if assento != null:
				global_position = assento.global_position + Vector3(0, -0.55, 0)
				rotation.y = veiculo.global_rotation.y
		return
	_atualizar_agachar()

	if not is_on_floor():
		velocity.y -= gravidade * delta
		_velocidade_queda = velocity.y
	else:
		# Dano de queda ao aterrissar com velocidade alta.
		if _velocidade_queda < -velocidade_dano_queda:
			receber_dano(int((-_velocidade_queda - velocidade_dano_queda) * 5.0))
		_velocidade_queda = 0.0
		if Input.is_action_just_pressed("jump") and not _agachado:
			velocity.y = forca_pulo

	var entrada := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direcao := (transform.basis * Vector3(entrada.x, 0, entrada.y)).normalized()
	var vel_alvo := velocidade_andar
	if _agachado:
		vel_alvo = velocidade_agachar
	elif Input.is_action_pressed("run"):
		vel_alvo = velocidade_correr
	var alvo := direcao * vel_alvo
	velocity.x = move_toward(velocity.x, alvo.x, aceleracao * delta)
	velocity.z = move_toward(velocity.z, alvo.z, aceleracao * delta)
	move_and_slide()
	_atualizar_animacao()

	if global_position.y < -30.0:
		_renascer()


# --- Agachar --------------------------------------------------------------

func _atualizar_agachar() -> void:
	var quer := Input.is_action_pressed("crouch")
	if quer == _agachado:
		return
	if quer:
		_agachado = true
		_capsula.height = ALTURA_AGACHADO
		_colisao.position.y = ALTURA_AGACHADO * 0.5
		_cabeca.position.y = ALTURA_AGACHADO - 0.12
	elif _pode_levantar():
		_agachado = false
		_capsula.height = ALTURA_EM_PE
		_colisao.position.y = ALTURA_EM_PE * 0.5
		_cabeca.position.y = ALTURA_EM_PE - 0.15


func _pode_levantar() -> bool:
	var q := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 0.6, 0),
		global_position + Vector3(0, ALTURA_EM_PE + 0.05, 0),
		1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# --- Câmera ---------------------------------------------------------------

func _alternar_camera() -> void:
	_terceira_pessoa = not _terceira_pessoa
	_corpo.visible = _terceira_pessoa
	_arma.visible = not _terceira_pessoa
	var alvo := Vector3(0.9, 0.5, 2.6) if _terceira_pessoa else Vector3.ZERO
	var tw := create_tween()
	tw.tween_property(_camera, "position", alvo, 0.22).set_trans(Tween.TRANS_CUBIC)


func _aplicar_fov() -> void:
	if _camera != null:
		_camera.fov = SettingsManager.fov


func _atualizar_bob(delta: float) -> void:
	if _terceira_pessoa:
		return
	var alvo := 0.0
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5:
		var ritmo := 12.0 if Input.is_action_pressed("run") else 8.0
		_tempo_bob += delta * ritmo
		alvo = sin(_tempo_bob) * 0.03
	_camera.position.y = lerpf(_camera.position.y, alvo, clampf(delta * 10.0, 0.0, 1.0))


# --- Arma -----------------------------------------------------------------

func _atirar() -> void:
	if _cooldown > 0.0 or _recarregando:
		return
	if pente <= 0:
		_iniciar_recarga()
		return
	pente -= 1
	_cooldown = CADENCIA
	municao_alterada.emit(pente, reserva)
	_arma.tocar_recuo()
	AudioManager.tocar("tiro", -6.0)
	SaveManager.registrar_estatistica("tiros")

	var origem := _camera.global_position
	var dir := -_camera.global_transform.basis.z
	dir = dir.rotated(_camera.global_transform.basis.y, randf_range(-DISPERSAO, DISPERSAO))
	dir = dir.rotated(_camera.global_transform.basis.x, randf_range(-DISPERSAO, DISPERSAO))
	var q := PhysicsRayQueryParameters3D.create(origem, origem + dir * ALCANCE, MASCARA_TIRO, [get_rid()])
	var acerto := get_world_3d().direct_space_state.intersect_ray(q)
	if not acerto.is_empty():
		_alvejar(acerto["collider"], acerto["position"], acerto["normal"])
	if pente <= 0:
		_iniciar_recarga()


func _alvejar(alvo: Object, ponto: Vector3, normal: Vector3) -> void:
	if alvo.has_meta("npc"):
		alvo.get_meta("npc").receber_tiro(ponto, normal, DANO)
		acertou.emit()
	elif alvo.has_method("receber_tiro"):
		alvo.receber_tiro(ponto, normal, DANO)
		acertou.emit()
	else:
		var gore := SistemaGore.da_arvore(self)
		if gore != null:
			gore.impacto(ponto, normal, alvo, 1.0)
		else:
			BloodSystem.impacto(get_tree().current_scene, ponto, normal)
			AudioManager.tocar("impacto", -10.0)


func _iniciar_recarga() -> void:
	if _recarregando or reserva <= 0 or pente >= PENTE_MAX:
		return
	_recarregando = true
	_timer_recarga = TEMPO_RECARGA
	AudioManager.tocar("recarga", -14.0)


func _recarga_concluida() -> void:
	_recarregando = false
	var puxar := mini(PENTE_MAX - pente, reserva)
	pente += puxar
	reserva -= puxar
	municao_alterada.emit(pente, reserva)


# --- Interação / ragdoll ----------------------------------------------------

func _alvo_do_raycast(distancia: float) -> Object:
	var q := PhysicsRayQueryParameters3D.create(
		_camera.global_position,
		_camera.global_position - _camera.global_transform.basis.z * distancia,
		MASCARA_TIRO, [get_rid()])
	var acerto := get_world_3d().direct_space_state.intersect_ray(q)
	if acerto.is_empty():
		return null
	return acerto["collider"]


func _acionar_ragdoll() -> void:
	var alvo := _alvo_do_raycast(4.5)
	if alvo == null:
		mensagem.emit("Nenhum NPC à frente para ragdoll.")
		return
	if alvo.has_meta("npc"):
		alvo.get_meta("npc").alternar_ragdoll()
	elif alvo.has_method("alternar_ragdoll"):
		alvo.alternar_ragdoll()
	else:
		mensagem.emit("Esse objeto não pode entrar em ragdoll.")


func _interagir() -> void:
	var alvo := _alvo_do_raycast(3.2)
	if alvo == null:
		return
	if alvo.has_method("interagir"):
		alvo.interagir()
	elif alvo.has_meta("npc"):
		alvo.get_meta("npc").alternar_ragdoll()


# --- Vida -----------------------------------------------------------------

func receber_dano(qtd: int) -> void:
	if qtd <= 0 or vida <= 0:
		return
	vida = maxi(vida - qtd, 0)
	vida_alterada.emit(vida, vida_max)
	if vida <= 0:
		morreu.emit()
		_renascer()


func _renascer() -> void:
	vida = vida_max
	global_position = _spawn
	velocity = Vector3.ZERO
	vida_alterada.emit(vida, vida_max)
	if _humanoide != null:
		_humanoide.tocar_levantar()


# --- Animação do corpo visível ----------------------------------------------

func _atualizar_animacao() -> void:
	if _humanoide == null:
		return
	var velocidade := Vector2(velocity.x, velocity.z).length()
	_humanoide.definir_locomocao(velocidade, is_on_floor(), velocity.y, _agachado)


# --- Personalização -------------------------------------------------------

func aplicar_cores() -> void:
	if _traje != null:
		_traje.carregar_do_save()


# --- Auxiliares de teste ----------------------------------------------------

## Aponta a visão para um ponto do mundo (usado pelo modo --auto-teste).
func mirar_em(alvo: Vector3) -> void:
	var d := alvo - global_position
	rotation.y = atan2(-d.x, -d.z)
	var da := alvo - _cabeca.global_position
	var plano := Vector2(da.x, da.z).length()
	_cabeca.rotation.x = clampf(atan2(da.y, plano), deg_to_rad(-89), deg_to_rad(89))


func disparar_teste() -> void:
	_cooldown = 0.0
	_atirar()


## Auxiliar de teste: aciona a interação (tecla E) sem input.
func interagir_teste() -> void:
	_interagir()


# --- Veículos --------------------------------------------------------------

## Chamado pelo veículo ao entrar: senta, desativa colisão/câmera a pé.
func entrar_no_veiculo(v: Node3D) -> void:
	if veiculo != null or v == null:
		return
	veiculo = v
	velocity = Vector3.ZERO
	_colisao.set_deferred("disabled", true)
	_camera.current = false
	_corpo.visible = false
	if _humanoide != null:
		_humanoide.definir_estado("agachar")


## Chamado pelo veículo ao sair: reposiciona em local seguro e reativa tudo.
func sair_do_veiculo(destino: Vector3) -> void:
	if veiculo == null:
		return
	veiculo = null
	global_position = destino
	velocity = Vector3.ZERO
	_colisao.set_deferred("disabled", false)
	_camera.current = true
	_corpo.visible = _terceira_pessoa
	if _humanoide != null:
		_humanoide.definir_estado("idle")


## Mostra/esconde o corpo do personagem (câmera externa do veículo).
func definir_corpo_visivel(visivel: bool) -> void:
	_corpo.visible = visivel
