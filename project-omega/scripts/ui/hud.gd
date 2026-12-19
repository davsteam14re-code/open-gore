extends CanvasLayer
## HUD do jogador: mira, vida, munição, dicas e mensagens.

@onready var _marca: Label = $Marca
@onready var _rotulo_vida: Label = $Vida/Rotulo
@onready var _preenchimento: ColorRect = $Vida/Fundo/Preenchimento
@onready var _municao: Label = $Municao
@onready var _arma: Label = $Arma
@onready var _mensagem: Label = $Mensagem
@onready var _prompt: Label = $Prompt
@onready var _estado: Label = $Estado
@onready var _velocidade: Label = $Velocidade
@onready var _info_sandbox: Label = $InfoSandbox

var _jogador: Node
var _tween_marca: Tween
var _tween_mensagem: Tween
var _tempo_info := 0.0


## Conecta o HUD a um jogador (evita conexões duplicadas).
func vincular(jogador: Node) -> void:
	if jogador == null or _jogador == jogador:
		return
	_jogador = jogador
	jogador.vida_alterada.connect(_on_vida)
	jogador.municao_alterada.connect(_on_municao)
	jogador.arma_alterada.connect(_on_arma)
	jogador.acertou.connect(_on_acerto)
	jogador.morreu.connect(_on_morte)
	jogador.mensagem.connect(mostrar_mensagem)
	if jogador.has_signal("prompt_interacao"):
		jogador.prompt_interacao.connect(_on_prompt)
	_on_vida(jogador.vida, jogador.vida_max)
	_on_municao(jogador.pente, jogador.reserva)
	_on_arma("Pistola")


func _process(delta: float) -> void:
	if _jogador == null or not is_instance_valid(_jogador):
		return
	# Estado do personagem e velocidade (veículo).
	if _jogador.has_method("estado_nome"):
		_estado.text = String(_jogador.estado_nome())
	var velocidade := 0.0
	if _jogador.get("veiculo") is Node3D:
		var corpo := _jogador.get("veiculo") as Node3D
		var vel: Variant = corpo.get("linear_velocity")
		if vel is Vector3:
			velocidade = (vel as Vector3).length()
	_velocidade.text = ("%d km/h" % int(velocidade * 3.6)) if velocidade > 0.3 else ""
	# Informações do sandbox (mapa, FPS, contagens) a cada 0,3 s.
	_tempo_info -= delta
	if _tempo_info <= 0.0:
		_tempo_info = 0.3
		var cena := get_tree().current_scene
		var nome_mapa := "?"
		if cena != null:
			nome_mapa = String(cena.name)
		_info_sandbox.text = "%s · %d FPS · NPCs %d · Objetos %d" % [
			nome_mapa, Engine.get_frames_per_second(),
			get_tree().get_nodes_in_group("npcs").size(), get_tree().get_nodes_in_group("objetos").size()]


func _on_prompt(texto: String) -> void:
	_prompt.text = texto


func _on_vida(vida: int, vida_max: int) -> void:
	var razao := clampf(float(vida) / float(maxi(vida_max, 1)), 0.0, 1.0)
	_rotulo_vida.text = "VIDA  %d" % vida
	_preenchimento.size.x = 220.0 * razao
	_preenchimento.color = Color(0.85, 0.15, 0.15).lerp(Color(0.2, 0.8, 0.3), razao)


func _on_municao(pente: int, reserva: int) -> void:
	_municao.text = "%d / %d" % [pente, reserva]


func _on_arma(nome: String) -> void:
	_arma.text = nome


func _on_acerto() -> void:
	if _tween_marca != null and _tween_marca.is_valid():
		_tween_marca.kill()
	_marca.modulate.a = 1.0
	_tween_marca = create_tween()
	_tween_marca.tween_property(_marca, "modulate:a", 0.0, 0.3)


func _on_morte() -> void:
	mostrar_mensagem("Você morreu... renascendo.")


## Mostra uma mensagem temporária no centro-baixo da tela.
func mostrar_mensagem(texto: String) -> void:
	_mensagem.text = texto
	if _tween_mensagem != null and _tween_mensagem.is_valid():
		_tween_mensagem.kill()
	_mensagem.modulate.a = 1.0
	_tween_mensagem = create_tween()
	_tween_mensagem.tween_interval(1.6)
	_tween_mensagem.tween_property(_mensagem, "modulate:a", 0.0, 0.6)
